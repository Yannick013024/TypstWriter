//! Helpers for the tests of a paper folder.

// Every test file compiles its own copy of this one, and uses a part of it.
#![allow(dead_code)]

use std::fs;
use std::path::{MAIN_SEPARATOR_STR, Path, PathBuf};
use std::sync::atomic::{AtomicU32, Ordering};

use rust_lib_typst_writer::api::{Compiled, Paper};

/// What the user sees when a link points outside the folder.
pub const LINK_REFUSED: &str =
    "failed to load file (it is a link to a place outside the paper's folder)";

/// A red square of 8 by 8 pixels.
pub const RED_PNG: &[u8] = include_bytes!("../../../test_papers/files/red.png");

/// A new, empty folder that disappears at the end of the test.
pub struct TestFolder(PathBuf);

impl TestFolder {
    pub fn new() -> Self {
        // Tests run at the same time, so each folder gets its own number.
        static NEXT: AtomicU32 = AtomicU32::new(0);
        let number = NEXT.fetch_add(1, Ordering::Relaxed);
        // Cargo makes this directory for tests, inside rust/target/.
        let path = Path::new(env!("CARGO_TARGET_TMPDIR"))
            .join(format!("paper-{}-{number}", std::process::id()));
        fs::create_dir_all(&path).unwrap();
        Self(path)
    }

    /// The real path of a file or folder in this folder.
    pub fn path(&self, name: &str) -> PathBuf {
        self.0.join(name)
    }

    /// Writes a file, and makes the folders it is in.
    pub fn write(&self, name: &str, content: impl AsRef<[u8]>) {
        let path = self.path(name);
        fs::create_dir_all(path.parent().unwrap()).unwrap();
        fs::write(path, content).unwrap();
    }

    /// Opens the folder `paper` in this folder. Makes an empty main file if
    /// there is none.
    pub fn open_paper(&self) -> Paper {
        if !self.path("paper/main.typ").exists() {
            self.write("paper/main.typ", "");
        }
        Paper::open(self.path("paper").display().to_string(), "main.typ".into()).unwrap()
    }

    /// Compiles this text as the main file of the folder `paper`.
    pub fn compile(&self, text: &str) -> Compiled {
        self.open_paper().compile(text.into())
    }
}

/// `drop` runs by itself when the test ends, also when it fails.
impl Drop for TestFolder {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

/// Windows cannot follow a link with `/` in its target, and does not correct it
/// when the link is made. So there it becomes a backslash.
fn for_this_system(target: impl AsRef<Path>) -> String {
    let target = target.as_ref().to_str().unwrap();
    target.replace('/', MAIN_SEPARATOR_STR)
}

/// Makes a link to a file. On Windows this needs administrator rights or
/// developer mode. Without them the test fails, it is not skipped.
pub fn link_file(target: impl AsRef<Path>, link: PathBuf) {
    let target = for_this_system(target);
    #[cfg(unix)]
    let result = std::os::unix::fs::symlink(target, link);
    #[cfg(windows)]
    let result = std::os::windows::fs::symlink_file(target, link);
    result.expect("this test needs the right to make links");
}

/// Makes a link to a folder, for which Windows has its own function.
pub fn link_dir(target: impl AsRef<Path>, link: PathBuf) {
    let target = for_this_system(target);
    #[cfg(unix)]
    let result = std::os::unix::fs::symlink(target, link);
    #[cfg(windows)]
    let result = std::os::windows::fs::symlink_dir(target, link);
    result.expect("this test needs the right to make links");
}
