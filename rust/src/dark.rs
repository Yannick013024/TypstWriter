//! Makes the dark version of a page.

use typst::foundations::Smart;
use typst::layout::{Frame, FrameItem};
use typst::visualize::{Color, LinearRgb, Paint};
use typst_layout::Page;

/// The colour of a dark page. White becomes this.
const PAGE: [u8; 3] = [0x1f, 0x1f, 0x1f];

/// The lightest colour on a dark page. Black becomes this.
const INK: [u8; 3] = [0xec, 0xec, 0xec];

/// A copy of this page in dark mode. The original page stays as it is, because
/// the light page and the PDF need it.
pub fn dark_page(page: &Page) -> Page {
    let mut dark = page.clone();
    dark.fill = Smart::Custom(Some(Paint::Solid(solid(PAGE))));
    dark.frame = dark_frame(&page.frame);
    dark
}

/// A frame is a list of things on the page, each with its place.
fn dark_frame(frame: &Frame) -> Frame {
    let mut dark = Frame::new(frame.size(), frame.kind());
    for (place, item) in frame.items() {
        dark.push(*place, dark_item(item));
    }
    dark
}

fn dark_item(item: &FrameItem) -> FrameItem {
    let mut dark = item.clone();
    // `&mut dark` lets the lines below change the copy itself.
    match &mut dark {
        FrameItem::Text(text) => {
            if let Paint::Solid(colour) = &text.fill {
                text.fill = Paint::Solid(dark_colour(colour));
            }
        }
        _ => {}
    }
    dark
}

/// The colour that has the same contrast with the dark page as this colour has
/// with a white page. So clear text stays clear and faint text stays faint. No
/// colour becomes lighter than black does.
fn dark_colour(colour: &Color) -> Color {
    let contrast = (light(&Color::WHITE) + 0.05) / (light(colour) + 0.05);
    let wanted = contrast * (light(&solid(PAGE)) + 0.05) - 0.05;
    let wanted = wanted.min(light(&solid(INK)));
    Color::from(LinearRgb::new(wanted, wanted, wanted, 1.0))
}

/// How much light a colour gives, from 0 for black to 1 for white. The WCAG
/// rules for readable websites calculate the contrast with this and 0.05.
fn light(colour: &Color) -> f32 {
    let colour = colour.to_linear_rgb();
    0.2126 * colour.red + 0.7152 * colour.green + 0.0722 * colour.blue
}

fn solid([red, green, blue]: [u8; 3]) -> Color {
    Color::from_u8(red, green, blue, 255)
}
