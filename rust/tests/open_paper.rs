//! Opening a paper: what the user sees when the folder or main file is wrong.

mod common;

use common::TestFolder;
use rust_lib_typst_writer::api::Paper;

#[test]
fn a_folder_that_does_not_exist_gives_a_message() {
    let path = TestFolder::new().path("nothing").display().to_string();

    let problem = Paper::open(path.clone(), "main.typ".into()).err().unwrap();

    assert_eq!(
        problem.message,
        format!("This folder does not exist: {path}")
    );
}

#[test]
fn a_file_in_the_place_of_the_folder_gives_a_message() {
    let folder = TestFolder::new();
    folder.write("notes.txt", "");
    let path = folder.path("notes.txt").display().to_string();

    let problem = Paper::open(path.clone(), "main.typ".into()).err().unwrap();

    assert_eq!(problem.message, format!("This is not a folder: {path}"));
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

    assert_eq!(problem.message, "main.typ is not readable text (UTF-8)");
}
