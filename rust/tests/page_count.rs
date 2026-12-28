use rust_lib_typst_writer::api::page_count;

/// R-011: the official Typst crate does the work.
#[test]
fn one_line_of_text_becomes_one_page() {
    assert_eq!(page_count("Hello from Typst".into()), 1);
}
