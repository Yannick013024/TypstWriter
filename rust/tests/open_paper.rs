//! Opening a paper: what the user sees when the folder or main file is wrong.

mod common;

use common::{LINK_REFUSED, TestFolder, link_file};
use rust_lib_typst_writer::api::{Paper, ProblemKind};

#[test]
fn a_folder_that_does_not_exist_gives_a_message() {
    let path = TestFolder::new().path("nothing").display().to_string();

    let problem = Paper::open(path.clone(), "main.typ".into()).err().unwrap();

    assert_eq!(problem.kind, ProblemKind::NoFolder);
    assert_eq!(problem.values, [path]);
}

#[test]
fn a_file_in_the_place_of_the_folder_gives_a_message() {
    let folder = TestFolder::new();
    folder.write("notes.txt", "");
    let path = folder.path("notes.txt").display().to_string();

    let problem = Paper::open(path.clone(), "main.typ".into()).err().unwrap();

    assert_eq!(problem.kind, ProblemKind::NotAFolder);
    assert_eq!(problem.values, [path]);
}

#[test]
fn an_open_paper_gives_the_text_of_its_main_file() {
    let folder = TestFolder::new();
    folder.write("main.typ", "één café");

    let paper = Paper::open(folder.path("").display().to_string(), "main.typ".into()).unwrap();

    assert_eq!(paper.text(), "één café");
}

#[test]
fn a_main_file_that_is_not_text_gives_a_message() {
    let folder = TestFolder::new();
    folder.write("main.typ", b"caf\xe9"); // "café" in an old Windows encoding

    let path = folder.path("").display().to_string();
    let problem = Paper::open(path, "main.typ".into()).err().unwrap();

    assert_eq!(problem.kind, ProblemKind::NotText);
    assert_eq!(problem.values, ["main.typ"]);
}

#[test]
fn a_missing_main_file_gives_a_message() {
    let folder = TestFolder::new();
    let path = folder.path("");

    let problem = Paper::open(path.display().to_string(), "main.typ".into())
        .err()
        .unwrap();

    let expected = format!(
        "file not found (searched at {})",
        path.join("main.typ").display()
    );
    assert_eq!(problem.message, expected);
    assert_eq!(problem.kind, ProblemKind::Other);
}

/// A1: the main file is guarded like every other file.
#[test]
fn a_main_file_that_is_a_link_to_outside_is_refused() {
    let folder = TestFolder::new();
    folder.write("secret.txt", "SECRET");
    folder.write("paper/ok.txt", "");
    link_file("../secret.txt", folder.path("paper/main.typ"));

    let path = folder.path("paper").display().to_string();
    let problem = Paper::open(path, "main.typ".into()).err().unwrap();

    assert_eq!(problem.message, LINK_REFUSED);
    assert_eq!(problem.kind, ProblemKind::LinkToOutside);
}

#[test]
fn a_main_file_outside_the_folder_is_refused() {
    let folder = TestFolder::new();
    folder.write("secret.typ", "SECRET");
    folder.write("paper/main.typ", "");

    let path = folder.path("paper").display().to_string();
    let problem = Paper::open(path, "../secret.typ".into()).err().unwrap();

    assert_eq!(problem.message, "path escapes project root");
}
