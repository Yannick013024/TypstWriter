//! The page in dark mode: requirements R-019 and R-021. The numbers A1 to A9 are
//! the difficult cases in validation.md of the window phase.

use std::collections::HashMap;

use rust_lib_typst_writer::api::{PageImage, Paper};
use typst::visualize::Color;

/// The colour of the page in dark mode.
const PAGE: [u8; 4] = [0, 0, 0, 255];

/// What black becomes in dark mode.
const INK: [u8; 4] = [255, 255, 255, 255];

/// Letters this large are drawn as a shape, so their inside has exactly the
/// colour of the text. Typst rounds the colour of smaller letters.
const LARGE: &str = "#set text(size: 150pt)\n";

/// A paper with this text, that can use the pictures in test_papers/dark/.
fn paper(text: &str) -> Paper {
    let folder = concat!(env!("CARGO_MANIFEST_DIR"), "/../test_papers/dark");
    let paper = Paper::open(folder.into(), "main.typ".into()).unwrap();
    assert_eq!(paper.compile(text.into()).problems, []);
    paper
}

/// Draws the first page of this text, one pixel per point.
fn draw(text: &str, dark: bool) -> PageImage {
    paper(text).draw(0, 1.0, dark).unwrap().expect("page 1")
}

/// Every pixel of an image, row by row.
fn pixels(image: &PageImage) -> impl Iterator<Item = [u8; 4]> {
    // `chunks` cuts the list into pieces of one pixel.
    image.rgba.chunks(4).map(|pixel| pixel.try_into().unwrap())
}

#[test]
fn r019_an_empty_page_is_black() {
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
fn r019_black_text_becomes_white_a1() {
    let page = draw(&format!("{LARGE}I"), true);

    assert_eq!(main_colour(&page), INK);
}

/// How clearly two colours differ, from 1 to 21, as in the WCAG rules for
/// websites. Text needs 4.5.
fn contrast(one: [u8; 4], other: [u8; 4]) -> f64 {
    let light = |colour: [u8; 4]| {
        let [red, green, blue] = [0, 1, 2].map(|i| {
            let part = f64::from(colour[i]) / 255.0;
            if part <= 0.04045 {
                part / 12.92
            } else {
                ((part + 0.055) / 1.055).powf(2.4)
            }
        });
        0.2126 * red + 0.7152 * green + 0.0722 * blue + 0.05
    };
    let (one, other) = (light(one), light(other));
    one.max(other) / one.min(other)
}

/// The contrast of this text with the page, on the light and on the dark page.
fn contrasts(text: &str) -> (f64, f64) {
    let [light, dark] = [false, true].map(|dark| {
        let page = draw(text, dark);
        contrast(main_colour(&page), pixels(&page).next().unwrap())
    });
    println!("light {light:.2}, dark {dark:.2}: {text:?}");
    (light, dark)
}

#[test]
fn r019_grey_text_stays_as_faint_as_it_was_a3() {
    let (light, dark) = contrasts(&format!("{LARGE}#text(gray)[I]"));

    assert!((light - dark).abs() < 0.1, "{light} became {dark}");
}

/// The hue in degrees: about 30 for red, 140 for green and 260 for blue. This
/// is the one of Oklch, in which colours of one hue also look like one hue.
fn hue([red, green, blue, _]: [u8; 4]) -> f32 {
    let colour = Color::from_u8(red, green, blue, 255);
    colour.to_oklch().hue.into_positive_degrees()
}

#[test]
fn r019_coloured_text_keeps_its_hue_a2() {
    for name in ["blue", "maroon", "purple", "green", "red", "navy", "orange"] {
        let text = format!("{LARGE}#text({name})[I]");
        let [light, dark] = [false, true].map(|dark| hue(main_colour(&draw(&text, dark))));

        assert!((light - dark).abs() < 4.0, "{name}: {light} became {dark}");
    }
}

#[test]
fn r019_a_transparent_watermark_stays_faint_a3() {
    let draft = "#set text(size: 150pt, fill: rgb(0, 0, 0, 10%))\nDRAFT";
    let (light, dark) = contrasts(draft);

    // Not exactly equal, because the colour is mixed with that of the page.
    assert!((light - dark).abs() < 0.2, "{light} became {dark}");
}

/// Checks that everything that is clearly visible on the light page is so on the
/// dark page too. What stays black by mistake is not, on a black page.
fn assert_nothing_is_lost(text: &str) {
    let [light, dark] = [false, true].map(|dark| {
        let image = draw(text, dark);
        let page = pixels(&image).next().unwrap();
        pixels(&image).filter(|p| contrast(*p, page) > 3.0).count()
    });
    // At the edge of a letter, a few pixels can differ.
    assert!(dark >= light - light / 100, "{light} became {dark}: {text}");
}

#[test]
fn r019_the_line_of_a_fraction_is_light_a1() {
    // A root has a line too.
    let formula = "#set text(size: 150pt)\n$ frac(1, sqrt(2)) $";

    assert_nothing_is_lost(formula);
}

#[test]
fn r019_a_filled_shape_is_light_a6() {
    let dot = draw("#circle(radius: 50pt, fill: black)", true);

    assert_eq!(main_colour(&dot), INK);
}

#[test]
fn r019_the_border_of_a_filled_box_is_light() {
    let text = "#rect(width: 100pt, height: 60pt, fill: white, stroke: 10pt + black)";

    assert_nothing_is_lost(text);
}

/// Typst puts what is rotated, cut off or in a box in a group of its own.
#[test]
fn r019_text_in_a_rotated_box_is_light() {
    let text = format!("{LARGE}#rotate(12deg, box(clip: true, [I #rotate(9deg)[I]]))");

    assert_nothing_is_lost(&text);
    assert_eq!(main_colour(&draw(&text, true)), INK);
}

#[test]
fn r019_the_outline_of_a_letter_is_light() {
    let text = "#set text(size: 150pt, fill: white, stroke: 5pt + black)\nI";

    assert_nothing_is_lost(text);
}

#[test]
fn r019_a_gradient_is_inverted_a6() {
    for kind in ["linear", "radial", "conic"] {
        let fill = format!("gradient.{kind}(black, rgb(\"#333333\"))");
        let text = format!("#circle(radius: 50pt, fill: {fill})");

        assert_nothing_is_lost(&text);
        let lightest = pixels(&draw(&text, true)).map(|pixel| pixel[0]).max();
        assert_eq!(lightest, Some(INK[0]), "{kind}");
    }
}

/// Checks that every pixel differs as much from the dark page as it differs from
/// the light page. The part is the largest difference allowed: 0.02 is 2%.
fn assert_every_pixel_keeps_its_contrast(text: &str, part: f64) {
    let text = format!("#set page(width: 300pt, height: 300pt, margin: 0pt)\n{text}");
    let (light, dark) = (draw(&text, false), draw(&text, true));
    let mut worst = (0.0, String::new());
    for (light, dark) in pixels(&light).zip(pixels(&dark)) {
        let (before, after) = (contrast(light, [255; 4]), contrast(dark, PAGE));
        let change = (after / before - 1.0).abs();
        if change > worst.0 {
            worst = (
                change,
                format!("{light:?} {before:.2}, {dark:?} {after:.2}"),
            );
        }
    }
    println!("{worst:?}: {text}");
    assert!(worst.0 <= part, "{worst:?}: {text}");
}

/// Not only the colours that the user chose, but also every mix between them.
#[test]
fn r019_every_place_in_a_gradient_keeps_its_contrast_a6() {
    for gradient in [
        "linear(black, white)",
        "linear(navy, white, angle: 30deg)",
        "linear(white, blue)",
        "linear(red, blue, space: oklch)",
        "linear(red, yellow, space: color.hsl)",
        "linear((red, 0%), (blue, 50%), (white, 50%), (green, 100%))",
        "linear(black, white).sharp(5)",
        "linear(black, white).repeat(4, mirror: true)",
        "linear(..color.map.viridis)",
        "linear(rgb(0, 0, 0, 50%), rgb(180, 100, 40, 50%))",
        "linear(rgb(0, 0, 0, 70%), rgb(40, 80, 160, 0%))",
        "radial(yellow, purple, center: (30%, 40%))",
        "conic(white, maroon, angle: 45deg)",
    ] {
        let fill = format!("#rect(width: 100%, height: 100%, fill: gradient.{gradient})");
        assert_every_pixel_keeps_its_contrast(&fill, 0.02);
    }
}

#[test]
fn r019_a_page_with_a_gradient_as_its_colour_is_dark_a5() {
    let page = "#set page(fill: gradient.linear(white, blue))";

    assert_every_pixel_keeps_its_contrast(page, 0.02);
}

#[test]
fn r019_text_with_a_gradient_is_inverted() {
    let text = "#set text(size: 150pt, fill: gradient.linear(black, rgb(\"#333333\")))\nI";

    assert_nothing_is_lost(text);
}

/// The legend of a map is a gradient, and its cells are samples of it.
#[test]
fn r019_a_legend_and_its_cells_keep_the_same_colours_a6() {
    for gradient in [
        "linear(white, blue)",
        "linear(white, black)",
        "linear(navy, white)",
    ] {
        let map = format!(
            "#set page(width: 300pt, height: 20pt, margin: 0pt)
            #let map = gradient.{gradient}
            #place(rect(width: 100%, height: 10pt, fill: map))
            #place(dy: 10pt, stack(dir: ltr, ..range(30).map(i =>
                rect(width: 10pt, height: 10pt, fill: map.sample((i + 0.5) * 100% / 30)))))"
        );
        let page = draw(&map, true);
        let at = |x: usize, y: usize| pixels(&page).nth(y * 300 + x).unwrap();
        for middle in (5..300).step_by(10) {
            let difference = contrast(at(middle, 5), at(middle, 15));
            assert!(difference < 1.03, "{gradient}, {middle}: {difference}");
        }
    }
}

/// An ink for a printer has its own way of mixing, which refuses other colours.
#[test]
fn r019_a_gradient_of_a_printing_ink_is_inverted() {
    let text = "#let ink = color.spot(\"Test ink\", black)
        #circle(radius: 50pt, fill: gradient.linear(ink.tint(100%), ink.tint(80%)))";

    assert_nothing_is_lost(text);
}

#[test]
fn r019_a_page_with_its_own_colour_is_dark_a5() {
    let page = draw("#set page(fill: rgb(\"#fffbe6\"))", true);

    let colour = pixels(&page).next().unwrap();
    println!("{colour:?}");
    // As close to the ordinary dark page as it was to white.
    assert!(contrast(colour, PAGE) < 1.1, "{colour:?}");
    assert_ne!(colour, PAGE, "the page keeps a colour of its own");
    assert_eq!(pixels(&page).find(|pixel| *pixel != colour), None);
}

#[test]
fn r019_a_page_without_a_colour_is_dark_a5() {
    let page = draw("#set page(fill: none)", true);

    assert_eq!(pixels(&page).find(|pixel| *pixel != PAGE), None);
}

/// A black bar on a transparent background, 100 by 60 points.
const LOGO: &str = "#let logo(..size) = image(..size, bytes(\"<svg \
    xmlns='http://www.w3.org/2000/svg' width='100' height='60'>\
    <rect x='10' y='20' width='80' height='20'/></svg>\"))\n";

#[test]
fn r019_a_logo_as_svg_is_light_a9() {
    let text = format!("{LOGO}#logo(width: 100pt)");

    assert_eq!(main_colour(&draw(&text, true)), INK);
    assert_nothing_is_lost(&text);
}

/// The pixels with a mix of the two colours of a page. More of them make an
/// image less sharp.
fn mixed(image: &PageImage) -> usize {
    let (page, main) = (pixels(image).next().unwrap(), main_colour(image));
    pixels(image).filter(|p| *p != page && *p != main).count()
}

#[test]
fn r019_an_enlarged_logo_is_as_sharp_as_on_the_light_page_a9() {
    let text = format!(
        "{LOGO}#place(dx: 150pt, dy: 200pt, scale(400%, rotate(90deg, logo(width: 100pt))))"
    );
    let [light, dark] = [false, true].map(|dark| mixed(&draw(&text, dark)));

    assert!(dark <= light + light / 10, "{light} became {dark}");
}

/// A picture is seldom a whole number of pixels wide.
#[test]
fn r019_a_logo_of_any_size_is_as_sharp_as_on_the_light_page_a9() {
    for width in ["60.1pt", "77.3pt", "99.5pt", "120.8pt", "333.3pt"] {
        let text = format!("{LOGO}#place(logo(width: {width}))");
        let [light, dark] = [false, true].map(|dark| mixed(&draw(&text, dark)));

        assert!(dark <= light + light / 10, "{width}: {light} became {dark}");
    }
}

/// Only a part of these drawings is on the page. That part must be the right one.
#[test]
fn r019_the_visible_part_of_a_drawing_keeps_its_contrast_a9() {
    let logo = "image(\"logo.svg\", width: 200pt)";
    for drawing in [
        "#place(dx: -400pt, dy: -90pt, image(\"logo.svg\", width: 900pt))".into(),
        format!("#place(dx: 250pt, dy: 270pt, {logo})"),
        format!("#place(dx: -50pt, rotate(200deg, scale(x: 300%, y: -400%, {logo})))"),
        format!(
            "#place(dx: 20pt, box(clip: true, width: 90pt, height: 80pt, scale(400%, {logo})))"
        ),
        format!("#place(dx: 40pt, rotate(30deg, skew(ax: 20deg, {logo})))"),
        "#place(dy: -30pt, rotate(8deg, image(\"logo.pdf\", width: 500pt)))".into(),
    ] {
        // At an edge, the dark colour is sometimes brighter than its transparency
        // allows.
        assert_every_pixel_keeps_its_contrast(&drawing, 0.05);
    }
}

#[test]
fn r019_a_logo_with_a_strange_size_does_not_crash() {
    for logo in [
        "#scale(0%, logo(width: 100pt))",
        "#scale(x: 0%, logo(width: 100pt))",
        "#scale(-100%, logo(width: 100pt))",
        "#logo(width: 0pt)",
        "#logo(width: 0.001pt)",
        "#logo(width: 100pt, height: 0pt)",
    ] {
        println!("{logo}");
        draw(&format!("{LOGO}{logo}"), false);
        draw(&format!("{LOGO}{logo}"), true);
    }
}

/// The app remembers the dark colours of drawings, because it draws the page
/// again after every edit.
#[test]
fn r019_a_drawing_stays_the_same_when_it_is_drawn_again() {
    let file = |name: &str| draw(&format!("#image(\"{name}\", width: 300pt)"), true);
    let first = file("chart.svg");
    file("logo.pdf");
    draw("#image(\"chart.svg\", width: 300pt)", false);

    assert!(first == file("chart.svg"));
}

/// The same colour twice: first as it is, then half transparent. None of its
/// parts is 0 or 255, so a mistake cannot be cut off.
#[test]
fn r019_a_half_transparent_part_of_a_drawing_keeps_its_contrast() {
    for (colour, visible) in [("#b46428", 0.5), ("#2850a0", 0.3), ("#000000", 0.5)] {
        let svg = format!(
            "<svg xmlns='http://www.w3.org/2000/svg' width='300' height='300'>\
            <rect width='150' height='300' fill='{colour}'/><rect x='150' width='150' \
            height='300' fill='{colour}' fill-opacity='{visible}'/></svg>"
        );
        let svg = svg.replace('#', "\\u{23}"); // A # would start code.
        let image = format!("#image(bytes(\"{svg}\"), width: 300pt)");
        // Typst rounds once more when it puts a half-transparent picture on the
        // page: a grey of 108 becomes 106.
        assert_every_pixel_keeps_its_contrast(&image, 0.035);
    }
}

#[test]
fn r019_a_logo_as_pdf_is_light_a9() {
    let text = "#image(\"logo.pdf\", width: 300pt)";

    assert_eq!(main_colour(&draw(text, true)), INK);
    assert_nothing_is_lost(text);
}

/// Black lines on a transparent background would disappear on the black page. The
/// small one is 142 pixels wide, and has many nearly equal colours.
#[test]
fn r019_a_logo_as_a_picture_keeps_its_contrast() {
    for name in ["logo.png", "logo-small.png", "logo.gif", "logo.webp"] {
        for picture in [
            format!("#image(\"{name}\", width: 300pt)"),
            format!("#rotate(20deg, image(\"{name}\", width: 200pt))"),
        ] {
            assert_every_pixel_keeps_its_contrast(&picture, 0.05);
        }
    }
}

/// A logo that nearly fills its picture has little background. Of this picture,
/// with one shade of red, only 8% is transparent.
#[test]
fn r019_a_logo_with_little_background_is_inverted() {
    let middle = |dark| {
        let page = draw(
            "#set page(margin: 0pt)\n#image(\"glass.png\", width: 80pt)",
            dark,
        );
        pixels(&page).nth((40 * page.width + 40) as usize).unwrap()
    };

    let (light, dark) = (
        contrast(middle(false), [255; 4]),
        contrast(middle(true), PAGE),
    );
    assert!((dark / light - 1.0).abs() < 0.05, "{light} became {dark}");
}

/// A white logo cannot be seen on white paper, so also not on the black page. At
/// its own size: Typst gives a picture grey edges when it makes it smaller.
#[test]
fn r019_a_white_logo_becomes_black() {
    let logo = "#set page(margin: 0pt)\n#image(\"logo-white.png\", width: 354pt)";

    let light = draw(logo, false);
    assert_eq!(pixels(&light).find(|pixel| *pixel != [255; 4]), None);
    let dark = draw(logo, true);
    assert_eq!(pixels(&dark).find(|pixel| *pixel != PAGE), None);
}

#[test]
fn r019_coloured_text_keeps_its_contrast_with_the_page_a2() {
    for name in ["blue", "maroon", "purple", "green", "red", "eastern"] {
        let (light, dark) = contrasts(&format!("{LARGE}#text({name})[I]"));

        assert!((light - dark).abs() < 0.15, "{name}: {light} became {dark}");
    }
}

/// Colours that students meet: the 18 names of Typst, and the colours of charts
/// in Matplotlib and other programs (tab10, Okabe-Ito and Set3).
const COLOURS: [(&str, &str); 4] = [
    (
        "Typst",
        "000000 aaaaaa dddddd ffffff 001f3f 0074d9 7fdbff 39cccc 239dad \
         b10dc9 f012be 85144b ff4136 ff851b ffdc00 3d9970 2ecc40 01ff70",
    ),
    (
        "tab10",
        "1f77b4 ff7f0e 2ca02c d62728 9467bd 8c564b e377c2 7f7f7f bcbd22 17becf",
    ),
    (
        "Okabe-Ito",
        "000000 e69f00 56b4e9 009e73 f0e442 0072b2 d55e00 cc79a7",
    ),
    (
        "Set3",
        "8dd3c7 ffffb3 bebada fb8072 80b1d3 fdb462 b3de69 fccde5 d9d9d9 \
         bc80bd ccebc5 ffed6f",
    ),
];

/// Draws a square in each of these colours. Gives the colours on the page.
fn squares(colours: &str, dark: bool) -> Vec<[u8; 4]> {
    let page = draw(
        &format!(
            "#set page(width: auto, height: auto, margin: 0pt)
            #stack(dir: ltr, ..\"{colours}\".split().map(name =>
                square(size: 10pt, fill: rgb(name))))"
        ),
        dark,
    );
    // The middle of every square, in the fifth row of pixels.
    let row = pixels(&page).skip(5 * page.width as usize);
    row.take(page.width as usize).skip(5).step_by(10).collect()
}

/// Colours can also come from a package. So this is about every two colours, not
/// only about a colour and the page.
#[test]
fn r019_every_two_colours_keep_their_contrast() {
    for (set, colours) in COLOURS {
        let (light, dark) = (squares(colours, false), squares(colours, true));
        assert_eq!(light.len(), colours.split_whitespace().count());
        for i in 0..light.len() {
            for j in 0..i {
                let before = contrast(light[i], light[j]);
                let after = contrast(dark[i], dark[j]);
                // A colour on the screen has whole numbers from 0 to 255.
                assert!(
                    (after / before - 1.0).abs() < 0.015,
                    "{set}, {:?} and {:?}: {before:.2} became {after:.2}",
                    light[i],
                    light[j],
                );
            }
        }
    }
}

/// Two lines in a chart or two cells that differ may not become the same.
#[test]
fn r019_different_colours_stay_different() {
    let greys = "000000 111111 1a1a1a 222222 333333 00002a eeeeee fefefe ffffff";
    let mut dark = HashMap::new();
    for colours in COLOURS
        .map(|(_, colours)| colours)
        .into_iter()
        .chain([greys])
    {
        for (light, dark_one) in squares(colours, false)
            .into_iter()
            .zip(squares(colours, true))
        {
            let other = dark.insert(dark_one, light).unwrap_or(light);
            assert_eq!(light, other, "both became {dark_one:?}");
        }
    }
}

/// A white letter on a dark cell becomes a dark letter on a light cell.
#[test]
fn r019_a_cell_is_inverted_together_with_its_text_a4() {
    for (cell, text) in [
        ("rgb(\"#dde8ff\")", "black"),
        ("rgb(\"#fffd11a1\")", "black"), // The colour of `highlight`.
        ("rgb(\"#fffd11a1\")", "maroon"),
        ("rgb(\"#fffd11a1\")", "purple"),
        ("rgb(\"#c8f0c8\")", "black"),
        ("rgb(\"#dde8ff\")", "maroon"),
        ("yellow", "black"),
        ("navy", "white"),
        ("black", "white"),
    ] {
        let paper = format!(
            "#set page(margin: 0pt)
            #place(rect(width: 100%, height: 100%, fill: {cell}))
            {LARGE}#text({text})[I]"
        );
        let (_, dark) = contrasts(&paper);

        assert!(dark >= 4.5, "{text} on {cell}: {dark}");
    }
}

/// A half-transparent colour is mixed with the page. The result has to keep its
/// contrast, with the page and with the text on it.
#[test]
fn r019_text_on_a_half_transparent_cell_keeps_its_contrast_a4() {
    for (cell, transparent, text) in [
        ("navy", 40, "black"),
        ("black", 50, "black"),
        ("navy", 50, "navy"),
        ("black", 70, "maroon"),
        ("yellow", 30, "purple"),
        ("red", 80, "blue"),
    ] {
        let paper = format!(
            "#set page(margin: 0pt)
            #place(rect(width: 100%, height: 100%, fill: {cell}.transparentize({transparent}%)))
            {LARGE}#text({text})[I]"
        );
        let (light, dark) = contrasts(&paper);

        let change = (dark / light - 1.0).abs();
        assert!(change < 0.03, "{text} on {cell}: {light} became {dark}");
    }
}

/// The pixels of a photo that must not change: those that do not depend on the
/// page. These are the same on a white and on a black page.
fn photo_pixels(photo: &str) -> Vec<(usize, [u8; 4])> {
    let on = |page: &str| draw(&format!("#set page(fill: {page})\n{photo}"), false);
    let (white, black) = (on("white"), on("black"));
    let both = pixels(&white).zip(pixels(&black)).enumerate();
    both.filter(|(_, (white, black))| white == black)
        .map(|(place, (pixel, _))| (place, pixel))
        .collect()
}

fn assert_photo_is_unchanged(photo: &str) {
    let expected = photo_pixels(photo);
    assert!(expected.len() > 1000, "only {} pixels", expected.len());

    let dark: Vec<_> = pixels(&draw(photo, true)).collect();
    let changed = expected.iter().filter(|(i, pixel)| dark[*i] != *pixel);
    assert_eq!(changed.count(), 0, "changed pixels in {photo}");
}

#[test]
fn r021_a_photo_keeps_its_pixels() {
    for name in [
        "landscape.png",
        "photo.jpg",
        "landscape.gif",
        "landscape.webp",
    ] {
        assert_photo_is_unchanged(&format!("#image(\"{name}\", width: 170pt)"));
    }
}

#[test]
fn r021_a_rotated_photo_and_round_corners_keep_their_pixels_a7() {
    assert_photo_is_unchanged("#rotate(12deg, image(\"landscape.png\"))");
    assert_photo_is_unchanged("#box(clip: true, radius: 8pt, image(\"photo.jpg\"))");
}

/// Checks the dark page of the first text. It must be equal to the light page of
/// the second one, on a page that the user made black.
fn assert_looks_like(text: &str, expected: &str) {
    let size = "#set page(width: 300pt, height: 300pt, margin: 30pt";
    let dark = draw(&format!("{size})\n{text}"), true);
    let expected = draw(&format!("{size}, fill: black)\n{expected}"), false);

    let different = pixels(&dark).zip(pixels(&expected)).filter(|(a, b)| a != b);
    assert_eq!(different.count(), 0, "different pixels in {text}");
}

/// The lines and the text around the photo are black. On white, they stay readable.
#[test]
fn r021_a_drawing_with_a_photo_keeps_its_colours_on_white() {
    for name in ["poster.svg", "poster.pdf"] {
        for around in [
            "#box(PICTURE)",
            "#rotate(20deg, PICTURE)",
            "#scale(x: 250%, y: -300%, PICTURE)",
            "#box(clip: true, width: 80pt, height: 50pt, radius: 9pt, PICTURE)",
        ] {
            let picture = format!("image(\"{name}\", width: 200pt)");
            let on_white = format!("box(fill: white, {picture})");
            assert_looks_like(
                &around.replace("PICTURE", &picture),
                &around.replace("PICTURE", &on_white),
            );
        }
    }
}

/// Checks that this drawing has its own colours, on a white rectangle.
fn assert_is_on_white(drawing: &str) {
    let picture = format!("image({drawing}, width: 200pt)");
    assert_looks_like(
        &format!("#{picture}"),
        &format!("#box(fill: white, {picture})"),
    );
}

/// The same drawing, but its elements have another name, or it is compressed.
#[test]
fn r021_a_photo_is_found_in_every_kind_of_svg() {
    for name in ["poster-prefix.svg", "poster.svgz"] {
        assert_is_on_white(&format!("\"{name}\""));
    }
}

/// A PDF can have a small photo between its drawing instructions, instead of as an
/// object of its own.
#[test]
fn r021_a_photo_between_the_instructions_of_a_pdf_is_found() {
    assert_is_on_white("\"photo-inline.pdf\"");
}

/// A photo of one red pixel.
const DOT: &str = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR42mM4oaEBAALUARk7rVwIAAAAAElFTkSuQmCC";

/// These drawings have the word, but nobody sees a photo in them.
#[test]
fn r019_a_drawing_that_only_mentions_a_photo_is_inverted() {
    for mention in [
        "<!-- <image href='landscape.png'/> -->",
        "<text y='90'>&lt;image</text>",
        &format!("<defs><image id='a' width='9' height='9' href='{DOT}'/></defs>"),
    ] {
        let svg = format!(
            "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100'>\
            {mention}<rect x='10' y='20' width='80' height='20'/></svg>"
        );
        let image = format!("#image(bytes(\"{svg}\"), width: 300pt)");
        assert_every_pixel_keeps_its_contrast(&image, 0.05);
    }
}

/// Only a transparent background together with few colours makes a logo. The cut
/// out photos have many colours: in `cut-out.png`, the 8 most common ones fill 68%.
/// The screenshot has no transparent background.
#[test]
fn r021_a_cut_out_photo_and_a_screenshot_keep_their_colours() {
    for name in ["faded.png", "cut-out.png", "screenshot.png"] {
        let picture = format!("#rotate(9deg, image(\"{name}\", width: 200pt))");
        assert_looks_like(&picture, &picture);
    }
}

/// Only the middle of this picture is not transparent. Around it, the page must
/// shine through, so there it is darker than on the light page.
#[test]
fn r021_a_half_transparent_photo_lets_the_dark_page_through_a8() {
    let glass = "#set page(margin: 0pt)\n#image(\"faded.png\", width: 80pt)";
    let [light, dark] = [false, true].map(|dark| {
        let page = draw(glass, dark);
        move |x: usize, y: usize| pixels(&page).nth(y * page.width as usize + x).unwrap()
    });

    assert_eq!(light(40, 40), dark(40, 40), "the middle");
    assert_eq!(light(0, 0), [255; 4], "the corner");
    assert_eq!(dark(0, 0), PAGE, "the corner");
}

/// Typst gives no access to the inside of a pattern. An emoji also keeps its
/// colours, but not every computer has a font to test that with.
#[test]
fn r019_a_pattern_keeps_its_colours() {
    let pattern = "tiling(size: (9pt, 9pt), rect(width: 9pt, height: 9pt, fill: teal))";
    let pattern = format!("#rect(width: 90pt, height: 90pt, stroke: none, fill: {pattern})");
    assert_photo_is_unchanged(&pattern);
}

/// The document has the real colours, also for the PDF later.
#[test]
fn r020_the_light_page_is_the_same_after_a_dark_one() {
    let folder = concat!(env!("CARGO_MANIFEST_DIR"), "/../test_papers/dark");
    let paper = Paper::open(folder.into(), "main.typ".into()).unwrap();
    let pages = paper.compile(paper.text()).pages.len();
    let all = |dark| {
        let draw = |page| paper.draw(page, 1.0, dark).unwrap().unwrap();
        (0..pages as u32).map(draw).collect::<Vec<_>>()
    };

    let before = all(false);
    let dark = all(true);
    let after = all(false);

    assert!(before == after, "a light page has changed");
    let changed = before
        .iter()
        .zip(&dark)
        .filter(|(light, dark)| light != dark);
    assert_eq!(changed.count(), pages, "every page can be dark");
}
