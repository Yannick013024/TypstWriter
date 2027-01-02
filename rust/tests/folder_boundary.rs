//! R-013: a paper cannot read files outside its own folder.

mod common;

use std::fs;
#[cfg(unix)]
use std::process::Command;
use std::sync::mpsc;
use std::thread;
use std::time::Duration;

use common::{LINK_REFUSED, RED_PNG, TestFolder, link_dir, link_file};
#[cfg(target_os = "macos")]
use rust_lib_typst_writer::api::Paper;
use rust_lib_typst_writer::api::{Compiled, ProblemKind};

/// A4: the paper's own files stay readable.
#[test]
fn a_paper_reads_a_file_in_its_own_folder() {
    let folder = TestFolder::new();
    folder.write("paper/ok.txt", "fine");

    let result = folder.compile(r#"#assert.eq(read("ok.txt"), "fine")"#);

    assert_eq!(result.problems, []);
    assert_eq!(result.pages.len(), 1);
}

/// A1: the official program does follow such a link.
#[test]
fn a_link_to_a_file_outside_the_folder_is_refused() {
    let folder = TestFolder::new();
    folder.write("secret.txt", "SECRET");
    folder.write("paper/main.typ", "");
    link_file("../secret.txt", folder.path("paper/link.txt"));

    let result = folder.compile(r#"#read("link.txt")"#);

    assert_eq!(messages(&result), [LINK_REFUSED]);
}

/// Following a link can already contact a server, such as a Windows network
/// folder. So the answer must not depend on what is at the other end.
#[test]
fn a_link_to_outside_is_refused_without_following_it() {
    let folder = TestFolder::new();
    folder.write("paper/main.typ", "");
    link_file("../does-not-exist.txt", folder.path("paper/link.txt"));

    let result = folder.compile(r#"#read("link.txt")"#);

    assert_eq!(messages(&result), [LINK_REFUSED]);
}

/// A1: macOS follows a link without permissions, but does not tell where it
/// points. An archive can contain such a link. Other systems do not have it.
#[cfg(target_os = "macos")]
#[test]
fn a_link_that_does_not_tell_where_it_points_is_refused() {
    let folder = folder_with_secret();
    link_file("../secret.x", folder.path("paper/link.txt"));
    link_dir("..", folder.path("paper/linkdir"));
    fs::create_dir(folder.path("other")).unwrap();
    link_file("../secret.x", folder.path("other/main.typ"));
    for link in ["paper/link.txt", "paper/linkdir", "other/main.typ"] {
        let mut chmod = Command::new("chmod");
        chmod.args(["-h", "000"]).arg(folder.path(link));
        assert!(chmod.status().unwrap().success());
    }

    for name in ["link.txt", "linkdir/secret.x"] {
        let result = folder.compile(&format!("#panic(read(\"{name}\"))"));
        assert_eq!(
            messages(&result),
            ["failed to load file (access denied)"],
            "{name}"
        );
    }
    let other = folder.path("other").display().to_string();
    let problem = Paper::open(other, "main.typ".into()).err().unwrap();
    assert_eq!(problem.message, "failed to load file (access denied)");
}

/// A chain of links that does end. macOS follows at most 32 links.
#[test]
fn a_link_to_a_link_to_a_link_works() {
    let folder = TestFolder::new();
    folder.write("paper/0", "fine");
    for number in 1..=30 {
        let before = (number - 1).to_string();
        link_file(before, folder.path(&format!("paper/{number}")));
    }

    let result = folder.compile(r#"#assert.eq(read("30"), "fine")"#);

    assert_eq!(messages(&result), [] as [&str; 0]);
}

/// Links that never end. The official program gives the same message, which
/// comes from the system.
#[test]
fn links_in_a_circle_give_a_message() {
    for (name, links) in [
        ("grows", vec![("grows", "grows/grows")]),
        ("same", vec![("same", "same")]),
        ("one", vec![("one", "two"), ("two", "one")]),
    ] {
        let folder = TestFolder::new();
        folder.write("paper/main.typ", "");
        for (link, target) in links {
            link_file(target, folder.path(&format!("paper/{link}")));
        }
        let system = fs::read(folder.path(&format!("paper/{name}"))).unwrap_err();

        let result = compile_in_time(folder, &format!("#read(\"{name}\")"));

        assert_eq!(
            messages(&result),
            [format!("failed to load file ({system})")],
            "{name}"
        );
    }
}

/// A4: an absolute link works when it starts with the folder of the paper.
#[test]
fn an_absolute_link_into_the_own_folder_works() {
    let folder = TestFolder::new();
    folder.write("paper/ok.txt", "fine");
    link_file(folder.path("paper/ok.txt"), folder.path("paper/link.txt"));

    let result = folder.compile(r#"#assert.eq(read("link.txt"), "fine")"#);

    assert_eq!(messages(&result), [] as [&str; 0]);
}

/// A4: such a link starts at the folder of the paper, not at its own folder.
#[test]
fn an_absolute_link_in_a_subfolder_works() {
    let folder = TestFolder::new();
    folder.write("paper/ok.txt", "right");
    folder.write("paper/sub/ok.txt", "wrong");
    link_file(
        folder.path("paper/ok.txt"),
        folder.path("paper/sub/link.txt"),
    );

    let result = folder.compile(r#"#assert.eq(read("sub/link.txt"), "right")"#);

    assert_eq!(messages(&result), [] as [&str; 0]);
}

/// A5: the folder itself may be opened through a link, and an absolute link in
/// the paper may use that same name.
#[test]
fn a_paper_opened_through_a_link_reads_its_own_files() {
    let folder = TestFolder::new();
    folder.write("real/main.typ", "");
    folder.write("real/ok.txt", "fine");
    link_dir("real", folder.path("paper"));
    link_file(folder.path("paper/ok.txt"), folder.path("real/link.txt"));

    let result = folder.compile(
        r#"#assert.eq(read("ok.txt"), "fine")
           #assert.eq(read("link.txt"), "fine")"#,
    );

    assert_eq!(messages(&result), [] as [&str; 0]);
}

/// A5: an absolute link may also use the real name of the folder.
#[test]
fn an_absolute_link_with_the_real_name_of_the_folder_works() {
    let folder = TestFolder::new();
    folder.write("real/main.typ", "");
    folder.write("real/ok.txt", "fine");
    link_dir("real", folder.path("paper"));
    let real = fs::canonicalize(folder.path("real/ok.txt")).unwrap();
    link_file(real, folder.path("real/link.txt"));

    let result = folder.compile(r#"#assert.eq(read("link.txt"), "fine")"#);

    assert_eq!(messages(&result), [] as [&str; 0]);
}

/// The official program gives the same message.
#[test]
fn a_folder_in_the_place_of_a_file_gives_a_message() {
    let folder = TestFolder::new();
    folder.write("paper/sub/ok.txt", "fine");

    let result = folder.compile(r#"#read("sub")"#);

    assert_eq!(messages(&result), ["failed to load file (is a directory)"]);
}

/// A named pipe is a file that waits until another program writes to it. It does
/// not exist in a Windows folder.
#[cfg(unix)]
#[test]
fn a_named_pipe_is_refused_instead_of_waiting_forever() {
    let folder = TestFolder::new();
    folder.write("paper/main.typ", "");
    let pipe = folder.path("paper/pipe.txt");
    assert!(Command::new("mkfifo").arg(pipe).status().unwrap().success());

    let result = compile_in_time(folder, r#"#read("pipe.txt")"#);

    assert_eq!(messages(&result), ["failed to load file (access denied)"]);
}

/// A7: packages come in a later phase, after the user agrees to a download.
#[test]
fn a_package_gives_a_message_without_a_download() {
    let folder = TestFolder::new();

    let result = folder.compile(r#"#import "@preview/bestaat-niet:9.9.9": x"#);

    assert_eq!(
        messages(&result),
        ["failed to load package (TypstWriter does not support packages yet)"]
    );
}

/// R-015: Typst puts these two texts of the app in a sentence of its own. The
/// window needs to know which ones they are, to show them in Dutch or English.
#[test]
fn r015_a_text_of_the_app_in_a_sentence_of_typst_is_recognised() {
    let folder = folder_with_secret();
    link_file("../secret.txt", folder.path("paper/link.txt"));

    for (text, kind) in [
        (r#"#read("link.txt")"#, ProblemKind::LinkToOutside),
        (r#"#import "@preview/x:1.0.0": x"#, ProblemKind::NoPackages),
        (r#"#read("missing.txt")"#, ProblemKind::Other),
        ("#(", ProblemKind::Other),
    ] {
        assert_eq!(folder.compile(text).problems[0].kind, kind, "{text}");
    }
}

/// Typst also gives a hint about its argument `--root`. The app has no such
/// argument, so that hint is left out.
#[test]
fn the_hint_for_a_path_to_outside_fits_the_app() {
    let folder = TestFolder::new();

    let result = folder.compile(r#"#read("../secret.x")"#);

    assert_eq!(
        result.problems[0].hints,
        ["cannot access files outside of the project sandbox"]
    );
}

/// Compiles in its own thread, so that waiting forever fails after 10 seconds.
fn compile_in_time(folder: TestFolder, text: &str) -> Compiled {
    let (sender, receiver) = mpsc::channel();
    let text = text.to_owned();
    thread::spawn(move || sender.send(folder.compile(&text)));
    let result = receiver.recv_timeout(Duration::from_secs(10));
    result.expect("the compiler is still busy")
}

/// Every way to name a file in Typst. `FILE` stands for the path.
const WAYS_TO_READ: [&str; 18] = [
    r#"#read("FILE")"#,
    r#"#read(path("FILE"))"#,
    r#"#csv("FILE")"#,
    r#"#json("FILE")"#,
    r#"#yaml("FILE")"#,
    r#"#toml("FILE")"#,
    r#"#xml("FILE")"#,
    r#"#cbor("FILE")"#,
    r#"#image("FILE")"#,
    r#"#image("red.png", icc: "FILE")"#,
    r#"#include "FILE""#,
    r#"#import "FILE": x"#,
    r#"#bibliography("FILE")"#,
    r#"#bibliography("ok.bib", style: "FILE")"#,
    r#"#raw("x", theme: "FILE")"#,
    r#"#raw("x", syntaxes: "FILE")"#,
    r#"#pdf.attach("FILE")"#,
    r#"#plugin("FILE")"#,
];

/// A3: Typst itself refuses `..` that leaves the folder.
#[test]
fn no_function_reads_a_path_to_outside() {
    let folder = folder_with_secret();
    for way in WAYS_TO_READ {
        let result = folder.compile(&way.replace("FILE", "../secret.x"));

        let messages = messages(&result);
        assert_eq!(
            messages,
            ["path `\"../secret.x\"` would escape the project root"],
            "{way}"
        );
        assert_eq!(result.pages, [], "{way}");
    }
}

/// A1: a link to a folder, in the middle of the path.
#[test]
fn no_function_follows_a_link_to_a_folder_outside() {
    let folder = folder_with_secret();
    link_dir("..", folder.path("paper/linkdir"));
    for way in WAYS_TO_READ {
        let result = folder.compile(&way.replace("FILE", "linkdir/secret.x"));

        assert_eq!(messages(&result), [LINK_REFUSED], "{way}");
        assert_eq!(result.pages, [], "{way}");
    }
}

/// A1: other ways to write a link that ends outside the folder.
#[test]
fn a_link_that_leaves_the_folder_in_another_way_is_refused() {
    let folder = folder_with_secret();
    folder.write("paper-2/secret.x", "SECRET");
    folder.write("paper/sub/ok.txt", "");
    link_file("sub/../../secret.x", folder.path("paper/up.txt"));
    link_file(folder.path("secret.x"), folder.path("paper/absolute.txt"));
    link_file(
        folder.path("paper/../secret.x"),
        folder.path("paper/mixed.txt"),
    );
    link_file("../paper-2/secret.x", folder.path("paper/same-start.txt"));
    link_file("up.txt", folder.path("paper/link-to-link.txt"));
    link_dir("../..", folder.path("paper/sub/top"));

    for name in [
        "up.txt",
        "absolute.txt",
        "mixed.txt",
        "same-start.txt",
        "link-to-link.txt",
        "sub/top/secret.x",
    ] {
        let result = folder.compile(&format!("#read(\"{name}\")"));
        assert_eq!(messages(&result), [LINK_REFUSED], "{name}");
    }
}

/// A2: an image that loads another file.
#[test]
fn an_svg_cannot_load_an_image_from_outside() {
    let folder = folder_with_secret();
    folder.write("secret.png", RED_PNG);
    link_dir("..", folder.path("paper/linkdir"));
    for (href, reason) in [
        (
            "linkdir/secret.png",
            "it is a link to a place outside the paper's folder",
        ),
        ("../secret.png", "would escape the project root"),
        ("file:///etc/passwd", "absolute paths are not allowed"),
        ("file://../secret.png", "would escape the project root"),
        ("http://localhost/secret.png", "URLs are not allowed"),
    ] {
        folder.write("paper/drawing.svg", svg_with_image(href));

        let result = folder.compile(r#"#image("drawing.svg")"#);

        let message = messages(&result).concat();
        assert!(message.contains(reason), "{href}: {message}");
        assert_eq!(result.pages, [], "{href}");
    }
}

/// A2: less direct ways for an SVG to load a file. An SVG may ignore them
/// without a message, so this looks for the red of the secret in the page.
#[test]
fn an_svg_does_not_show_a_file_from_outside() {
    let folder = folder_with_secret();
    folder.write("secret.png", RED_PNG);
    folder.write(
        "secret.svg",
        r#"<svg xmlns="http://www.w3.org/2000/svg"
        width="8" height="8"><rect id="red" width="8" height="8" fill="red"/></svg>"#,
    );
    link_dir("..", folder.path("paper/linkdir"));
    // Pictures that are allowed, to prove that this test sees red.
    for inside in [
        r#"<image href="red.png" width="8" height="8"/>"#.into(),
        svg_in_svg(r#"<rect width="8" height="8" fill="red"/>"#),
    ] {
        folder.write("paper/red.svg", svg(&inside));
        assert!(shows_red(&folder, "red.svg"), "{inside}");
    }

    for file in ["linkdir/secret", "../secret"] {
        for inside in [
            svg_in_svg(&format!(
                r#"<image href="{file}.png" width="8" height="8"/>"#
            )),
            format!(r##"<image href="{file}.svg#red" width="8" height="8"/>"##),
            format!(r##"<use href="{file}.svg#red"/>"##),
            format!(
                r#"<filter id="f"><feImage href="{file}.png"/></filter>
                <rect width="8" height="8" filter="url(#f)"/>"#
            ),
            format!(r##"<rect width="8" height="8" fill="url({file}.svg#red)"/>"##),
            format!(r#"<style>@import url("{file}.x");</style><rect width="1" height="1"/>"#),
        ] {
            folder.write("paper/drawing.svg", svg(&inside));
            assert!(!shows_red(&folder, "drawing.svg"), "{inside}");
        }
        let entity = format!(r#"<!DOCTYPE svg [<!ENTITY secret SYSTEM "{file}.x">]>"#);
        let text = r#"<text y="8" font-size="8" fill="red">&secret;</text>"#;
        folder.write("paper/drawing.svg", entity + &svg(text));
        assert!(!shows_red(&folder, "drawing.svg"), "entity");
    }
}

/// XML can name another file as the content of an entity.
#[test]
fn an_xml_entity_does_not_read_a_file() {
    let folder = folder_with_secret();
    let xml = r#"<!DOCTYPE a [<!ENTITY secret SYSTEM "../secret.x">]><a>&secret;</a>"#;
    folder.write("paper/data.xml", xml);

    let result = folder.compile(r#"#panic(repr(xml("data.xml")))"#);

    assert_eq!(result.pages, []);
    assert!(!messages(&result).concat().contains("SECRET"));
}

/// An SVG as the image of another SVG, written inside it.
fn svg_in_svg(inside: &str) -> String {
    let inner = svg(inside)
        .replace('<', "%3C")
        .replace('"', "'")
        .replace('#', "%23");
    format!(r#"<image href="data:image/svg+xml;utf8,{inner}" width="8" height="8"/>"#)
}

/// Whether a page with this image has a clearly red pixel.
fn shows_red(folder: &TestFolder, image: &str) -> bool {
    let paper = folder.open_paper();
    let result = paper.compile(format!("#image(\"{image}\")"));
    let page = paper.draw(0, 1.0, false).unwrap();
    assert_eq!(result.problems.is_empty(), page.is_some());
    page.is_some_and(|page| {
        let red = |pixel: &[u8]| pixel[0] > 200 && pixel[1] < 100 && pixel[2] < 100;
        page.rgba.chunks(4).any(red)
    })
}

/// A4: these look dangerous, but stay in the folder.
#[test]
fn unusual_names_and_links_in_the_own_folder_work() {
    let folder = TestFolder::new();
    for name in [
        "ok.png",
        "foto..1.png",
        "foto één (1) #2.png",
        "sub/deep/ok.png",
    ] {
        folder.write(&format!("paper/{name}"), RED_PNG);
    }
    folder.write("paper/kap/een.typ", r#"#image("../ok.png")"#);
    folder.write("paper/drawing.svg", svg_with_image("sub/deep/ok.png"));
    link_file("ok.png", folder.path("paper/link.png"));
    link_dir("sub/deep", folder.path("paper/linkdir"));
    link_file("../linkdir/../../ok.png", folder.path("paper/kap/link.png"));

    let result = folder.compile(
        r#"
        #include "kap/een.typ"
        #image("sub/../ok.png")
        #image("/ok.png")
        #image("foto..1.png")
        #image("foto één (1) #2.png")
        #image("drawing.svg")
        #image("link.png")
        #image("linkdir/ok.png")
        #image("kap/link.png")
        "#,
    );

    assert_eq!(result.problems, []);
    assert_eq!(result.pages.len(), 1);
}

/// A6: on Windows these are drives, servers and devices. On other systems they
/// are ordinary names of files that do not exist.
#[test]
fn windows_paths_are_refused() {
    let folder = folder_with_secret();
    let special = if cfg!(windows) {
        "failed to load file (path contains invalid component"
    } else {
        "file not found"
    };
    for (path, reason) in [
        ("C:/Windows/win.ini", special),
        ("C:secret.x", special),
        ("NUL", special),
        ("sub/nul.txt", special),
        ("//server/share/x.txt", "file not found"),
        (
            r"sub\\..\\..\\secret.x",
            "path must not contain a backslash",
        ),
    ] {
        let result = folder.compile(&format!("#read(\"{path}\")"));

        let message = messages(&result).concat();
        assert!(message.starts_with(reason), "{path}: {message}");
    }
}

/// A6: opening such a link would contact the server.
#[cfg(windows)]
#[test]
fn a_link_to_a_server_is_refused() {
    let folder = folder_with_secret();
    for (name, target) in [
        ("server.txt", r"\\server.invalid\share\x.txt"),
        ("long.txt", r"\\?\UNC\server.invalid\share\x.txt"),
        ("drive.txt", r"C:\Windows\win.ini"),
        ("root.txt", r"\Windows\win.ini"),
    ] {
        link_file(target, folder.path(&format!("paper/{name}")));
        let result = folder.compile(&format!("#read(\"{name}\")"));
        assert_eq!(messages(&result), [LINK_REFUSED], "{name}");
    }
}

/// Windows cannot follow a link with `/`, but the guard of the app can. So it
/// must also see that such a link leaves the folder. `link_file` would replace
/// the `/`.
#[cfg(windows)]
#[test]
fn a_link_with_slashes_to_outside_is_refused_on_windows() {
    let folder = folder_with_secret();
    folder.write("paper/sub/ok.txt", ""); // So that `sub` exists.
    for (name, target) in [("up.txt", "../secret.x"), ("sub.txt", "sub/../../secret.x")] {
        let link = folder.path(&format!("paper/{name}"));
        std::os::windows::fs::symlink_file(target, link).unwrap();
        let result = folder.compile(&format!("#read(\"{name}\")"));
        assert_eq!(messages(&result), [LINK_REFUSED], "{name}");
    }
}

/// A6: `D:x` in Windows means x in the current folder of drive D, also after
/// another piece of a path. Here that is the folder `rust`.
#[cfg(windows)]
#[test]
fn a_link_with_a_drive_after_a_folder_is_refused() {
    let folder = folder_with_secret();
    folder.write("paper/sub/ok.txt", ""); // So that `sub` exists.
    let drive = &env!("CARGO_MANIFEST_DIR")[..2];
    for (name, before) in [("dot.txt", "."), ("sub.txt", "sub")] {
        let target = format!(r"{before}\{drive}Cargo.toml");
        link_file(target, folder.path(&format!("paper/{name}")));
        let result = folder.compile(&format!("#read(\"{name}\")"));
        assert_eq!(messages(&result), [LINK_REFUSED], "{name}");
    }
}

/// `secret.x` lies next to the folder `paper`, which has valid files for the
/// functions that need two.
fn folder_with_secret() -> TestFolder {
    let folder = TestFolder::new();
    folder.write("secret.x", "SECRET");
    folder.write("paper/red.png", RED_PNG);
    folder.write("paper/ok.bib", "@book{a, title={A}}");
    folder
}

fn svg_with_image(href: &str) -> String {
    svg(&format!(r#"<image href="{href}" width="8" height="8"/>"#))
}

fn svg(inside: &str) -> String {
    format!(r#"<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8">{inside}</svg>"#)
}

fn messages(result: &Compiled) -> Vec<&str> {
    result
        .problems
        .iter()
        .map(|problem| problem.message.as_str())
        .collect()
}
