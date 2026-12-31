//! R-010: a page is identical to the output of the official Typst program.

mod common;
mod official;

use std::fs;
use std::path::{Path, PathBuf};

use common::TestFolder;
use official::{assert_same_as_official, official_pages};
use rust_lib_typst_writer::api::ProblemKind;

/// C4: 100.3 × 50.3 points at 2 pixels per point is 200.6 × 100.6 pixels.
#[test]
fn an_uneven_page_size_is_rounded() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    paper.compile("#set page(width: 100.3pt, height: 50.3pt)".into());

    let page = paper.draw(0, 2.0, false).unwrap().expect("page 1");

    assert_eq!((page.width, page.height), (201, 101));
    assert_eq!(page.rgba.len(), 201 * 101 * 4);
}

/// C1: the fonts of the computer come first, then those of Typst.
#[test]
fn emoji_and_other_scripts_are_the_same() {
    let folder = TestFolder::new();
    assert_same_as_official(&folder, "Hello 👩 漢字 العربية");
}

/// C6: today's date. This fails if it runs at the exact moment of midnight.
#[test]
fn the_date_of_today_is_the_same() {
    let folder = TestFolder::new();
    assert_same_as_official(&folder, "#datetime.today().display()");
}

/// C6: the date in another time zone. These two zones are 26 hours apart, so at
/// least one of them has another date than this computer.
#[test]
fn the_date_in_another_time_zone_is_the_same() {
    let folder = TestFolder::new();
    let text = "#datetime.today(offset: 14).display()
        #datetime.today(offset: -12).display()";
    assert_same_as_official(&folder, text);
}

/// C7: 100,000 points at 2 pixels per point is more than a graphics card takes.
#[test]
fn a_page_that_is_too_large_gives_a_message() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    let text = "#set page(width: 100pt, height: auto, margin: 0pt)\n#v(100000pt)";
    paper.compile(text.into());

    let problem = paper.draw(0, 2.0, false).expect_err("a message");

    assert_eq!(problem.kind, ProblemKind::PageTooLarge);
    // The page, its width and height, and the maximum.
    assert_eq!(problem.values, ["1", "200", "200000", "8192"]);
}

/// C7: the maximum itself is allowed.
#[test]
fn a_page_of_exactly_the_maximum_size_is_drawn() {
    let folder = TestFolder::new();
    let paper = folder.open_paper();
    paper.compile("#set page(width: 4096pt, height: 4pt, margin: 0pt)".into());

    assert_eq!(paper.draw(0, 2.0, false).unwrap().unwrap().width, 8192);
    // 8,192.4 pixels is rounded down and 8,192.6 is rounded up, as in Typst.
    assert_eq!(paper.draw(0, 2.0001, false).unwrap().unwrap().width, 8192);
    assert!(paper.draw(0, 2.00015, false).is_err());
}

/// C2: Typst itself chooses another font.
#[test]
fn a_missing_font_gives_the_same_fallback() {
    let folder = TestFolder::new();
    let text = r#"#set text(font: "No Such Font"); Text with *bold* and $x^2$."#;
    assert_same_as_official(&folder, text);
}

/// C3: half transparent red. Flutter wants (128, 0, 0, 128), the PNG has
/// (255, 0, 0, 128).
#[test]
fn a_transparent_page_has_the_same_colour() {
    let folder = TestFolder::new();
    let text = "#set page(width: 20pt, height: 20pt, fill: rgb(255,0,0,50%))";
    assert_same_as_official(&folder, text);

    let paper = folder.open_paper();
    paper.compile(text.into());
    let page = paper.draw(0, 1.0, false).unwrap().unwrap();
    let official = &official_pages(&folder, 72.0)[0];

    assert_eq!(page.rgba[..4], [128, 0, 0, 128]);
    assert_eq!(
        official.dynamic().to_rgba8().into_raw()[..4],
        [255, 0, 0, 128]
    );
}

/// C5: every page has its own size.
#[test]
fn pages_of_different_sizes_are_the_same() {
    let folder = TestFolder::new();
    let text = r#"
        #page(width: 100pt, height: 60pt)[Small]
        #page(paper: "a4", flipped: true)[Landscape A4]
        #page(paper: "a5")[A5]
    "#;
    assert_same_as_official(&folder, text);

    let sizes = folder.compile(text).pages.into_iter();
    let sizes: Vec<_> = sizes
        .map(|page| (page.width.round(), page.height.round()))
        .collect();
    assert_eq!(sizes, [(100.0, 60.0), (842.0, 595.0), (420.0, 595.0)]);
}

/// Typst writes 1.png in a paper of 9 pages and also in one of 11.
#[test]
fn a_paper_of_more_than_9_pages_is_the_same() {
    let folder = TestFolder::new();
    let text = "#set page(width: 40pt, height: 40pt)\n#for n in range(11) [#page[#n]]";
    assert_same_as_official(&folder, text);
}

/// A realistic paper with everything together: chapters, photos, a drawing with
/// a photo in it, tables, maths, footnotes, references, code and colours.
#[test]
fn a_complete_paper_is_the_same() {
    let folder = TestFolder::new();
    copy_folder(&test_papers().join("everything"), &folder.path("paper"));
    let text = fs::read_to_string(folder.path("paper/main.typ")).unwrap();

    assert_same_as_official(&folder, &text);
}

fn test_papers() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../test_papers")
}

fn copy_folder(from: &Path, to: &Path) {
    fs::create_dir_all(to).unwrap();
    for entry in fs::read_dir(from).unwrap() {
        let from = entry.unwrap().path();
        let to = to.join(from.file_name().unwrap());
        if from.is_dir() {
            copy_folder(&from, &to);
        } else {
            fs::copy(from, to).unwrap();
        }
    }
}
