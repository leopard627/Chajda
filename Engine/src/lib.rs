//! The Swift owner outlives all jobs. Calls share the index via a read/write lock.
mod fold;
mod hangul;
mod index;
mod search;
pub use index::{Engine, Options};
pub use search::Query;
use std::{
    ffi::{c_char, CStr, CString},
    panic::{catch_unwind, AssertUnwindSafe},
    sync::atomic::Ordering,
};
fn guarded<T: Default>(f: impl FnOnce() -> Option<T>) -> T {
    catch_unwind(AssertUnwindSafe(f))
        .ok()
        .flatten()
        .unwrap_or_default()
}
unsafe fn decode<T: serde::de::DeserializeOwned>(s: *const c_char) -> Option<T> {
    if s.is_null() {
        return None;
    }
    serde_json::from_slice(CStr::from_ptr(s).to_bytes()).ok()
}
fn encode<T: serde::Serialize>(data: T) -> Option<*mut c_char> {
    Some(
        CString::new(serde_json::to_vec(&data).ok()?)
            .ok()?
            .into_raw(),
    )
}
/// # Safety
/// The options argument must be a NUL-terminated UTF-8 JSON string.
#[no_mangle]
pub unsafe extern "C" fn cj_new(options: *const c_char) -> *mut Engine {
    guarded(|| Some(Box::into_raw(Box::new(Engine::new(decode(options)?)))))
}
/// # Safety
/// Pass a live handle and a NUL-terminated JSON path array. Serialize scans.
#[no_mangle]
pub unsafe extern "C" fn cj_scan(e: *const Engine, events: *const c_char) -> *mut c_char {
    guarded(|| {
        encode(
            e.as_ref()?
                .scan(&decode::<Vec<std::path::PathBuf>>(events)?)?,
        )
    })
}
/// # Safety
/// Supply a live handle and a NUL-terminated UTF-8 JSON query.
#[no_mangle]
pub unsafe extern "C" fn cj_search(e: *const Engine, query: *const c_char) -> *mut c_char {
    guarded(|| encode(e.as_ref()?.search(decode(query)?)?))
}
/// # Safety
/// Supply a live engine handle.
#[no_mangle]
pub unsafe extern "C" fn cj_cancel(e: *const Engine) {
    if let Some(e) = e.as_ref() {
        e.cancelled.store(true, Ordering::Relaxed)
    }
}
/// # Safety
/// Drop the handle exactly once after all calls have returned.
#[no_mangle]
pub unsafe extern "C" fn cj_drop(e: *mut Engine) {
    if !e.is_null() {
        drop(Box::from_raw(e))
    }
}
/// # Safety
/// Free a returned scan/search string exactly once.
#[no_mangle]
pub unsafe extern "C" fn cj_free(s: *mut c_char) {
    if !s.is_null() {
        drop(CString::from_raw(s))
    }
}

/// # Safety
/// Supply a live engine. Free the returned buffer with cj_free.
#[no_mangle]
pub unsafe extern "C" fn cj_snapshot(e: *const Engine) -> *mut c_char {
    guarded(|| Some(CString::new(e.as_ref()?.snapshot()?).ok()?.into_raw()))
}
/// # Safety
/// Supply a live engine and a valid buffer of length len. Serialize with scans.
#[no_mangle]
pub unsafe extern "C" fn cj_restore(e: *const Engine, bytes: *const u8, len: usize) -> *mut c_char {
    guarded(|| {
        if bytes.is_null() {
            return None;
        }
        encode(
            e.as_ref()?
                .restore(std::slice::from_raw_parts(bytes, len))?,
        )
    })
}
