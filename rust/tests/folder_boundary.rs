//! R-013: a paper cannot read files outside its own folder.

mod common;

use common::TestFolder;

/// A4: the paper's own files stay readable.
#[test]
fn a_paper_reads_a_file_in_its_own_folder() {
    let folder = TestFolder::new();
    folder.write("paper/ok.txt", "fine");

    let result = folder.compile(r#"#assert.eq(read("ok.txt"), "fine")"#);

    assert_eq!(result.problems, []);
    assert_eq!(result.pages.len(), 1);
}
