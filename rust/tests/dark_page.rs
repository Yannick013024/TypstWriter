//! The page in dark mode: requirements R-019 and R-021. The numbers A1 to A9 are
//! the difficult cases in validation.md of the window phase.

mod common;

use common::TestFolder;
use rust_lib_typst_writer::api::PageImage;

/// The colour of the page in dark mode.
const PAGE: [u8; 4] = [0x1f, 0x1f, 0x1f, 255];

/// Draws the first page of this text, one pixel per point.
fn draw(text: &str, dark: bool) -> PageImage {
    let paper = TestFolder::new().open_paper();
    assert_eq!(paper.compile(text.into()).problems, []);
    paper.draw(0, 1.0, dark).unwrap().expect("page 1")
}

/// Every pixel of an image, row by row.
fn pixels(image: &PageImage) -> impl Iterator<Item = [u8; 4]> {
    // `chunks` cuts the list into pieces of one pixel.
    image.rgba.chunks(4).map(|pixel| pixel.try_into().unwrap())
}

#[test]
fn r019_an_empty_page_is_dark_grey() {
    let page = draw("", true);

    let other = pixels(&page).find(|pixel| *pixel != PAGE);
    assert_eq!(other, None, "a pixel with another colour");
}
