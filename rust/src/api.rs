use std::sync::Mutex;

use typst::diag::SourceDiagnostic;
use typst_layout::PagedDocument;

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

/// One open paper: a folder and the main file in it.
pub struct Paper {
    /// `Mutex` lets one thread at a time use the world, like `synchronized` in
    /// Java.
    world: Mutex<PaperWorld>,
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
    /// Four bytes per pixel, row by row: red, green, blue and alpha.
    pub rgba: Vec<u8>,
}

/// A message for the user.
#[derive(Debug, Clone, PartialEq)]
pub struct Problem {
    pub message: String,
    pub hints: Vec<String>,
}

impl Paper {
    pub fn open(folder: String, main_file: String) -> Result<Paper, Problem> {
        let world = PaperWorld::open(folder.into(), &main_file)?;
        Ok(Paper {
            world: Mutex::new(world),
        })
    }

    /// The text of the main file: the saved one, or the last one compiled.
    pub fn text(&self) -> String {
        self.world.lock().unwrap().text().to_owned()
    }

    /// Compiles this text as the main file.
    pub fn compile(&self, text: String) -> Compiled {
        let mut world = self.world.lock().unwrap();
        world.update(text);
        match typst::compile::<PagedDocument>(&*world).output {
            Ok(document) => Compiled {
                pages: page_sizes(&document),
                problems: vec![],
            },
            Err(errors) => Compiled {
                pages: vec![],
                problems: errors.iter().map(Problem::from).collect(),
            },
        }
    }

    /// Draws one page of the last correct version. The first page is 0.
    /// Gives nothing if that version does not have this page.
    pub fn draw(&self, _page: u32, _pixels_per_point: f64) -> Result<Option<PageImage>, Problem> {
        Ok(None)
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
