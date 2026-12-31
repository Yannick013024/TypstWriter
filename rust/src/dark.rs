//! Makes the dark version of a page.

use std::collections::HashMap;
use std::sync::Arc;

use typst::foundations::{Bytes, Content, Smart};
use typst::layout::{Abs, Frame, FrameItem, Point, Sides, Size};
use typst::syntax::Span;
use typst::visualize::{
    Color, ColorSpace, Gradient, Image, ImageKind, Oklab, Paint, PixelEncoding, PixelFormat,
    ProcessColorSpace, RasterImage, Rgb,
};
use typst_layout::Page;
use typst_render::RenderOptions;

/// The colour of a dark page. White becomes this.
const PAGE: [u8; 3] = [0x1f, 0x1f, 0x1f];

/// The lightest colour on a dark page. Black becomes this.
const INK: [u8; 3] = [0xec, 0xec, 0xec];

/// The most pixels in the width or height of an SVG or PDF. Typst enlarges a
/// picture that needs more. A page on the screen is seldom larger than this.
const MAX_PIXELS: f64 = 4096.0;

/// A copy of this page in dark mode. The original page stays as it is, because
/// the light page and the PDF need it.
///
/// Pictures in it are made for this number of pixels per point.
pub fn dark_page(page: &Page, pixels_per_point: f64) -> Page {
    let mut dark = page.clone();
    let mut fill = page.fill_or_white().unwrap_or(Color::WHITE.into());
    darken(&mut fill);
    dark.fill = Smart::Custom(Some(fill));
    dark.frame = dark_frame(&page.frame, pixels_per_point);
    dark
}

/// A frame is a list of things on the page, each with its place.
fn dark_frame(frame: &Frame, pixels_per_point: f64) -> Frame {
    let mut dark = Frame::new(frame.size(), frame.kind());
    for (place, item) in frame.items() {
        dark.push(*place, dark_item(item, pixels_per_point));
    }
    dark
}

fn dark_item(item: &FrameItem, pixels_per_point: f64) -> FrameItem {
    let mut dark = item.clone();
    // `&mut dark` lets the lines below change the copy itself.
    match &mut dark {
        FrameItem::Group(group) => {
            // A group can be enlarged or rotated. This is how Typst calculates
            // the size of a picture in it.
            let enlarged = group.transform.sx.get().hypot(group.transform.kx.get());
            group.frame = dark_frame(&group.frame, pixels_per_point * enlarged);
        }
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
        FrameItem::Image(image, size, _) => {
            let visible = size.x.min(size.y).to_pt() * pixels_per_point > 0.0;
            match image.kind() {
                ImageKind::Svg(_) | ImageKind::Pdf(_) if visible => {
                    (*image, *size) = dark_drawing(image, *size, pixels_per_point);
                }
                // `Raster` is a photo, which keeps its colours.
                _ => {}
            }
        }
        _ => {}
    }
    dark
}

/// Draws an SVG or PDF alone on a transparent page, and makes a picture of it
/// with inverted pixels. Also gives the size of that picture: up to one pixel
/// larger, because half a pixel would make Typst stretch it, and less sharp.
fn dark_drawing(drawing: &Image, size: Size, pixels_per_point: f64) -> (Image, Size) {
    let longest = size.x.max(size.y).to_pt();
    let pixels_per_point = pixels_per_point.min(MAX_PIXELS / longest);
    // A little less than whole, because Typst rounds up after calculating.
    let whole = |length: Abs| {
        let pixels = (length.to_pt() * pixels_per_point).ceil();
        Abs::pt((pixels - 0.01) / pixels_per_point)
    };
    let whole_size = Size::new(whole(size.x), whole(size.y));
    let mut frame = Frame::hard(whole_size);
    let item = FrameItem::Image(drawing.clone(), size, Span::detached());
    frame.push(Point::zero(), item);
    let page = Page {
        frame,
        bleed: Sides::default(),
        fill: Smart::Custom(None),
        numbering: None,
        supplement: Content::empty(),
        number: 1,
    };
    let options = RenderOptions {
        pixel_per_pt: pixels_per_point.into(),
        ..Default::default()
    };
    let drawn = typst_render::render(&page, &options);

    let mut pixels = Vec::new();
    // A drawing has few colours, so each one is calculated once.
    let mut known = HashMap::new();
    for pixel in drawn.pixels() {
        // The colour was multiplied by its transparency.
        let pixel = pixel.demultiply();
        let colour = [pixel.red(), pixel.green(), pixel.blue(), pixel.alpha()];
        let dark = known.entry(colour).or_insert_with(|| {
            let [red, green, blue, alpha] = colour;
            dark_colour(&Color::from_u8(red, green, blue, alpha)).to_vec4_u8()
        });
        pixels.extend(*dark);
    }
    let format = PixelFormat {
        encoding: PixelEncoding::Rgba8,
        width: drawn.width(),
        height: drawn.height(),
    };
    // Only fails if the number of pixels does not fit the size.
    let picture = RasterImage::plain(Bytes::new(pixels), format).unwrap();
    (Image::plain(picture), whole_size)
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

/// Strong colours get up to this contrast with the dark page: the least that
/// the WCAG rules for websites ask for text.
const CLEAR: f32 = 4.5;

/// The colour that has the same contrast with the dark page as this colour has
/// with a white page. So clear text stays clear and faint text stays faint. No
/// colour becomes lighter than black does. The hue and the transparency stay
/// the same.
///
/// A strong colour with less contrast than `CLEAR` looks weaker on a dark page
/// than on a white one, so it moves towards that contrast.
fn dark_colour(colour: &Color) -> Color {
    let contrast = (light(&Color::WHITE) + 0.05) / (light(colour) + 0.05);
    let missing = (CLEAR - contrast).max(0.0);
    let contrast = contrast + missing * brighter(colour, contrast);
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

/// Which part of the missing contrast this colour gets, from 0 to 1. It grows
/// with the strength of the colour: a grey gets nothing, and there is no jump
/// between a grey and a colour. It also grows with the contrast: yellow behind
/// text must stay dark enough to read that text.
fn brighter(colour: &Color, contrast: f32) -> f32 {
    let colour = colour.to_oklab();
    // The strength is 0 for grey, 0.03 for a very light blue and 0.2 for green.
    let strength = (colour.a.hypot(colour.b) - 0.04) / 0.1;
    let distance = (contrast - 0.95) / 1.6;
    strength.clamp(0.0, 1.0) * distance.clamp(0.0, 1.0)
}

/// The colour with these two numbers of Oklab that gives this much light. Each
/// step halves the range in which the lightness must be.
fn with_light(wanted: f32, a: f32, b: f32) -> Rgb {
    let (mut dark, mut bright) = (0.0, 1.0);
    for _ in 0..16 {
        let middle = (dark + bright) / 2.0;
        if light(&Color::from(Oklab::new(middle, a, b, 1.0))) < wanted {
            dark = middle;
        } else {
            bright = middle;
        }
    }
    Color::from(Oklab::new(dark, a, b, 1.0)).to_rgb()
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

#[cfg(test)]
mod tests {
    use typst::visualize::SvgImage;

    use super::*;

    /// Someone can enlarge a logo a thousand times. Every pixel needs memory.
    #[test]
    fn the_picture_of_an_enormous_drawing_has_a_limit() {
        let svg = "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='60'/>";
        let svg = SvgImage::new(Bytes::from_string(svg)).unwrap();
        let size = Size::new(Abs::pt(100.0), Abs::pt(60.0));

        let (picture, _) = dark_drawing(&Image::plain(svg), size, 50.0);

        assert_eq!((picture.width(), picture.height()), (4096.0, 2458.0));
    }
}
