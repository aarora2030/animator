//// The library of saved drawings. A drawing is a name and the source of its draw
//// function.

import examples
import gleam/dynamic/decode
import gleam/json
import gleam/list

// ── localStorage (data_ffi.mjs) ───────────────────────────────────────────────

/// The string stored in localStorage under key, or an Error if there isn't one.
@external(javascript, "./data_ffi.mjs", "storageGet")
pub fn storage_get(key: String) -> Result(String, Nil)

/// Store value in localStorage under key, replacing anything already there. If that
/// isn't possible, this logs the reason to the browser console.
@external(javascript, "./data_ffi.mjs", "storageSet")
pub fn storage_set(key: String, value: String) -> Nil

// ── The new-drawing prompt (data_ffi.mjs) ─────────────────────────────────────

/// Prompt the user to name a new drawing; "" (empty string) means they
/// cancelled or left it blank.
@external(javascript, "./data_ffi.mjs", "promptDrawingName")
pub fn prompt_drawing_name() -> String

// ── Drawing library ───────────────────────────────────────────────────────────

pub type Drawing =
  #(String, String)

pub type Library {
  Library(drawings: List(Drawing), current: String)
}

pub const storage_key = "animator.library"

/// Bump when built-in examples change so saved libraries refresh once (keeps custom
/// drawings after that until the next bump).
pub const library_version = "3"

pub const library_version_key = "animator.library.version"

@external(javascript, "./data_ffi.mjs", "storageRemove")
fn storage_remove(key: String) -> Nil

pub fn from_examples() -> Library {
  case examples.all {
    [#(name, _), ..] -> Library(examples.all, name)
    [] -> Library([], "")
  }
}

pub fn load() -> Library {
  case storage_get(library_version_key) {
    Ok(v) if v == library_version -> load_saved_library()
    _ -> reset_library_from_examples()
  }
}

fn load_saved_library() -> Library {
  let lib = case storage_get(storage_key) {
    Ok(json) ->
      case json.parse(json, library_decoder()) {
        Ok(saved) -> saved
        Error(_) -> from_examples()
      }
    Error(Nil) -> from_examples()
  }
  let lib = merge_builtin_examples(lib)
  save(lib)
  lib
}

fn reset_library_from_examples() -> Library {
  storage_remove(storage_key)
  let lib = from_examples()
  save(lib)
  storage_set(library_version_key, library_version)
  lib
}

/// Add any examples from examples.all that are not already in the library (so new
/// starter drawings appear without clearing localStorage).
fn merge_builtin_examples(lib: Library) -> Library {
  list.fold(examples.all, lib, fn(acc, drawing) {
    let #(name, source) = drawing
    case list.any(acc.drawings, fn(d) { d.0 == name }) {
      True -> acc
      False -> Library([#(name, source), ..acc.drawings], acc.current)
    }
  })
}

pub fn save(lib: Library) -> Nil {
  storage_set(storage_key, encode_library(lib))
}

pub fn source_of(lib: Library, name: String) -> String {
  case list.find(lib.drawings, fn(d) { d.0 == name }) {
    Ok(#(_, source)) -> source
    Error(Nil) -> ""
  }
}

pub fn with_source(lib: Library, name: String, source: String) -> Library {
  Library(update_source(lib.drawings, name, source), lib.current)
}

pub fn with_current(lib: Library, name: String) -> Library {
  Library(lib.drawings, name)
}

pub fn add_drawing(lib: Library, name: String, source: String) -> Library {
  Library([#(name, source), ..lib.drawings], name)
}

fn update_source(
  drawings: List(Drawing),
  name: String,
  source: String,
) -> List(Drawing) {
  list.map(drawings, fn(d) {
    case d {
      #(n, _) if n == name -> #(n, source)
      other -> other
    }
  })
}

fn drawing_decoder() -> decode.Decoder(Drawing) {
  use name <- decode.field("name", decode.string)
  use source <- decode.field("source", decode.string)
  decode.success(#(name, source))
}

fn library_decoder() -> decode.Decoder(Library) {
  use drawings <- decode.field("drawings", decode.list(of: drawing_decoder()))
  use current <- decode.field("current", decode.string)
  decode.success(Library(drawings, current))
}

fn encode_library(lib: Library) -> String {
  json.to_string(json.object([
    #(
      "drawings",
      json.array(lib.drawings, of: fn(d) {
        json.object([
          #("name", json.string(d.0)),
          #("source", json.string(d.1)),
        ])
      }),
    ),
    #("current", json.string(lib.current)),
  ]))
}