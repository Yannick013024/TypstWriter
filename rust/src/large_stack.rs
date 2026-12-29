//! Decides on which thread work runs that can be deeply nested.
//!
//! Typst calls itself for every level of nesting in the text. A thread has 2 MB
//! for its calls (the stack), which 200 nested fractions fill. That would end
//! the whole app, and cannot be caught.

use std::ops::{Deref, DerefMut};
use std::thread;

/// Memory for the stack that is not used costs nothing.
const STACK_SIZE: usize = 256 * 1024 * 1024;

/// Does this work on a thread with a large stack, and waits for the result.
pub fn with_large_stack<T: Send>(work: impl FnOnce() -> T + Send) -> T {
    // A `scope` waits for its threads, so they can use variables from here.
    thread::scope(|scope| {
        let thread = thread::Builder::new().stack_size(STACK_SIZE);
        thread.spawn_scoped(scope, work).unwrap().join().unwrap()
    })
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
