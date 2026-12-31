//! The page in dark mode: requirements R-019 and R-021. The numbers A1 to A9 are
//! the difficult cases in validation.md of the window phase.

mod common;

use std::collections::HashMap;

use common::TestFolder;
use rust_lib_typst_writer::api::PageImage;

/// The colour of the page in dark mode.
const PAGE: [u8; 4] = [0x1f, 0x1f, 0x1f, 255];

/// What black becomes in dark mode.
const INK: [u8; 4] = [0xec, 0xec, 0xec, 255];

/// Letters this large are drawn as a shape, so their inside has exactly the
/// colour of the text. Typst rounds the colour of smaller letters.
const LARGE: &str = "#set text(size: 150pt)\n";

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

/// The colour of what is on the page: the one that most pixels have, after the
/// colour of the page itself. The edges of a letter or a shape are mixed with
/// the page, but its inside has exactly this colour.
fn main_colour(image: &PageImage) -> [u8; 4] {
    let page = pixels(image).next().unwrap();
    let mut count = HashMap::new();
    for pixel in pixels(image).filter(|pixel| *pixel != page) {
        *count.entry(pixel).or_insert(0) += 1;
    }
    let most = count.into_iter().max_by_key(|(_, times)| *times);
    most.expect("something on the page").0
}

#[test]
fn r019_black_text_becomes_light_grey_a1() {
    let page = draw(&format!("{LARGE}I"), true);

    assert_eq!(main_colour(&page), INK);
}
