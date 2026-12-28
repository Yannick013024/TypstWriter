//! What must not grow while someone types for hours.

mod common;

use std::ptr;

use common::{RED_PNG, TestFolder};
use typst::foundations::Bytes;
use typst::syntax::{RootedPath, VirtualPath, VirtualRoot};
use typst::visualize::SvgImage;

/// B7: Typst numbers every file name it sees, up to 65,535, and never forgets
/// one. So an edit must not make a new name for the same paper.
#[test]
fn the_internal_file_number_stays_the_same() {
    let folder = TestFolder::new();
    folder.write("paper/ok.png", RED_PNG);
    let paper = folder.open_paper();
    let text = r#"#image("ok.png")"#;
    paper.compile(text.into());

    let before = new_file_number("before.typ");
    for edit in 0..100 {
        let result = paper.compile(format!("{text} {edit}"));
        assert_eq!(result.problems, []);
    }

    assert_eq!(new_file_number("after.typ"), before + 1);
}

/// The number that Typst gives to a name it has not seen before.
fn new_file_number(name: &str) -> u16 {
    let path = VirtualPath::new(name).unwrap();
    RootedPath::new(VirtualRoot::Project, path)
        .intern()
        .into_raw()
        .get()
}

/// Typst remembers the result of every step, to be fast at the next edit. This
/// test uses one such step, reading an SVG. The same result at the same place
/// in memory means that it was remembered.
#[test]
fn old_results_are_forgotten_after_a_while() {
    let read_svg = || {
        let svg = r#"<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"/>"#;
        SvgImage::new(Bytes::from_string(svg)).unwrap()
    };
    let first = read_svg();
    assert!(
        ptr::eq(first.tree(), read_svg().tree()),
        "Typst remembers it"
    );
    let paper = TestFolder::new().open_paper();

    for edit in 0..30 {
        paper.compile(edit.to_string());
    }

    assert!(
        !ptr::eq(first.tree(), read_svg().tree()),
        "it is still in memory"
    );
}
