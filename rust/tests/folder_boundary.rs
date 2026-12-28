//! R-013: a paper cannot read files outside its own folder.

mod common;

#[cfg(unix)]
use std::{process::Command, sync::mpsc, thread, time::Duration};

use common::{LINK_REFUSED, TestFolder, link_dir, link_file};
use rust_lib_typst_writer::api::Compiled;

/// A4: the paper's own files stay readable.
#[test]
fn a_paper_reads_a_file_in_its_own_folder() {
    let folder = TestFolder::new();
    folder.write("paper/ok.txt", "fine");

    let result = folder.compile(r#"#assert.eq(read("ok.txt"), "fine")"#);

    assert_eq!(result.problems, []);
    assert_eq!(result.pages.len(), 1);
}

/// A1: the official program does follow such a link.
#[test]
fn a_link_to_a_file_outside_the_folder_is_refused() {
    let folder = TestFolder::new();
    folder.write("secret.txt", "SECRET");
    folder.write("paper/main.typ", "");
    link_file("../secret.txt", folder.path("paper/link.txt"));

    let result = folder.compile(r#"#read("link.txt")"#);

    assert_eq!(messages(&result), [LINK_REFUSED]);
}

/// Following a link can already contact a server, such as a Windows network
/// folder. So the answer must not depend on what is at the other end.
#[test]
fn a_link_to_outside_is_refused_without_following_it() {
    let folder = TestFolder::new();
    folder.write("paper/main.typ", "");
    link_file("../does-not-exist.txt", folder.path("paper/link.txt"));

    let result = folder.compile(r#"#read("link.txt")"#);

    assert_eq!(messages(&result), [LINK_REFUSED]);
}

/// A4: an absolute link works when it starts with the folder of the paper.
#[test]
fn an_absolute_link_into_the_own_folder_works() {
    let folder = TestFolder::new();
    folder.write("paper/ok.txt", "fine");
    link_file(folder.path("paper/ok.txt"), folder.path("paper/link.txt"));

    let result = folder.compile(r#"#assert.eq(read("link.txt"), "fine")"#);

    assert_eq!(messages(&result), [] as [&str; 0]);
}

/// A5: the folder itself may be opened through a link, and an absolute link in
/// the paper may use that same name.
#[test]
fn a_paper_opened_through_a_link_reads_its_own_files() {
    let folder = TestFolder::new();
    folder.write("real/main.typ", "");
    folder.write("real/ok.txt", "fine");
    link_dir("real", folder.path("paper"));
    link_file(folder.path("paper/ok.txt"), folder.path("real/link.txt"));

    let result = folder.compile(
        r#"#assert.eq(read("ok.txt"), "fine")
           #assert.eq(read("link.txt"), "fine")"#,
    );

    assert_eq!(messages(&result), [] as [&str; 0]);
}

/// The official program gives the same message.
#[test]
fn a_folder_in_the_place_of_a_file_gives_a_message() {
    let folder = TestFolder::new();
    folder.write("paper/sub/ok.txt", "fine");

    let result = folder.compile(r#"#read("sub")"#);

    assert_eq!(messages(&result), ["failed to load file (is a directory)"]);
}

/// A named pipe is a file that waits until another program writes to it. It does
/// not exist in a Windows folder.
#[cfg(unix)]
#[test]
fn a_named_pipe_is_refused_instead_of_waiting_forever() {
    let folder = TestFolder::new();
    folder.write("paper/main.typ", "");
    let pipe = folder.path("paper/pipe.txt");
    assert!(Command::new("mkfifo").arg(pipe).status().unwrap().success());
    let (sender, receiver) = mpsc::channel();

    // In its own thread, so that waiting forever fails after 10 seconds.
    thread::spawn(move || sender.send(folder.compile(r#"#read("pipe.txt")"#)));
    let result = receiver.recv_timeout(Duration::from_secs(10));

    let result = result.expect("the compiler is still waiting for the pipe");
    assert_eq!(messages(&result), ["failed to load file (access denied)"]);
}

/// A7: packages come in a later phase, after the user agrees to a download.
#[test]
fn a_package_gives_a_message_without_a_download() {
    let folder = TestFolder::new();

    let result = folder.compile(r#"#import "@preview/bestaat-niet:9.9.9": x"#);

    assert_eq!(
        messages(&result),
        ["failed to load package (TypstWriter does not support packages yet)"]
    );
}

/// Typst also gives a hint about its argument `--root`. The app has no such
/// argument, so that hint is left out.
#[test]
fn the_hint_for_a_path_to_outside_fits_the_app() {
    let folder = TestFolder::new();

    let result = folder.compile(r#"#read("../secret.x")"#);

    assert_eq!(
        result.problems[0].hints,
        ["cannot access files outside of the project sandbox"]
    );
}

fn messages(result: &Compiled) -> Vec<&str> {
    result
        .problems
        .iter()
        .map(|problem| problem.message.as_str())
        .collect()
}
