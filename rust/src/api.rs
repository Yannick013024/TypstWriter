use std::panic::{AssertUnwindSafe, catch_unwind};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use typst::diag::SourceDiagnostic;
use typst::layout::Abs;
use typst_layout::PagedDocument;
use typst_render::RenderOptions;

use crate::large_stack::{Deep, with_large_stack};
use crate::paper_world::PaperWorld;
use crate::world::TextWorld;

/// The number of pages that Typst makes from this source text.
///
/// Stops with a panic, which is an exception in Dart, if the text has an error.
pub fn page_count(source: String) -> u32 {
    let document: PagedDocument = typst::compile(&TextWorld::new(source))
        .output
        .expect("the text has a Typst error");
    document.pages().len() as u32
}

/// Graphics cards cannot show an image that is wider or higher than this.
const MAX_PIXELS: u32 = 8192;

/// The work on wrong edits after which Typst forgets old results. The memory
/// grows with the work, so this is also a limit for the memory: 200 errors at
/// the end of a paper of 200 pages need as much as 200 correct edits.
const MAX_WORK: Duration = Duration::from_millis(50);

const TYPST_CRASHED: &str = "Typst stopped unexpectedly on this text.";

/// One open paper: a folder and the main file in it.
pub struct Paper {
    /// `Mutex` lets one thread at a time use the world, like `synchronized` in
    /// Java.
    world: Mutex<Deep<PaperWorld>>,
    /// The last correct version. `Arc` is a shared reference: drawing keeps the
    /// version it started with, and does not wait until compiling is ready.
    document: Mutex<Option<Arc<Deep<PagedDocument>>>>,
    /// How long Typst worked since it last had to forget old results.
    work: Mutex<Duration>,
}

/// The result of compiling the newest text.
pub struct Compiled {
    /// The pages of the last correct version.
    pub pages: Vec<PageSize>,
    /// Why the newest text has no pages. Empty if it is correct.
    pub problems: Vec<Problem>,
}

/// The size of a page in points: 72 points are 1 inch.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct PageSize {
    pub width: f64,
    pub height: f64,
}

/// One page as an image.
#[derive(Debug, Clone, PartialEq)]
pub struct PageImage {
    pub width: u32,
    pub height: u32,
    /// Four bytes per pixel, row by row: red, green, blue and alpha. The colours
    /// are already multiplied by alpha, as Flutter's `PixelFormat.rgba8888`
    /// expects. A PNG file would need the original colours.
    pub rgba: Vec<u8>,
}

/// A message for the user.
#[derive(Debug, Clone, PartialEq)]
pub struct Problem {
    pub message: String,
    pub hints: Vec<String>,
}

impl Paper {
    /// Opens a paper. The main file is the name of a file in this folder. The
    /// paper can read nothing outside this folder.
    pub fn open(folder: String, main_file: String) -> Result<Paper, Problem> {
        let world = PaperWorld::open(folder.into(), &main_file)?;
        Ok(Paper {
            world: Mutex::new(Deep::new(world)),
            document: Mutex::new(None),
            work: Mutex::new(Duration::ZERO),
        })
    }

    /// The text of the main file: the saved one, or the last one compiled.
    pub fn text(&self) -> String {
        self.world.lock().unwrap().text().to_owned()
    }

    /// Compiles this text as the main file. Can take long, or never finish.
    /// `draw` works in the meantime, `text` and another `compile` wait.
    pub fn compile(&self, text: String) -> Compiled {
        with_large_stack(|| self.compile_here(text))
    }

    fn compile_here(&self, text: String) -> Compiled {
        let mut world = self.world.lock().unwrap();
        world.update(text);
        // `catch_unwind` is like `catch` for a crash in Typst itself.
        let compile = AssertUnwindSafe(|| typst::compile::<PagedDocument>(&**world).output);
        let start = Instant::now();
        let problems = match catch_unwind(compile) {
            Ok(Ok(document)) => {
                *self.document.lock().unwrap() = Some(Arc::new(Deep::new(document)));
                vec![]
            }
            Ok(Err(errors)) => errors.iter().map(Problem::from).collect(),
            Err(_) => vec![Problem::from(TYPST_CRASHED.to_owned())],
        };
        // Typst remembers the result of every step. In a paper of 187 pages that
        // is up to 190 MB per edit, so the memory would be full after a few minutes.
        // This forgets what was not used in the last 3 rounds. An edit is a
        // round, but quick mistakes, such as an open bracket, are one together:
        // they need little memory, and the next correct edit needs the results.
        let mut work = self.work.lock().unwrap();
        *work += start.elapsed();
        if problems.is_empty() || *work > MAX_WORK {
            *work = Duration::ZERO;
            typst::comemo::evict(3);
        }
        let document = self.document.lock().unwrap().clone();
        Compiled {
            pages: document.map_or(vec![], |document| page_sizes(&document)),
            problems,
        }
    }

    /// Draws one page of the last correct version. The first page is 0.
    /// Gives nothing if that version does not have this page.
    pub fn draw(&self, page: u32, pixels_per_point: f64) -> Result<Option<PageImage>, Problem> {
        let document = self.document.lock().unwrap().clone();
        let pages = document
            .as_ref()
            .map_or(&[][..], |document| document.pages());
        let Some(found) = pages.get(page as usize) else {
            return Ok(None);
        };
        // The same calculation as in typst-render.
        let pixels = |length: Abs| {
            let length = pixels_per_point as f32 * length.to_pt() as f32;
            length.round().max(1.0) as u32
        };
        let size = found.frame.size();
        let (width, height) = (pixels(size.x), pixels(size.y));
        if width > MAX_PIXELS || height > MAX_PIXELS {
            return Err(Problem::from(format!(
                "Page {} is too large to show at this size: {} × {} pixels. \
                 The maximum is {} in width and height.",
                page + 1,
                with_commas(width),
                with_commas(height),
                with_commas(MAX_PIXELS),
            )));
        }
        let options = RenderOptions {
            pixel_per_pt: pixels_per_point.into(),
            ..Default::default()
        };
        let image = typst_render::render(found, &options);
        Ok(Some(PageImage {
            width: image.width(),
            height: image.height(),
            rgba: image.take(),
        }))
    }
}

fn page_sizes(document: &PagedDocument) -> Vec<PageSize> {
    let sizes = document.pages().iter().map(|page| page.frame.size());
    sizes
        .map(|size| PageSize {
            width: size.x.to_pt(),
            height: size.y.to_pt(),
        })
        .collect()
}

/// Lets `?` turn a text into a problem.
impl From<String> for Problem {
    fn from(message: String) -> Self {
        Problem {
            message,
            hints: vec![],
        }
    }
}

/// Turns an error of Typst into a message for the user.
impl From<&SourceDiagnostic> for Problem {
    fn from(error: &SourceDiagnostic) -> Self {
        Problem {
            message: error.message.to_string(),
            hints: error
                .hints
                .iter()
                .map(|hint| hint.v.to_string())
                // An argument of the official program, which the app has not.
                .filter(|hint| !hint.contains("`--root`"))
                .collect(),
        }
    }
}

/// Writes 200000 as 200,000.
fn with_commas(number: u32) -> String {
    let mut text = number.to_string();
    let mut place = text.len();
    while place > 3 {
        place -= 3;
        text.insert(place, ',');
    }
    text
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Whoever lets go of an old version last, clears it. Here that is this
    /// thread. If the clearing uses its small stack, the test program stops with
    /// "stack overflow". A test in deep_nesting.rs does this with `draw`.
    #[test]
    fn an_old_deeply_nested_version_is_cleared_on_the_large_stack() {
        let folder = std::env::temp_dir().join(format!("typst-writer-api-{}", std::process::id()));
        std::fs::create_dir_all(&folder).unwrap();
        std::fs::write(folder.join("main.typ"), "").unwrap();
        let paper = Paper::open(folder.display().to_string(), "main.typ".into()).unwrap();
        // Already now, so that it is also gone if this test fails.
        std::fs::remove_dir_all(folder).unwrap();
        // The document keeps the value of `metadata`.
        let text = "#let deep = ()
            #for level in range(100000) { deep = (deep,) }
            #metadata(deep)";
        assert_eq!(paper.compile(text.into()).problems, []);
        let last = paper.document.lock().unwrap().clone().unwrap();

        // More than 3 edits, so that Typst has forgotten the old version too.
        for number in 0..6 {
            paper.compile(format!("Edit {number}"));
        }

        assert_eq!(Arc::strong_count(&last), 1, "this is the last owner");
        drop(last);
    }
}
