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
