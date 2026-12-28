//! R-006 and R-009: the page follows the typing, and an error keeps the last
//! correct version.

mod common;

use common::TestFolder;

/// B6: page 3 is visible while the text becomes one page.
#[test]
fn a_new_text_can_have_fewer_pages() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    paper.compile("1 #pagebreak() 2 #pagebreak() 3".into());
    assert!(paper.draw(2, 1.0).unwrap().is_some());

    let result = paper.compile("x".into());

    assert_eq!(result.pages.len(), 1);
    assert!(paper.draw(2, 1.0).unwrap().is_none());
}
