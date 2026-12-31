use std::path::PathBuf;
use std::sync::LazyLock;

use typst::diag::{FileResult, PackageError};
use typst::foundations::{Bytes, Datetime, Duration};
use typst::syntax::{FileId, RootedPath, Source, VirtualPath, VirtualRoot};
use typst::text::{Font, FontBook};
use typst::utils::LazyHash;
use typst::{Library, LibraryExt, World};
use typst_kit::datetime::Time;
use typst_kit::files::{FileLoader, FileStore};
use typst_kit::fonts::{self, FontStore};

use crate::api::{Problem, ProblemKind};
use crate::paper_folder::PaperFolder;

/// Typst puts this in its own message. `Problem` recognises it there.
pub const NO_PACKAGES: &str = "TypstWriter does not support packages yet";

/// The fonts of the computer and those of Typst, in the same order as in the
/// official program. Finding them takes time, so it happens once, when the
/// first paper needs them (`LazyLock`).
static FONTS: LazyLock<FontStore> = LazyLock::new(|| {
    let mut fonts = FontStore::new();
    fonts.extend(fonts::system());
    fonts.extend(fonts::embedded());
    fonts
});

/// Everything Typst can see while it compiles a paper.
/// `World` is the interface through which the compiler asks for its input.
pub struct PaperWorld {
    library: LazyHash<Library>,
    files: FileStore<PaperFiles>,
    time: Time,
}

/// Gives the content of a file when Typst asks for it.
struct PaperFiles {
    folder: PaperFolder,
    main: FileId,
    /// The text of the main file in the editor, which is not saved yet.
    text: String,
}

impl PaperWorld {
    /// Gives a message for the user if the main file cannot be read.
    pub fn open(folder: PathBuf, main_file: &str) -> Result<Self, Problem> {
        let folder = PaperFolder::open(folder)?;
        let main = VirtualPath::new(main_file).map_err(|error| error.to_string())?;
        let bytes = folder.read(&main).map_err(|error| error.to_string())?;
        let text = str::from_utf8(&bytes)
            .map_err(|_| Problem::new(ProblemKind::NotText, vec![main_file.to_owned()]))?
            .to_owned();
        Ok(Self {
            library: LazyHash::new(Library::default()),
            files: FileStore::new(PaperFiles {
                folder,
                // `intern` gives the same path the same number every time.
                main: RootedPath::new(VirtualRoot::Project, main).intern(),
                text,
            }),
            time: Time::system(),
        })
    }

    /// The text of the main file.
    pub fn text(&self) -> &str {
        &self.files.loader().text
    }

    /// Replaces the text of the main file. Forgets the date, which may be that
    /// of yesterday, and the other files, which may have changed on the disk.
    pub fn update(&mut self, text: String) {
        self.files.loader_mut().text = text;
        self.files.reset();
        self.time = Time::system();
    }
}

impl FileLoader for PaperFiles {
    fn load(&self, id: FileId) -> FileResult<Bytes> {
        if let VirtualRoot::Package(_) = id.root() {
            Err(PackageError::Other(Some(NO_PACKAGES.into())).into())
        } else if id == self.main {
            Ok(Bytes::from_string(self.text.clone()))
        } else {
            self.folder.read(id.vpath())
        }
    }
}

impl World for PaperWorld {
    fn library(&self) -> &LazyHash<Library> {
        &self.library
    }

    fn book(&self) -> &LazyHash<FontBook> {
        FONTS.book()
    }

    fn main(&self) -> FileId {
        self.files.loader().main
    }

    fn source(&self, id: FileId) -> FileResult<Source> {
        self.files.source(id)
    }

    fn file(&self, id: FileId) -> FileResult<Bytes> {
        self.files.file(id)
    }

    fn font(&self, index: usize) -> Option<Font> {
        FONTS.font(index)
    }

    fn today(&self, offset: Option<Duration>) -> Option<Datetime> {
        self.time.today(offset)
    }
}

#[cfg(test)]
mod tests {
    use std::any::Any;

    use super::*;

    /// R-010: if the computer has another version of a font of Typst, the order
    /// decides which one is used. Comparing pages does not show a wrong order on
    /// a computer without such a font.
    #[test]
    fn the_fonts_of_the_computer_come_before_those_of_typst() {
        // Fonts of Typst are in memory (`Font`), the others are paths of files.
        let from_typst: Vec<bool> = (0..)
            .map_while(|index| FONTS.source(index))
            .map(|source| (source as &dyn Any).is::<Font>())
            .collect();

        let first = from_typst.iter().position(|&typst| typst).unwrap();
        assert!(first > 0, "no font of the computer was found first");
        assert_eq!(from_typst.len() - first, fonts::embedded().count());
    }

    /// C6: with the app open past midnight, the next edit shows the new date.
    /// `Time` remembers the date it gave first. An old date stands for the one
    /// from before midnight.
    #[test]
    fn an_edit_forgets_the_date_of_yesterday() {
        let folder = std::env::temp_dir().join(format!("typst-writer-{}", std::process::id()));
        std::fs::create_dir_all(&folder).unwrap();
        std::fs::write(folder.join("main.typ"), "").unwrap();
        let mut world = PaperWorld::open(folder.clone(), "main.typ").unwrap();
        let old = Datetime::from_ymd(2000, 1, 1).unwrap();
        world.time = Time::fixed(old).unwrap();

        world.update("a letter".into());

        assert_ne!(world.today(None), Some(old));
        std::fs::remove_dir_all(folder).unwrap();
    }
}
