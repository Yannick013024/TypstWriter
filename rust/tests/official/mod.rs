//! Compares pages with those of the official Typst program.

use std::fs;
use std::process::Command;

use rust_lib_typst_writer::api::PageImage;
use typst::foundations::Bytes;
use typst::visualize::{ExchangeFormat, RasterImage};

use crate::common::TestFolder;

/// Pixels per inch: an ordinary screen and a sharp one.
const RESOLUTIONS: [f64; 2] = [96.0, 220.0];

/// Compiles this text as the main file of the folder `paper`, in the app and
/// with the official program, and compares every pixel of every page.
pub fn assert_same_as_official(folder: &TestFolder, text: &str) {
    let paper = folder.open_paper();
    let result = paper.compile(text.into());
    assert_eq!(result.problems, []);
    folder.write("paper/main.typ", text);

    for resolution in RESOLUTIONS {
        let official = official_pages(folder, resolution);
        assert_eq!(result.pages.len(), official.len(), "number of pages");
        for (number, official) in official.iter().enumerate() {
            let place = format!("page {} at {resolution} pixels per inch", number + 1);
            let page = paper
                .draw(number as u32, resolution / 72.0)
                .unwrap()
                .unwrap();
            assert_same_pixels(&page, official, &place);
        }
    }
}

/// The pages that the official program makes, as images from its PNG files.
pub fn official_pages(folder: &TestFolder, resolution: f64) -> Vec<RasterImage> {
    let output = folder.path(&format!("official-{resolution}"));
    fs::create_dir_all(&output).unwrap();
    check_version();
    let result = official_program()
        .arg("compile")
        .arg(folder.path("paper/main.typ"))
        .arg(output.join("{p}.png"))
        .args(["--ppi", &resolution.to_string()])
        .output()
        .unwrap();
    assert!(
        result.status.success(),
        "{}",
        String::from_utf8_lossy(&result.stderr)
    );

    let count = fs::read_dir(&output).unwrap().count();
    // Typst writes 01.png if there are more than 9 pages.
    let digits = count.to_string().len();
    (1..=count)
        .map(|page| {
            let png = fs::read(output.join(format!("{page:0digits$}.png"))).unwrap();
            RasterImage::plain(Bytes::new(png), ExchangeFormat::Png).unwrap()
        })
        .collect()
}

fn check_version() {
    let result = official_program().arg("--version").output();
    let version = result.map(|output| String::from_utf8_lossy(&output.stdout).into_owned());
    assert!(
        version
            .as_ref()
            .is_ok_and(|version| version.starts_with("typst 0.15.1")),
        "This test needs the official Typst program 0.15.1, but found: {version:?}"
    );
}

/// The program without settings from the computer that change its output.
fn official_program() -> Command {
    let mut command = Command::new("typst");
    for setting in [
        "TYPST_ROOT",
        "TYPST_FONT_PATHS",
        "TYPST_IGNORE_SYSTEM_FONTS",
        "TYPST_IGNORE_EMBEDDED_FONTS",
        "TYPST_FEATURES",
        "SOURCE_DATE_EPOCH",
    ] {
        command.env_remove(setting);
    }
    command
}

fn assert_same_pixels(page: &PageImage, official: &RasterImage, place: &str) {
    let size = (page.width, page.height);
    assert_eq!(
        size,
        (official.width(), official.height()),
        "size of {place}"
    );

    let official = official.dynamic().to_rgba8().into_raw();
    // `chunks` cuts the list into pieces of one pixel.
    let pairs = page.rgba.chunks(4).zip(official.chunks(4));
    let different = pairs
        .filter(|(ours, official)| as_in_png(ours) != **official)
        .count();
    assert_eq!(different, 0, "different pixels on {place}");
}

/// The app gets colours that are already multiplied by their transparency,
/// because Flutter wants them like that. A PNG has the original colours. This
/// is the calculation with which Typst makes its PNG.
pub fn as_in_png(pixel: &[u8]) -> [u8; 4] {
    let alpha = f64::from(pixel[3]) / 255.0;
    let original = |colour: u8| (f64::from(colour) / alpha + 0.5) as u8;
    [
        original(pixel[0]),
        original(pixel[1]),
        original(pixel[2]),
        pixel[3],
    ]
}
