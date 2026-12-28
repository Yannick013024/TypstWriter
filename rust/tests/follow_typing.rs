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

/// B2: an unclosed bracket, and then a page that was never drawn.
#[test]
fn an_error_keeps_the_last_correct_version() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    let correct = r#"#set page(width: 50pt, height: 50pt)
        #for number in range(200) [#page[#number]]"#;
    paper.compile(correct.into());
    let page_150 = paper.draw(149, 1.0).unwrap().unwrap();
    // Opened again, so that no page of it was drawn before.
    let paper = folder.open_paper();
    paper.compile(correct.into());

    let result = paper.compile(format!("{correct} #text(red)[abc"));

    assert_eq!(result.problems[0].message, "unclosed delimiter");
    assert_eq!(result.pages.len(), 200);
    assert!(paper.draw(149, 1.0).unwrap() == Some(page_150));
}
