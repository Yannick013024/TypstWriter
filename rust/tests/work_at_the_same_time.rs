//! R-006 and R-009: work that runs at the same time does not wait for each
//! other. Typst divides its work over a pool of threads, in which a waiting
//! thread takes other work.
//!
//! These tests have their own file, because an endless paper keeps the computer
//! busy until the test program ends.

mod common;

use std::sync::{Arc, mpsc};
use std::thread::{self, available_parallelism};
use std::time::Duration;

use common::TestFolder;

/// Three parts that Typst makes at the same time.
const THREE_PARTS: &str = "#page(margin: 5cm)[Title] Text #page(margin: 1cm)[End]";

const ENDLESS: &str = "#for a in range(9999) { for b in range(9999) { for c in range(9999) {} } }";

/// As many endless papers as the computer can work on at the same time.
#[test]
fn endless_papers_do_not_block_another_paper() {
    let folder = TestFolder::new();
    for _ in 0..available_parallelism().unwrap().get() {
        let paper = folder.open_paper();
        thread::spawn(move || paper.compile(ENDLESS.into()));
    }
    thread::sleep(Duration::from_millis(200));
    let paper = folder.open_paper();

    let pages = in_time(move || {
        let result = paper.compile(THREE_PARTS.into());
        assert!(paper.draw(2, 1.0, false).unwrap().is_some());
        drop(paper); // Closing it also needs a thread.
        result.pages.len()
    });

    assert_eq!(pages, 3);
}

/// The second compile waits for the first one. It must not run in the middle of
/// it, because then the paper waits for itself.
#[test]
fn compiling_the_same_paper_twice_at_once_finishes() {
    let folder = TestFolder::new();
    let paper = Arc::new(folder.open_paper());

    in_time(move || {
        let threads: Vec<_> = (0..4)
            .map(|number| {
                let paper = paper.clone();
                thread::spawn(move || {
                    for edit in 0..50 {
                        let text = format!("{THREE_PARTS} {number} {edit}");
                        assert_eq!(paper.compile(text).problems, []);
                    }
                })
            })
            .collect();
        for thread in threads {
            thread.join().unwrap();
        }
    });
}

/// Does this work in its own thread, so that waiting forever fails after 30
/// seconds.
fn in_time<T: Send + 'static>(work: impl FnOnce() -> T + Send + 'static) -> T {
    let (sender, receiver) = mpsc::channel();
    thread::spawn(move || sender.send(work()));
    let result = receiver.recv_timeout(Duration::from_secs(30));
    result.expect("this takes too long")
}
