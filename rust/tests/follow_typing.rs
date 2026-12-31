//! R-006 and R-009: the page follows the typing, and an error keeps the last
//! correct version.

mod common;

use std::sync::{Arc, mpsc};
use std::thread;
use std::time::Duration;

use common::{RED_PNG, TestFolder};

/// B6: page 3 is visible while the text becomes one page.
#[test]
fn a_new_text_can_have_fewer_pages() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    paper.compile("1 #pagebreak() 2 #pagebreak() 3".into());
    assert!(paper.draw(2, 1.0, false).unwrap().is_some());

    let result = paper.compile("x".into());

    assert_eq!(result.pages.len(), 1);
    assert!(paper.draw(2, 1.0, false).unwrap().is_none());
}

/// B2: an unclosed bracket, and then a page that was never drawn.
#[test]
fn an_error_keeps_the_last_correct_version() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    let correct = r#"#set page(width: 50pt, height: 50pt)
        #for number in range(200) [#page[#number]]"#;
    paper.compile(correct.into());
    let page_150 = paper.draw(149, 1.0, false).unwrap().unwrap();
    // Opened again, so that no page of it was drawn before.
    let paper = folder.open_paper();
    paper.compile(correct.into());

    let result = paper.compile(format!("{correct} #text(red)[abc"));

    assert_eq!(result.problems[0].message, "unclosed delimiter");
    assert_eq!(result.pages.len(), 200);
    assert!(paper.draw(149, 1.0, false).unwrap() == Some(page_150));
}

/// Typst can find more than one mistake at a time.
#[test]
fn every_mistake_gives_a_message() {
    let folder = TestFolder::new();

    let result = folder.compile("#let 1\n\n#let 2\n\n#text(red)[abc");

    let messages = result.problems.iter().map(|problem| &problem.message);
    let expected = "expected pattern, found integer";
    assert_eq!(
        messages.collect::<Vec<_>>(),
        [expected, expected, "unclosed delimiter"]
    );
}

/// B4: a photo that is added to the folder appears after the next letter.
#[test]
fn a_photo_added_later_appears_after_the_next_edit() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    paper.compile("Text".into());
    let old_page = paper.draw(0, 1.0, false).unwrap();
    let text = r#"#set page(margin: 0pt); #image("late.png")"#;

    let without_photo = paper.compile(text.into());
    assert!(
        without_photo.problems[0]
            .message
            .starts_with("file not found")
    );
    assert!(paper.draw(0, 1.0, false).unwrap() == old_page);

    folder.write("paper/late.png", RED_PNG);
    let with_photo = paper.compile(format!("{text} a"));
    assert_eq!(with_photo.problems, []);
    let page = paper.draw(0, 1.0, false).unwrap().unwrap();
    assert_eq!(page.rgba[..4], [255, 0, 0, 255]);
}

/// B5: a mistake in a paper that never had a correct version.
#[test]
fn an_error_at_the_start_gives_a_message() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();

    let result = paper.compile("#".into());

    assert_eq!(result.problems[0].message, "expected expression");
    assert_eq!(result.pages, []);
    assert!(paper.draw(0, 1.0, false).unwrap().is_none());
}

/// B5: like in the official program.
#[test]
fn an_empty_paper_is_one_blank_page() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();

    let result = paper.compile("".into());

    assert_eq!(result.pages.len(), 1);
    let page = paper.draw(0, 1.0, false).unwrap().unwrap();
    assert!(page.rgba.iter().all(|value| *value == 255));
}

/// B3: while a paper never finishes, its last correct pages can still be drawn.
#[test]
fn drawing_does_not_wait_for_compiling() {
    let folder = TestFolder::new();
    let paper = Arc::new(folder.open_paper());
    paper.compile("Text".into());
    let endless = "#for a in range(9999) { for b in range(9999) { for c in range(9999) {} } }";
    let compiling = {
        let paper = paper.clone();
        thread::spawn(move || paper.compile(endless.into()))
    };
    thread::sleep(Duration::from_millis(200));

    let (sender, receiver) = mpsc::channel();
    // In its own thread, so that waiting forever fails after 10 seconds.
    thread::spawn(move || sender.send(paper.draw(0, 1.0, false)));
    let page = receiver.recv_timeout(Duration::from_secs(10));

    assert!(
        page.expect("drawing waits for compiling")
            .unwrap()
            .is_some()
    );
    assert!(!compiling.is_finished(), "this text must keep Typst busy");
}

/// This text crashes Typst 0.15.1 itself, before it uses any memory. A newer
/// version may give an ordinary error, and then this test needs another text.
const CRASHES_TYPST: &str = r#"#("a" * 9223372036854775807)"#;

/// R-009: a crash in Typst is shown like an error.
#[test]
fn a_crash_in_typst_keeps_the_last_correct_version() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    paper.compile("1 #pagebreak() 2".into());

    let result = paper.compile(CRASHES_TYPST.into());

    assert_eq!(
        result.problems[0].message,
        "Typst stopped unexpectedly on this text."
    );
    assert_eq!(result.pages.len(), 2);
    assert!(paper.draw(1, 1.0, false).unwrap().is_some());
}

#[test]
fn the_next_edit_works_after_a_crash_in_typst() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    paper.compile(CRASHES_TYPST.into());

    let result = paper.compile("1 #pagebreak() 2".into());

    assert_eq!(result.problems, []);
    assert_eq!(result.pages.len(), 2);
}

/// The parts of a paper with other margins are made at the same time, each on
/// its own thread. `context` makes the crash happen there.
#[test]
fn a_crash_in_the_parallel_work_of_typst_is_shown_too() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    let title = "#page(margin: 5cm)[Title] Text #page(margin: 1cm)";
    let crash = CRASHES_TYPST.trim_start_matches('#');

    let crashed = paper.compile(format!("{title}[#context {crash}]"));
    let next = paper.compile(format!("{title}[End]"));

    assert_eq!(
        crashed.problems[0].message,
        "Typst stopped unexpectedly on this text."
    );
    assert_eq!(next.problems, []);
    assert_eq!(next.pages.len(), 3);
}
