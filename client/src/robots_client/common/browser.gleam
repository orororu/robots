@external(javascript, "./browser_ffi.mjs", "now")
pub fn now() -> Int

@external(javascript, "./browser_ffi.mjs", "randomSeed")
pub fn random_seed() -> Int

@external(javascript, "./browser_ffi.mjs", "every")
pub fn every(ms: Int, callback: fn() -> Nil) -> Nil

@external(javascript, "./browser_ffi.mjs", "onKeydown")
pub fn on_keydown(callback: fn(String) -> Nil) -> Nil

/// The saved profile's text, or "" if there is none.
@external(javascript, "./browser_ffi.mjs", "loadProfile")
pub fn load_profile() -> String

@external(javascript, "./browser_ffi.mjs", "saveProfile")
pub fn save_profile(text: String) -> Nil

/// The saved run's text, or "" if there is none.
@external(javascript, "./browser_ffi.mjs", "loadRun")
pub fn load_run() -> String

/// Save the run in progress; "" forgets it.
@external(javascript, "./browser_ffi.mjs", "saveRun")
pub fn save_run(text: String) -> Nil

/// The window's width in CSS pixels.
@external(javascript, "./browser_ffi.mjs", "viewportWidth")
pub fn viewport_width() -> Int

/// Call back with the new width whenever the window is resized.
@external(javascript, "./browser_ffi.mjs", "onResize")
pub fn on_resize(callback: fn(Int) -> Nil) -> Nil
