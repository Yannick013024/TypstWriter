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
