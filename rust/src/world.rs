use typst::diag::{FileError, FileResult};
use typst::foundations::{Bytes, Datetime, Duration};
use typst::syntax::{FileId, Source};
use typst::text::{Font, FontBook};
use typst::utils::LazyHash;
use typst::{Library, LibraryExt, World};
use typst_kit::fonts::{self, FontStore};

/// Everything Typst can see while it compiles: one text and the fonts that come
/// with Typst, but no other files.
/// `World` is the interface through which the compiler asks for its input.
pub struct TextWorld {
    library: LazyHash<Library>,
    fonts: FontStore,
    main: Source,
}

impl TextWorld {
    pub fn new(text: String) -> Self {
        let mut fonts = FontStore::new();
        fonts.extend(fonts::embedded());
        Self {
            library: LazyHash::new(Library::default()),
            fonts,
            main: Source::detached(text),
        }
    }
}

impl World for TextWorld {
    fn library(&self) -> &LazyHash<Library> {
        &self.library
    }

    fn book(&self) -> &LazyHash<FontBook> {
        self.fonts.book()
    }

    fn main(&self) -> FileId {
        self.main.id()
    }

    fn source(&self, id: FileId) -> FileResult<Source> {
        if id == self.main.id() {
            Ok(self.main.clone())
        } else {
            Err(FileError::AccessDenied)
        }
    }

    fn file(&self, _: FileId) -> FileResult<Bytes> {
        Err(FileError::AccessDenied)
    }

    fn font(&self, index: usize) -> Option<Font> {
        self.fonts.font(index)
    }

    fn today(&self, _: Option<Duration>) -> Option<Datetime> {
        None
    }
}
