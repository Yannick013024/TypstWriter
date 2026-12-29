//! R-013: a folder can be opened with a relative name, such as `.` from a
//! terminal. This is one test in its own file, because it changes the current
//! folder of the whole program.

mod common;

use std::env;

use common::{TestFolder, link_dir, link_file};
use rust_lib_typst_writer::api::Paper;

/// A link says where it points from its own place, not from the folder of the
/// paper. `./x.txt` in `sub` is `sub/x.txt`.
#[test]
fn a_folder_with_a_relative_name_reads_the_right_files() {
    let folder = TestFolder::new();
    folder.write("paper/main.typ", "");
    for (file, content) in [
        ("x.txt", "wrong"),
        ("sub/x.txt", "right"),
        ("sub/paper/x.txt", "right"),
        ("sub/deep/x.txt", "wrong"),
    ] {
        folder.write(&format!("paper/{file}"), content);
    }
    link_file("./x.txt", folder.path("paper/sub/dot.txt"));
    link_file("paper/x.txt", folder.path("paper/sub/name.txt"));
    link_file("../x.txt", folder.path("paper/sub/deep/up.txt"));
    // An absolute link with the name under which the folder is opened. The
    // system gives that name, which differs from `folder.path` if the project
    // itself is reached through a link.
    link_dir("paper", folder.path("alias"));
    env::set_current_dir(folder.path("")).unwrap();
    let alias = env::current_dir().unwrap().join("alias");
    link_file(alias.join("sub/x.txt"), folder.path("paper/absolute.txt"));

    for (current, opened) in [
        ("paper", "."),
        ("", "paper"),
        ("", "./paper"),
        ("paper/sub", ".."),
        ("", "alias"),
    ] {
        env::set_current_dir(folder.path(current)).unwrap();
        let paper = Paper::open(opened.into(), "main.typ".into()).unwrap();
        for link in ["sub/dot.txt", "sub/name.txt", "sub/deep/up.txt"] {
            let result = paper.compile(format!("#assert.eq(read(\"{link}\"), \"right\")"));
            assert_eq!(result.problems, [], "{link}, opened as {opened}");
        }
        if opened == "alias" {
            let result = paper.compile(r#"#read("absolute.txt")"#.into());
            assert_eq!(result.problems, [], "absolute, opened as {opened}");
        }
    }
    // Windows cannot remove the current folder.
    env::set_current_dir(env!("CARGO_MANIFEST_DIR")).unwrap();
}
