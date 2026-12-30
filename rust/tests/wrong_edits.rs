//! What Typst remembers during a series of wrong edits. In a file of its own,
//! because every compilation in the same program lets Typst forget something.

mod common;

use std::ptr;
use std::sync::Mutex;
use std::time::{Duration, Instant};

use common::TestFolder;
use typst::foundations::Bytes;
use typst::visualize::SvgImage;

/// These tests share the memory of Typst, so they run one after the other.
static ONE_AT_A_TIME: Mutex<()> = Mutex::new(());

/// A step that Typst remembers, here reading an SVG. If two of them are at the
/// same place in memory (`ptr::eq`, like `is` in Python), it was remembered.
fn read_svg(name: &str) -> SvgImage {
    let start = r#"<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8""#;
    SvgImage::new(Bytes::from_string(format!("{start} id=\"{name}\"/>"))).unwrap()
}

/// R-009: the first correct page after `#text(red)[abc` and `]` needs them.
#[test]
fn results_are_remembered_during_a_few_wrong_edits() {
    let _one = ONE_AT_A_TIME
        .lock()
        .unwrap_or_else(|error| error.into_inner());
    let paper = TestFolder::new().open_paper();
    paper.compile("correct".into());
    let before = read_svg("few");

    for letters in ["", "a", "ab", "abc", "abcd", "abcde", "abcdef"] {
        let result = paper.compile(format!("#text(red)[{letters}"));
        assert_eq!(result.problems.len(), 1);
    }

    assert!(ptr::eq(before.tree(), read_svg("few").tree()));
}

/// R-009: otherwise wrong edits that need much work, such as an error at the
/// end of the paper, take 190 MB each in a paper of 187 pages.
#[test]
fn results_are_forgotten_after_much_work_on_wrong_edits() {
    let _one = ONE_AT_A_TIME
        .lock()
        .unwrap_or_else(|error| error.into_inner());
    let paper = TestFolder::new().open_paper();
    let before = read_svg("much");

    let start = Instant::now();
    while start.elapsed() < Duration::from_secs(2) {
        let edit = start.elapsed().as_micros();
        let result = paper.compile(format!("#for i in range(100000) {{ i }} #panic({edit})"));
        assert_eq!(result.problems.len(), 1);
    }

    assert!(!ptr::eq(before.tree(), read_svg("much").tree()));
}
