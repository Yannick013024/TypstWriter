//! R-010: a page is identical to the output of the official Typst program.

mod common;
mod official;

use common::TestFolder;
use official::assert_same_as_official;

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

/// C1: the fonts of the computer come first, then those of Typst.
#[test]
fn emoji_and_other_scripts_are_the_same() {
    let folder = TestFolder::new();
    assert_same_as_official(&folder, "Hello 👩 漢字 العربية");
}

/// C6: today's date. This fails if it runs at the exact moment of midnight.
#[test]
fn the_date_of_today_is_the_same() {
    let folder = TestFolder::new();
    assert_same_as_official(&folder, "#datetime.today().display()");
}
