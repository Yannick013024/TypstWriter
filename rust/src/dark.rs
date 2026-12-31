//! Makes the dark version of a page.

use typst::foundations::Smart;
use typst::visualize::{Color, Paint};
use typst_layout::Page;

/// A copy of this page in dark mode. The original page stays as it is, because
/// the light page and the PDF need it.
pub fn dark_page(page: &Page) -> Page {
    let mut dark = page.clone();
    dark.fill = Smart::Custom(Some(Paint::Solid(Color::from_u8(0x1f, 0x1f, 0x1f, 255))));
    dark
}
