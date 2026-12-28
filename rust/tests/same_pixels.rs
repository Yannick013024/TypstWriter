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

/// C7: 100,000 points at 2 pixels per point is more than a graphics card takes.
#[test]
fn a_page_that_is_too_large_gives_a_message() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    let text = "#set page(width: 100pt, height: auto, margin: 0pt)\n#v(100000pt)";
    paper.compile(text.into());

    let problem = paper.draw(0, 2.0).err().expect("a message");

    assert_eq!(
        problem.message,
        "Page 1 is too large to show at this size: 200 × 200,000 pixels. \
         The maximum is 8,192 in width and height."
    );
}
