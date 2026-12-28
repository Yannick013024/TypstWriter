use typst_layout::PagedDocument;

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
pub struct Paper {}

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

/// A message for the user.
#[derive(Debug, Clone, PartialEq)]
pub struct Problem {
    pub message: String,
    pub hints: Vec<String>,
}

impl Paper {
    pub fn open(_folder: String, _main_file: String) -> Result<Paper, Problem> {
        Ok(Paper {})
    }

    pub fn compile(&self, _text: String) -> Compiled {
        Compiled { pages: vec![], problems: vec![] }
    }
}
