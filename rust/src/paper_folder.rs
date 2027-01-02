use std::ffi::OsString;
use std::path::{self, Component, Path, PathBuf};
use std::{fs, io};

use typst::diag::{FileError, FileResult};
use typst::foundations::Bytes;
use typst::syntax::VirtualPath;

use crate::api::{Problem, ProblemKind};

/// Typst puts this in its own message. `Problem` recognises it there.
pub const LINK_TO_OUTSIDE: &str = "it is a link to a place outside the paper's folder";

/// More links than this in one path are a circle. Linux has the same maximum.
const MAX_LINKS: u32 = 40;

/// The number of the system for the error "too many links".
const TOO_MANY_LINKS: i32 = if cfg!(windows) {
    1921
} else if cfg!(target_os = "macos") {
    62
} else {
    40
};

/// Reads files for a paper, but only files that are really in its folder.
///
/// Two gaps are known and accepted:
/// - A hard link is a second name for the same file, not a link, so it cannot
///   be recognised.
/// - Another program can swap a file between the check and the reading.
pub struct PaperFolder {
    /// The folder as the user opened it, as an absolute path.
    opened: PathBuf,
    /// Where that folder really is, without links in its path.
    real: PathBuf,
    /// The same place, as the target of a link names it.
    real_in_links: PathBuf,
}

impl PaperFolder {
    /// Gives a message for the user if this is not a folder.
    pub fn open(folder: PathBuf) -> Result<Self, Problem> {
        let problem = |kind| Problem::new(kind, vec![folder.display().to_string()]);
        let real = fs::canonicalize(&folder).map_err(|_| problem(ProblemKind::NoFolder))?;
        if !real.is_dir() {
            return Err(problem(ProblemKind::NotAFolder));
        }
        // With the relative name `.`, every relative link would seem to start
        // with this folder.
        let opened = path::absolute(&folder).map_err(|error| error.to_string())?;
        let real_in_links = name_in_links(&real);
        Ok(Self {
            opened,
            real,
            real_in_links,
        })
    }

    /// Reads one file. `path` starts at the folder of the paper.
    pub fn read(&self, path: &VirtualPath) -> FileResult<Bytes> {
        // `realize` refuses names with a special meaning on Windows, such as
        // `C:` and `NUL`. `?` returns that error, like a rethrown exception.
        let shown = path.realize(&self.opened)?;
        let place = self.find(Path::new(path.get_without_slash()), &shown)?;
        let error = |error| FileError::from_io(error, &shown);
        // This looks at the place itself, also if it is a link after all.
        let kind = fs::symlink_metadata(&place).map_err(error)?;
        if kind.is_dir() {
            return Err(FileError::IsDirectory);
        }
        // Reading something else, such as a named pipe, can wait forever.
        if !kind.is_file() {
            return Err(FileError::AccessDenied);
        }
        fs::read(place).map(Bytes::new).map_err(error)
    }

    /// Walks to a file piece by piece, and looks where a link points before
    /// going there. Following a link can already contact a server, so checking
    /// afterwards is too late. `shown` is the path for in a message.
    fn find(&self, path: &Path, shown: &Path) -> FileResult<PathBuf> {
        let error = |error| FileError::from_io(error, shown);
        // `place` never contains a link and never leaves the folder.
        let mut place = self.real.clone();
        // The pieces that are still to walk. The next one is at the end.
        let mut todo = pieces(path)?;
        let mut links = 0;
        while let Some(piece) = todo.pop() {
            if piece == ".." {
                if place == self.real {
                    return Err(outside());
                }
                place.pop();
                continue;
            }
            place.push(piece);
            // An error never means "not a link": macOS follows a link without
            // permissions, but `read_link` fails. Windows has such links too.
            if fs::symlink_metadata(&place).map_err(error)?.is_symlink() {
                links += 1;
                if links > MAX_LINKS {
                    return Err(error(io::Error::from_raw_os_error(TOO_MANY_LINKS)));
                }
                let target = fs::read_link(&place).map_err(error)?;
                place.pop();
                // An absolute link starts again at the folder of the paper.
                let names = [&self.opened, &self.real, &self.real_in_links];
                let inside = names.iter().find_map(|name| target.strip_prefix(name).ok());
                if inside.is_some() {
                    place = self.real.clone();
                }
                todo.extend(pieces(inside.unwrap_or(&target))?);
            }
        }
        Ok(place)
    }
}

/// Windows gives a real place as `\\?\D:\x` or `\\?\UNC\server\x`, and the target
/// of a link as `D:\x` or `\\server\x`.
fn name_in_links(real: &Path) -> PathBuf {
    let text = real.to_string_lossy();
    let name = if let Some(rest) = text.strip_prefix(r"\\?\UNC\") {
        PathBuf::from(format!(r"\\{rest}"))
    } else {
        PathBuf::from(text.strip_prefix(r"\\?\").unwrap_or(&text))
    };
    // A drive without a letter has no shorter name.
    if name.is_absolute() {
        name
    } else {
        real.into()
    }
}

/// Splits a relative path into names and `..`, in reverse order.
fn pieces(path: &Path) -> FileResult<Vec<OsString>> {
    let mut pieces = Vec::new();
    for component in path.components().rev() {
        match component {
            // On Windows, adding a name such as `D:x` to a path replaces the
            // whole path. On its own it is not a name, but starts with a drive.
            Component::Normal(name) if Path::new(name).components().next() != Some(component) => {
                return Err(outside());
            }
            Component::Normal(_) | Component::ParentDir => {
                pieces.push(component.as_os_str().into())
            }
            Component::CurDir => {}
            Component::RootDir | Component::Prefix(_) => return Err(outside()),
        }
    }
    Ok(pieces)
}

fn outside() -> FileError {
    FileError::Other(Some(LINK_TO_OUTSIDE.into()))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A5: only the start of the name differs, and only where Windows has a
    /// shorter name. A drive without a letter has none.
    #[test]
    fn a_link_names_the_folder_without_the_start_of_windows() {
        let names = if cfg!(windows) {
            vec![
                (r"\\?\C:\x\paper", r"C:\x\paper"),
                (r"\\?\UNC\server\x\paper", r"\\server\x\paper"),
                (r"\\?\Volume{1-2}\paper", r"\\?\Volume{1-2}\paper"),
            ]
        } else {
            vec![(r"/x/\\?\paper", r"/x/\\?\paper")]
        };
        for (real, in_links) in names {
            assert_eq!(name_in_links(Path::new(real)), Path::new(in_links));
        }
    }
}
