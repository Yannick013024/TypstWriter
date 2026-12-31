//! Makes the dark version of a page.

use std::sync::Arc;

use typst::foundations::Smart;
use typst::layout::{Frame, FrameItem};
use typst::visualize::{Color, ColorSpace, Gradient, LinearRgb, Oklab, Paint, ProcessColorSpace};
use typst_layout::Page;

/// The colour of a dark page. White becomes this.
const PAGE: [u8; 3] = [0x1f, 0x1f, 0x1f];

/// The lightest colour on a dark page. Black becomes this.
const INK: [u8; 3] = [0xec, 0xec, 0xec];

/// A copy of this page in dark mode. The original page stays as it is, because
/// the light page and the PDF need it.
pub fn dark_page(page: &Page) -> Page {
    let mut dark = page.clone();
    // `Custom` means: chosen by the user. That can also be: no colour at all.
    let fill = match &page.fill {
        Smart::Custom(Some(fill)) => dark_paint(fill),
        Smart::Custom(None) | Smart::Auto => Paint::Solid(solid(PAGE)),
    };
    dark.fill = Smart::Custom(Some(fill));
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
        FrameItem::Group(group) => group.frame = dark_frame(&group.frame),
        FrameItem::Text(text) => {
            darken(&mut text.fill);
            if let Some(outline) = &mut text.stroke {
                darken(&mut outline.paint);
            }
        }
        FrameItem::Shape(shape, _) => {
            if let Some(inside) = &mut shape.fill {
                darken(inside);
            }
            if let Some(line) = &mut shape.stroke {
                darken(&mut line.paint);
            }
        }
        _ => {}
    }
    dark
}

fn dark_paint(paint: &Paint) -> Paint {
    let mut dark = paint.clone();
    darken(&mut dark);
    dark
}

/// Replaces the colour of a letter, a line or a shape.
fn darken(paint: &mut Paint) {
    match paint {
        Paint::Solid(colour) => *colour = dark_colour(colour),
        Paint::Gradient(gradient) => {
            // `make_mut` copies the gradient first if the original page uses it.
            let (stops, space) = match gradient {
                Gradient::Linear(linear) => {
                    let linear = Arc::make_mut(linear);
                    (&mut linear.stops, &mut linear.space)
                }
                Gradient::Radial(radial) => {
                    let radial = Arc::make_mut(radial);
                    (&mut radial.stops, &mut radial.space)
                }
                Gradient::Conic(conic) => {
                    let conic = Arc::make_mut(conic);
                    (&mut conic.stops, &mut conic.space)
                }
            };
            for (colour, _) in stops {
                *colour = dark_colour(colour);
            }
            // An ink for a printer cannot be mixed with the colours of a screen.
            if let ColorSpace::Spot(_) = space {
                *space = ColorSpace::Process(ProcessColorSpace::Oklab);
            }
        }
        // A pattern of the user keeps its own colours.
        Paint::Tiling(_) => {}
    }
}

/// The colour that has the same contrast with the dark page as this colour has
/// with a white page. So clear text stays clear and faint text stays faint. No
/// colour becomes lighter than black does. The hue and the transparency stay the same.
fn dark_colour(colour: &Color) -> Color {
    let contrast = (light(&Color::WHITE) + 0.05) / (light(colour) + 0.05);
    let wanted = contrast * (light(&solid(PAGE)) + 0.05) - 0.05;
    let wanted = wanted.min(light(&solid(INK)));

    // Oklab is a way to write colours: a lightness, and two numbers for the hue
    // and its strength. A strong colour does not exist in every lightness. So
    // this looks for the largest part of its strength that does: 0 is grey.
    let start = colour.to_oklab();
    let (a, b) = (start.a, start.b);
    let (mut possible, mut too_strong) = (0.0, 1.0);
    for _ in 0..10 {
        let strength = (possible + too_strong) / 2.0;
        let found = with_light(wanted, a * strength, b * strength);
        // Typst cuts off what a screen cannot show: exactly at 0 or 1.
        let parts = [found.red, found.green, found.blue];
        if parts.iter().all(|part| *part > 0.0 && *part < 1.0) {
            possible = strength;
        } else {
            too_strong = strength;
        }
    }
    Color::from(with_light(wanted, a * possible, b * possible)).with_alpha(start.alpha)
}

/// The colour with these two numbers of Oklab that gives this much light. Each
/// step halves the range in which the lightness must be.
fn with_light(wanted: f32, a: f32, b: f32) -> LinearRgb {
    let (mut dark, mut bright) = (0.0, 1.0);
    for _ in 0..16 {
        let middle = (dark + bright) / 2.0;
        if light(&Color::from(Oklab::new(middle, a, b, 1.0))) < wanted {
            dark = middle;
        } else {
            bright = middle;
        }
    }
    Color::from(Oklab::new(dark, a, b, 1.0)).to_linear_rgb()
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
