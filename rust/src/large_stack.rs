//! Decides on which thread work runs that can be deeply nested.
//!
//! Typst calls itself for every level of nesting in the text. A thread has 2 MB
//! for its calls (the stack), which 200 nested fractions fill. That would end
//! the whole app, and cannot be caught.

use std::ops::{Deref, DerefMut};

use rayon::ThreadPoolBuilder;

/// Memory for the stack that is not used costs nothing.
const STACK_SIZE: usize = 256 * 1024 * 1024;

/// Does this work in a new pool of threads with a large stack, and waits for the
/// result. Typst does its parallel work in the same pool.
///
/// Not one pool for everything: a thread that waits there takes other work in
/// the meantime. That could be another paper that never finishes, or the same
/// paper again, which then waits for itself.
pub fn with_large_stack<T: Send>(work: impl FnOnce() -> T + Send) -> T {
    let pool = ThreadPoolBuilder::new().stack_size(STACK_SIZE).build();
    pool.unwrap().install(work)
}

/// Holds something that can be deeply nested. Rust clears a value when its last
/// owner is gone, level by level, so that needs a large stack too.
pub struct Deep<T: Send>(Option<T>);

impl<T: Send> Deep<T> {
    pub fn new(value: T) -> Self {
        Self(Some(value))
    }
}

/// Rust calls this when the last owner is gone.
impl<T: Send> Drop for Deep<T> {
    fn drop(&mut self) {
        let value = self.0.take();
        with_large_stack(|| drop(value));
    }
}

/// Lets others use a `Deep<T>` as if it is the `T` in it. It is only empty while
/// it is cleared.
impl<T: Send> Deref for Deep<T> {
    type Target = T;

    fn deref(&self) -> &T {
        self.0.as_ref().unwrap()
    }
}

impl<T: Send> DerefMut for Deep<T> {
    fn deref_mut(&mut self) -> &mut T {
        self.0.as_mut().unwrap()
    }
}
