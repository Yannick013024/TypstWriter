//! Typst calls itself for every level of nesting, which can fill the memory for
//! calls (the stack). That ends the whole app, with all text that is not saved.
//! So a failure here is not a failed test, but a test program that stops with
//! "stack overflow".

mod common;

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
        assert!(paper.draw(0, 1.0).unwrap().is_some(), "{name}");
    }
}
