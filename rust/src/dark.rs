//! Makes the dark version of a page.

use std::collections::HashMap;
use std::sync::{Arc, LazyLock, Mutex};

use typst::foundations::{Bytes, Content, Smart};
use typst::layout::{Abs, Frame, FrameItem, GroupItem, Point, Ratio, Sides, Size, Transform};
use typst::syntax::Span;
use typst::utils::hash128;
use typst::visualize::{
    Color, ColorSpace, Geometry, Gradient, Image, ImageKind, Oklab, Paint, PdfImage, PixelEncoding,
    PixelFormat, ProcessColorSpace, RasterFormat, RasterImage, RatioOrAngle, Rgb,
};
use typst_layout::Page;
use typst_render::RenderOptions;

/// The page on the screen.
struct Screen {
    size: Size,
    pixels_per_point: f64,
}

/// The dark versions of the colours in drawings. The app draws a page again after
/// every edit, and calculating a colour is slow. The room is reserved at once,
/// at the first drawing: growing step by step needs twice the memory for a while.
static KNOWN: LazyLock<Mutex<Known>> =
    LazyLock::new(|| Mutex::new(HashMap::with_capacity(MAX_KNOWN)));

/// Like a `Map` in JavaScript: from red, green and blue to the dark version.
type Known = HashMap<[u8; 3], [u8; 3]>;

/// The most colours to remember. These need about 4 MB. A gradient that fills the
/// whole page has about 100,000.
const MAX_KNOWN: usize = 450_000;

/// How each picture looks, by its hash: a number made from the whole content.
/// Searching a large file at every edit is slow.
static LOOKS: LazyLock<Mutex<HashMap<u128, Look>>> = LazyLock::new(Default::default);

/// In how many steps the colour between two stops of a gradient changes.
const STEPS: u32 = 32;

/// A copy of this page in dark mode. The original page stays as it is, because
/// the light page and the PDF need it.
///
/// Pictures in it are made for this number of pixels per point.
pub fn dark_page(page: &Page, pixels_per_point: f64) -> Page {
    let mut dark = page.clone();
    let mut fill = page.fill_or_white().unwrap_or(Color::WHITE.into());
    darken(&mut fill);
    dark.fill = Smart::Custom(Some(fill));
    let screen = Screen {
        size: page.frame.size(),
        pixels_per_point,
    };
    dark.frame = dark_frame(&page.frame, Transform::identity(), &screen);
    dark
}

/// A frame is a list of things on the page, each with its place. A group in it
/// has a frame of its own, and can be moved, enlarged or rotated: a `Transform`.
/// This one tells where the frame is on the page.
fn dark_frame(frame: &Frame, place: Transform, screen: &Screen) -> Frame {
    let mut dark = Frame::new(frame.size(), frame.kind());
    for (point, item) in frame.items() {
        // First the own place of the item, then the place of the frame.
        let place = place.pre_concat(Transform::translate(point.x, point.y));
        dark.push(*point, dark_item(item, place, screen));
    }
    dark
}

fn dark_item(item: &FrameItem, place: Transform, screen: &Screen) -> FrameItem {
    let mut dark = item.clone();
    // `&mut dark` lets the lines below change the copy itself.
    match &mut dark {
        FrameItem::Group(group) => {
            group.frame = dark_frame(&group.frame, place.pre_concat(group.transform), screen);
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
        FrameItem::Image(image, size, _) => match remembered_look(image) {
            // Without a visible part, the drawing can stay as it is.
            Look::Inverted => return dark_drawing(item, *size, place, screen).unwrap_or(dark),
            Look::OnWhite => return on_white(item, *size),
            Look::Unchanged => {}
        },
        _ => {}
    }
    dark
}

/// How a picture looks on the dark page.
#[derive(Clone, Copy)]
enum Look {
    Inverted,
    OnWhite,
    Unchanged,
}

/// A photo keeps its colours. A drawing or a logo is inverted, because its black
/// lines would disappear on the black page. A drawing with a photo inside keeps
/// its colours too, and gets a white background for its lines.
fn look(image: &Image) -> Look {
    let photo_inside = match image.kind() {
        // The file itself can be compressed, or have other names for its elements.
        // So this writes the drawing that Typst has read as a new, simple SVG.
        ImageKind::Svg(svg) => svg.tree().to_string(&Default::default()).contains("<image"),
        ImageKind::Pdf(pdf) => {
            contains(pdf.document().pdf().data().as_ref(), b"/Subtype", b"/Image")
                || has_inline_photo(pdf)
        }
        ImageKind::Raster(picture) if is_logo(picture) => return Look::Inverted,
        ImageKind::Raster(_) => return Look::Unchanged,
    };
    if photo_inside {
        Look::OnWhite
    } else {
        Look::Inverted
    }
}

/// The same as `look`, but only calculates the answer if the picture is new.
fn remembered_look(image: &Image) -> Look {
    let mut looks = LOOKS.lock().unwrap();
    *looks.entry(hash128(image)).or_insert_with(|| look(image))
}

/// Whether a PNG, GIF or WebP is a logo: it has a transparent background and few
/// colours. A photo that is cut out has a transparent background too, but many
/// colours.
fn is_logo(picture: &RasterImage) -> bool {
    let pixels = picture.dynamic();
    let is_file = matches!(picture.format(), RasterFormat::Exchange(_));
    if !is_file || !pixels.color().has_alpha() {
        return false;
    }
    let (mut all, mut transparent, mut opaque) = (0_u64, 0, 0);
    // How often each colour occurs. Nearly equal colours count as one: 64 steps
    // of red, green and blue.
    let mut count = vec![0_u64; 64 * 64 * 64];
    for pixel in pixels.to_rgba8().pixels() {
        let [red, green, blue, visible] = pixel.0;
        all += 1;
        if visible < 26 {
            transparent += 1;
        } else if visible >= 250 {
            opaque += 1;
            let [red, green, blue] = [red, green, blue].map(|part| usize::from(part / 4));
            count[(red * 64 + green) * 64 + blue] += 1;
        }
    }
    // At least 5% is background, more than the round corners of a screenshot. The 8
    // most common colours fill at least 75% of the opaque part.
    count.sort_unstable();
    let common: u64 = count.iter().rev().take(8).sum();
    opaque > 0 && transparent * 20 >= all && common * 4 >= opaque * 3
}

/// Whether the page of this PDF has a small photo between its drawing instructions.
/// These can be compressed, so the file itself does not show it.
fn has_inline_photo(pdf: &PdfImage) -> bool {
    let mut instructions = pdf.page().operations();
    while let Some(instruction) = instructions.next() {
        // "Begin image".
        if **instruction.operator == *b"BI" {
            return true;
        }
    }
    false
}

/// Whether a file has these two texts after each other. There can be spaces or
/// new lines between them.
fn contains(file: &[u8], first: &[u8], second: &[u8]) -> bool {
    // `windows` gives every piece of this length, like a loop over `file[i:i + n]`
    // in Python.
    let mut pieces = file.windows(first.len()).enumerate();
    pieces.any(|(place, piece)| {
        piece == first
            && file[place + first.len()..]
                .trim_ascii_start()
                .starts_with(second)
    })
}

/// The picture with a white rectangle behind it.
fn on_white(picture: &FrameItem, size: Size) -> FrameItem {
    let mut frame = Frame::soft(size);
    let white = Geometry::Rect(size).filled(Color::WHITE);
    frame.push(Point::zero(), FrameItem::Shape(white, Span::detached()));
    frame.push(Point::zero(), picture.clone());
    FrameItem::Group(GroupItem::new(frame))
}

/// Lets Typst draw an SVG or PDF alone on a transparent page, at its own place,
/// and makes a picture of it with inverted pixels. Only of the part that is on
/// the page, because an enlarged drawing would need much memory. Gives nothing if
/// no part of it is.
fn dark_drawing(
    drawing: &FrameItem,
    size: Size,
    place: Transform,
    screen: &Screen,
) -> Option<FrameItem> {
    let (start, part) = visible_part(size, place, screen)?;
    let back = place.invert()?;
    let mut group = GroupItem::new(Frame::soft(size));
    group.frame.push(Point::zero(), drawing.clone());
    group.transform = place.post_concat(Transform::translate(-start.x, -start.y));
    let mut frame = Frame::hard(part);
    frame.push(Point::zero(), FrameItem::Group(group));
    let options = RenderOptions {
        pixel_per_pt: screen.pixels_per_point.into(),
        ..Default::default()
    };
    let drawn = typst_render::render(&page_with(frame), &options);

    let mut pixels = Vec::new();
    let mut known = KNOWN.lock().unwrap();
    for pixel in drawn.pixels() {
        // The same as in `dark_colour`, with numbers from 0 to 255. The colour is
        // already multiplied by its transparency.
        let visible = pixel.alpha();
        let on_white = |part: u8| part + (255 - visible);
        let mix = [pixel.red(), pixel.green(), pixel.blue()].map(on_white);
        let from_black = |part: u8| {
            let part = f32::from(part) / f32::from(visible.max(1));
            (part.min(1.0) * 255.0).round() as u8
        };
        pixels.extend(remembered(&mut known, mix, MAX_KNOWN).map(from_black));
        pixels.push(visible);
    }
    let format = PixelFormat {
        encoding: PixelEncoding::Rgba8,
        width: drawn.width(),
        height: drawn.height(),
    };
    // Only fails if the number of pixels does not fit the size.
    let picture = Image::plain(RasterImage::plain(Bytes::new(pixels), format).unwrap());

    // The picture is already enlarged and rotated, so `back` undoes `place`.
    let mut group = GroupItem::new(Frame::soft(part));
    let picture = FrameItem::Image(picture, part, Span::detached());
    group.frame.push(start, picture);
    group.transform = back;
    Some(FrameItem::Group(group))
}

/// The part of the page with this drawing in it: where it starts, and its size. It
/// is a whole number of pixels, so that Typst does not stretch the picture.
fn visible_part(size: Size, place: Transform, screen: &Screen) -> Option<(Point, Size)> {
    let corners = [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0)]
        .map(|(x, y)| Point::new(size.x * x, size.y * y).transform(place));
    let pixels = screen.pixels_per_point;
    // Does the same for the width and for the height.
    let range = |corners: [Abs; 4], page: Abs| {
        let first = corners.into_iter().fold(page, Abs::min).max(Abs::zero());
        let last = corners.into_iter().fold(Abs::zero(), Abs::max).min(page);
        let first = (first.to_pt() * pixels).floor();
        // One pixel extra, because Typst is not exact in the last one.
        let last = (last.to_pt() * pixels).ceil() + 1.0;
        // A little less than whole, because Typst rounds up after calculating.
        let length = Abs::pt((last - first - 0.2) / pixels);
        (last - first > 1.0).then_some((Abs::pt(first / pixels), length))
    };
    let (left, width) = range(corners.map(|corner| corner.x), screen.size.x)?;
    let (top, height) = range(corners.map(|corner| corner.y), screen.size.y)?;
    Some((Point::new(left, top), Size::new(width, height)))
}

/// A transparent page with only these things on it.
fn page_with(frame: Frame) -> Page {
    Page {
        frame,
        bleed: Sides::default(),
        fill: Smart::Custom(None),
        numbering: None,
        supplement: Content::empty(),
        number: 1,
    }
}

/// The dark version of this colour, calculated only once. When the memory is
/// full, it starts again from empty.
fn remembered(known: &mut Known, colour: [u8; 3], most: usize) -> [u8; 3] {
    if let Some(dark) = known.get(&colour) {
        return *dark;
    }
    if known.len() >= most {
        known.clear();
    }
    let [red, green, blue] = colour;
    let dark = dark_colour(&Color::from_u8(red, green, blue, 255));
    let [red, green, blue, _] = dark.to_vec4_u8();
    known.insert(colour, [red, green, blue]);
    [red, green, blue]
}

/// Replaces the colour of a letter, a line or a shape.
fn darken(paint: &mut Paint) {
    match paint {
        Paint::Solid(colour) => *colour = dark_colour(colour),
        Paint::Gradient(gradient) => {
            let dark = dark_stops(gradient);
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
            *stops = dark;
            // The way of mixing hardly matters any more: the stops are close.
            *space = ColorSpace::Process(ProcessColorSpace::Srgb);
        }
        // A pattern of the user keeps its own colours.
        Paint::Tiling(_) => {}
    }
}

/// The colours of a gradient with their places, called stops. Typst mixes the
/// colours between two stops, and a mix of two dark colours is not the dark
/// version of the mix. So this adds many stops, each with its own dark colour.
fn dark_stops(gradient: &Gradient) -> Vec<(Color, Ratio)> {
    let mut stops = Vec::new();
    let mut previous: Option<&(Color, Ratio)> = None;
    for stop in gradient.stops_ref() {
        // Two stops at one place are a hard edge: nothing comes between them.
        if let Some(previous) = previous.filter(|previous| previous.1 < stop.1) {
            for step in 1..STEPS {
                let part = f64::from(step) / f64::from(STEPS);
                let place = previous.1 + (stop.1 - previous.1) * part;
                let colour = gradient.sample(RatioOrAngle::Ratio(place));
                stops.push((dark_colour(&colour), place));
            }
        }
        stops.push((dark_colour(&stop.0), stop.1));
        previous = Some(stop);
    }
    stops
}

/// The dark version of a colour, with the same transparency. What someone sees is
/// a half-transparent colour mixed with the page. So this turns that mix into its
/// dark version, and finds the colour that gives it on the black page.
///
/// On top of something else than the page, this is an approximation. The same is
/// true for a colour that would have to be brighter than the screen can show.
fn dark_colour(colour: &Color) -> Color {
    let start = colour.to_rgb();
    let visible = start.alpha;
    let on_white = |part: f32| part * visible + 1.0 - visible;
    let (red, green, blue) = (start.red, start.green, start.blue);
    let mix = Rgb::new(on_white(red), on_white(green), on_white(blue), 1.0);

    let dark = inverted(&mix.into()).to_rgb();
    // An invisible colour does not matter: this prevents 0 / 0.
    let from_black = |part: f32| (part / visible.max(1e-6)).min(1.0);
    let (red, green, blue) = (dark.red, dark.green, dark.blue);
    Rgb::new(
        from_black(red),
        from_black(green),
        from_black(blue),
        visible,
    )
    .into()
}

/// The dark version of a colour without transparency. White becomes black, and
/// black becomes white. Every two colours keep the same contrast with each other,
/// so what is clear stays clear and what is faint stays faint. The hue also stays
/// the same.
fn inverted(colour: &Color) -> Color {
    // The contrast of two colours is (light of one + 0.05) / (light of the other
    // + 0.05). This turns each of those numbers n into 0.0525 / n, so the
    // contrast stays the same, but what was lighter is now darker.
    let wanted = 0.05 * 1.05 / (light(colour) + 0.05) - 0.05;

    // Oklab is a way to write colours: a lightness, and two numbers a and b. Seen
    // as a point, its direction is the hue and its distance to 0 the strength.
    let start = colour.to_oklab();
    let strength = start.a.hypot(start.b);
    let length = strength.max(1e-6); // Grey has no hue: this prevents 0 / 0.
    let hue = (start.a / length, start.b / length);

    // A light yellow can be strong, but a dark one cannot. Cutting off what does
    // not fit would make a pale and a strong yellow the same. This formula makes
    // the strongest colour of before the strongest one of now, and hardly
    // changes a pale colour.
    let before = strongest(light(colour), hue).max(length);
    let now = strongest(wanted, hue).max(1e-6);
    let too_much = (1.0 / now - 1.0 / before).max(0.0);
    let strength = strength / (1.0 + strength * too_much);
    with_light(wanted, hue.0 * strength, hue.1 * strength).into()
}

/// The largest strength that a screen can show in this hue with this much light.
/// Each step halves the range in which it must be.
///
/// Twice the lightness and twice the strength give the same mix of red, green
/// and blue, with 2 * 2 * 2 times as much light. So one dark example of a mix
/// tells what the mix looks like with any other light.
fn strongest(wanted: f32, hue: (f32, f32)) -> f32 {
    // Dark enough to stay below the most that a screen can show.
    let lightness = 0.1;
    let (mut possible, mut too_strong) = (0.0, lightness);
    let mut found = 0.0;
    for _ in 0..14 {
        let strength = (possible + too_strong) / 2.0;
        let (a, b) = (hue.0 * strength, hue.1 * strength);
        let example = Color::from(Oklab::new(lightness, a, b, 1.0));
        let more_light = wanted / light(&example);
        let parts = example.to_linear_rgb();
        let parts = [parts.red, parts.green, parts.blue].map(|part| part * more_light);
        // Typst cuts off what a screen cannot show below 0.
        if parts.iter().all(|part| *part > 0.0 && *part < 1.0) {
            possible = strength;
            found = strength * more_light.cbrt();
        } else {
            too_strong = strength;
        }
    }
    found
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

#[cfg(test)]
mod tests {
    use std::collections::HashSet;

    use typst::visualize::SvgImage;

    use super::*;

    /// Gives the most pixels in one picture, if Typst draws this frame with one
    /// pixel per point.
    fn most_pixels(frame: &Frame, place: Transform) -> f64 {
        let items = frame.items().map(|(point, item)| {
            let place = place.pre_concat(Transform::translate(point.x, point.y));
            match item {
                FrameItem::Group(group) => {
                    most_pixels(&group.frame, place.pre_concat(group.transform))
                }
                FrameItem::Image(_, size, _) => {
                    let enlarged = place.sx * place.sy - place.kx * place.ky;
                    size.x.to_pt() * size.y.to_pt() * enlarged.get().abs()
                }
                _ => 0.0,
            }
        });
        items.fold(0.0, f64::max)
    }

    /// Someone can enlarge a logo a thousand times. Every pixel needs memory, so
    /// only what is on the page becomes a picture.
    #[test]
    fn r019_the_picture_of_a_drawing_is_never_larger_than_the_page() {
        let svg = "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='60'/>";
        let svg = Image::plain(SvgImage::new(Bytes::from_string(svg)).unwrap());
        let size = Size::new(Abs::pt(100.0), Abs::pt(60.0));
        let mut inside = Frame::soft(size);
        let point = Point::new(Abs::pt(-30.0), Abs::pt(-20.0));
        inside.push(point, FrameItem::Image(svg, size, Span::detached()));
        let mut group = GroupItem::new(inside);
        group.transform = Transform::scale(Ratio::new(9.0), Ratio::new(9.0));
        let mut frame = Frame::hard(Size::new(Abs::pt(300.0), Abs::pt(200.0)));
        frame.push(Point::zero(), FrameItem::Group(group));

        let dark = dark_page(&page_with(frame), 1.0);

        // One pixel more on each side, for rounding.
        let most = most_pixels(&dark.frame, Transform::identity());
        assert!(most <= 301.0 * 201.0, "{most} pixels");
    }

    #[test]
    fn r019_the_remembered_colours_are_right_and_have_a_limit() {
        let mut known = HashMap::new();
        // Twice, so also after the memory was full and emptied.
        for colour in many_colours().take(100).chain(many_colours().take(100)) {
            let [red, green, blue, _] = colour.to_vec4_u8();
            let dark = remembered(&mut known, [red, green, blue], 30);

            assert_eq!(dark, dark_colour(&colour).to_vec4_u8()[..3]);
            assert!(known.len() <= 30, "{} colours", known.len());
        }
    }

    /// 5832 colours, evenly over everything that a screen can show.
    fn many_colours() -> impl Iterator<Item = Color> {
        let part = |i: u32| (i % 18 * 15) as u8;
        (0..18 * 18 * 18).map(move |i| Color::from_u8(part(i / 324), part(i / 18), part(i), 255))
    }

    /// A screen rounds colours, so there a few of them can still be the same.
    #[test]
    fn r019_no_two_colours_become_the_same() {
        // In steps that are a thousand times smaller than those of a screen.
        let dark = many_colours().map(|colour| {
            let dark = dark_colour(&colour).to_rgb();
            [dark.red, dark.green, dark.blue].map(|part| (part * 255_000.0).round() as i32)
        });

        assert_eq!(dark.collect::<HashSet<_>>().len(), 5832);
    }

    #[test]
    fn r019_every_colour_keeps_its_hue_and_contrast() {
        for colour in many_colours() {
            let dark = dark_colour(&colour);
            let product = (light(&colour) + 0.05) * (light(&dark) + 0.05);
            assert!((product / 0.0525 - 1.0).abs() < 0.001, "{colour:?}");

            let (before, after) = (colour.to_oklab(), dark.to_oklab());
            if before.a.hypot(before.b) > 0.01 && after.a.hypot(after.b) > 0.001 {
                let turned = before.b.atan2(before.a) - after.b.atan2(after.a);
                assert!(turned.sin().abs() < 0.02, "{colour:?} became {dark:?}");
            }
        }
    }

    /// A pale and a strong yellow with the same light only differ in strength.
    /// The dark page cannot show the strong one, but it must stay the stronger.
    #[test]
    fn r019_a_stronger_colour_stays_stronger() {
        for degrees in (0..360).step_by(30) {
            let (a, b) = (degrees as f32).to_radians().sin_cos();
            for light in [0.05, 0.2, 0.5, 0.7, 0.9] {
                let mut before = -1.0;
                for strength in (0..).map(|i| i as f32 * 0.02) {
                    let colour = with_light(light, a * strength, b * strength);
                    let parts = [colour.red, colour.green, colour.blue];
                    if parts.iter().any(|part| *part <= 0.0 || *part >= 1.0) {
                        break; // Not even a light page can show this.
                    }
                    let dark = dark_colour(&colour.into()).to_oklab();
                    let after = dark.a.hypot(dark.b);
                    let place = format!("{degrees} degrees, light {light}, strength {strength}");
                    assert!(after > before + 0.0002, "{place}: {before} became {after}");
                    before = after;
                }
            }
        }
    }
}
