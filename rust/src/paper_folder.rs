use std::fs;
use std::path::PathBuf;

use typst::diag::{FileError, FileResult};
use typst::foundations::Bytes;
use typst::syntax::VirtualPath;

/// Reads files for a paper, but only files that are really in its folder.
pub struct PaperFolder {
    /// The folder as the user opened it.
    opened: PathBuf,
    /// Where that folder really is, without links in its path.
    real: PathBuf,
}

impl PaperFolder {
    pub fn open(folder: PathBuf) -> Self {
        let real = fs::canonicalize(&folder).expect("an existing folder");
        Self {
            opened: folder,
            real,
        }
    }

    /// Reads one file. `path` starts at the folder of the paper.
    pub fn read(&self, path: &VirtualPath) -> FileResult<Bytes> {
        let shown = path.realize(&self.opened)?;
        let error = |error| FileError::from_io(error, &shown);
        let real = fs::canonicalize(&shown).map_err(error)?;
        if !real.starts_with(&self.real) {
            return Err(FileError::Other(Some(
                "it is a link to a place outside the paper's folder".into(),
            )));
        }
        fs::read(&real).map(Bytes::new).map_err(error)
    }
}
