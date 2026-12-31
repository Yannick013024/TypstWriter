//! Typst calls itself for every level of nesting, which can fill the memory for
//! calls (the stack). That ends the whole app, with all text that is not saved.
//! So a failure here is not a failed test, but a test program that stops with
//! "stack overflow".

mod common;

use std::sync::Arc;
use std::thread;
use std::time::Duration;

use common::TestFolder;

/// The official program can make all of these.
#[test]
fn a_deeply_nested_text_does_not_end_the_app() {
    let folder = TestFolder::new();
    for (name, text) in [
        ("fractions", format!("${}x$", "x/".repeat(900))),
        (
            "roots",
            format!("${}x{}$", "sqrt(".repeat(250), ")".repeat(250)),
        ),
        ("powers", format!("${}x$", "x^".repeat(250))),
        ("sum", format!("#({}1)", "1+".repeat(12_000))),
        (
            "choices",
            "#if false {} ".to_owned() + &"else if false {} ".repeat(12_000),
        ),
    ] {
        println!("{name}"); // Shows which text ended the program.
        let paper = folder.open_paper();

        let result = paper.compile(text);

        assert_eq!(result.problems, [], "{name}");
        assert!(paper.draw(0, 1.0, false).unwrap().is_some(), "{name}");
        assert!(paper.draw(0, 1.0, true).unwrap().is_some(), "{name}, dark");
    }
}

/// Typst splits a paper where the settings of the page change, and makes the
/// parts at the same time on threads of its own. The official program can make
/// all of these.
#[test]
fn a_deeply_nested_text_after_a_title_page_does_not_end_the_app() {
    let folder = TestFolder::new();
    for (name, nested) in [
        ("fractions", format!("${}x$", "x/".repeat(230))),
        (
            "roots",
            format!("${}x{}$", "sqrt(".repeat(250), ")".repeat(250)),
        ),
        (
            "matrices",
            format!("${}x{}$", "mat(".repeat(250), ")".repeat(250)),
        ),
        ("powers", format!("${}x$", "x^".repeat(235))),
    ] {
        println!("{name}");
        let paper = folder.open_paper();

        let result = paper.compile(format!(
            "#page(margin: 5cm)[Title]\n{nested}\n#page(margin: 1cm)[End]"
        ));

        assert_eq!(result.problems, [], "{name}");
        assert_eq!(result.pages.len(), 3, "{name}");
    }
}

/// Rust clears a closed paper level by level, on the thread that closes it.
#[test]
fn closing_a_deeply_nested_paper_does_not_end_the_app() {
    let folder = TestFolder::new();
    for (name, text) in [
        ("calls", format!("#\"a\"{}", ".trim()".repeat(40_000))),
        ("sum", format!("#({}1)", "1+".repeat(80_000))),
    ] {
        println!("{name}");
        let paper = folder.open_paper();
        assert_eq!(paper.compile(text).problems, [], "{name}");

        drop(paper);
    }
}

/// Drawing keeps the version it started with. If the user types on in the
/// meantime, `draw` clears that version when it is ready. This test waits
/// 20 ms, so that the drawing has started before the first edit. A unit test in
/// api.rs checks the clearing itself without waiting.
#[test]
fn draw_can_be_the_last_one_that_uses_a_deeply_nested_version() {
    let folder = TestFolder::new();
    let paper = Arc::new(folder.open_paper());
    // The document keeps the value of `metadata`. The page takes long to draw.
    let text = "#let deep = ()
        #for level in range(100000) { deep = (deep,) }
        #metadata(deep)
        #set page(width: 4000pt, height: 4000pt)
        #rect(width: 100%, height: 100%, fill: gradient.linear(red, blue))";
    assert_eq!(paper.compile(text.into()).problems, []);
    let drawing = {
        let paper = paper.clone();
        thread::spawn(move || paper.draw(0, 0.5, false).unwrap().is_some())
    };
    thread::sleep(Duration::from_millis(20));

    // More than 3 edits, so that Typst has forgotten the old version too.
    for number in 0..6 {
        paper.compile(format!("Edit {number}"));
    }

    assert!(!drawing.is_finished(), "drawing must take longer than this");
    assert!(drawing.join().unwrap());
}
