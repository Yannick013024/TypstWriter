//! Makes the dark version of a page.

use typst::foundations::Smart;
use typst::layout::{Frame, FrameItem};
use typst::visualize::{Color, Paint};
use typst_layout::Page;

/// A copy of this page in dark mode. The original page stays as it is, because
/// the light page and the PDF need it.
pub fn dark_page(page: &Page) -> Page {
    let mut dark = page.clone();
    dark.fill = Smart::Custom(Some(Paint::Solid(Color::from_u8(0x1f, 0x1f, 0x1f, 255))));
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
            text.fill = Paint::Solid(Color::from_u8(0xec, 0xec, 0xec, 255));
        }
        _ => {}
    }
    dark
}
