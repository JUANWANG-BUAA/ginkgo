pub mod api;
#[allow(clippy::unwrap_used)]
mod frb_generated; /* AUTO INJECTED BY flutter_rust_bridge. This line may not be accurate, and you can change it according to your needs. */

/// JVM entry point for the Android credential vault. Flutter loads this
/// library from Dart, which does not run `JNI_OnLoad`; `MainActivity` calls
/// `System.loadLibrary` first so the app class loader is available here.
///
/// # Safety
/// Must only be invoked by the Android JVM with a valid `JavaVM*` pointer.
#[cfg(target_os = "android")]
#[unsafe(no_mangle)]
pub unsafe extern "system" fn JNI_OnLoad(
    vm: *mut core::ffi::c_void,
    _reserved: *mut core::ffi::c_void,
) -> i32 {
    // SAFETY: Android supplies this JavaVM pointer to the exported JNI_OnLoad entry point.
    unsafe { ginkgo_runtime::jni_on_load(vm) }
}
