//! What Typst remembers during a series of wrong edits. In a file of its own,
//! because every compilation in the same program lets Typst forget something.

mod common;

use std::sync::Mutex;

use common::TestFolder;
use typst::foundations::Bytes;
use typst::visualize::SvgImage;

/// These tests share the memory of Typst, so they run one after the other.
static ONE_AT_A_TIME: Mutex<()> = Mutex::new(());

/// The place in memory of a step that Typst remembers, here reading an SVG. The
/// same place means that it was remembered.
fn place_of_a_result(name: &str) -> usize {
    let svg =
        format!(r#"<svg xmlns="http://www.w3.org/2000/svg" id="{name}" width="8" height="8"/>"#);
    let image = SvgImage::new(Bytes::from_string(svg)).unwrap();
    std::ptr::from_ref(image.tree()) as usize
}

/// R-009: the first correct page after `#text(red)[abc` and `]` needs them.
#[test]
fn results_are_remembered_during_a_few_wrong_edits() {
    let _one = ONE_AT_A_TIME
        .lock()
        .unwrap_or_else(|error| error.into_inner());
    let paper = TestFolder::new().open_paper();
    paper.compile("correct".into());
    let before = place_of_a_result("few");

    for letters in ["", "a", "ab", "abc", "abcd", "abcde", "abcdef"] {
        let result = paper.compile(format!("#text(red)[{letters}"));
        assert_eq!(result.problems.len(), 1);
    }

    assert_eq!(place_of_a_result("few"), before);
}
