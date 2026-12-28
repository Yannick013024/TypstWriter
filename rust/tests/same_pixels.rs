//! R-010: a page is identical to the output of the official Typst program.

mod common;

use common::TestFolder;

/// C4: 100.3 × 50.3 points at 2 pixels per point is 200.6 × 100.6 pixels.
#[test]
fn an_uneven_page_size_is_rounded() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    paper.compile("#set page(width: 100.3pt, height: 50.3pt)".into());

    let page = paper.draw(0, 2.0).unwrap().expect("page 1");

    assert_eq!((page.width, page.height), (201, 101));
    assert_eq!(page.rgba.len(), 201 * 101 * 4);
}
