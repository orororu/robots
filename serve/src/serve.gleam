//// A tiny static file server for the demos.
////
////   gleam run                       # serves ../demos/frame on port 8000
////   gleam run -- ../demos/frame 8080
////
//// Localhost only, no caching (edits show on reload), follows symlinks.

import argv
import gleam/bytes_tree
import gleam/erlang/process
import gleam/http/request.{type Request}
import gleam/http/response.{type Response}
import gleam/int
import gleam/io
import gleam/list
import gleam/option.{None}
import gleam/result
import gleam/string
import gleam/uri
import mist.{type Connection, type ResponseData}
import simplifile

pub fn main() -> Nil {
  let #(root, port) = case argv.load().arguments {
    [] -> #("../demos/frame", 8000)
    [dir] -> #(dir, 8000)
    [dir, port, ..] -> #(dir, int.parse(port) |> result.unwrap(8000))
  }
  case simplifile.is_directory(root) {
    Ok(True) -> Nil
    _ -> panic as { "not a directory: " <> root }
  }

  let assert Ok(_) =
    mist.new(fn(req) { handle(req, root) })
    |> mist.bind("localhost")
    |> mist.port(port)
    |> mist.after_start(fn(_, _, _) {
      io.println(
        "Serving " <> root <> " at http://localhost:" <> int.to_string(port),
      )
    })
    |> mist.start
  process.sleep_forever()
}

fn handle(req: Request(Connection), root: String) -> Response(ResponseData) {
  let file = case resolve(root, req.path) {
    Ok(path) ->
      case simplifile.is_directory(path) {
        Ok(True) -> Ok(path <> "/index.html")
        _ -> Ok(path)
      }
    Error(Nil) -> Error(Nil)
  }
  let sent =
    result.try(file, fn(path) {
      mist.send_file(path, offset: 0, limit: None)
      |> result.replace_error(Nil)
      |> result.map(fn(body) { #(path, body) })
    })
  case sent {
    Ok(#(path, body)) ->
      response.new(200)
      |> response.set_header("content-type", content_type(path))
      |> response.set_header("cache-control", "no-store")
      |> response.set_body(body)
    Error(Nil) ->
      response.new(404)
      |> response.set_header("content-type", "text/plain; charset=utf-8")
      |> response.set_body(mist.Bytes(bytes_tree.from_string("Not found")))
  }
}

/// The file a request path maps to under `root`. Refuses `..`, so a request
/// can't climb out of the folder.
pub fn resolve(root: String, path: String) -> Result(String, Nil) {
  let segments =
    path
    |> string.split("/")
    |> list.filter(fn(s) { s != "" && s != "." })
    |> list.map(fn(s) { uri.percent_decode(s) |> result.unwrap(s) })
  case list.any(segments, fn(s) { s == ".." || string.contains(s, "/") }) {
    True -> Error(Nil)
    False -> Ok(string.join([root, ..segments], "/"))
  }
}

pub fn content_type(path: String) -> String {
  let ext = case string.split(path, ".") |> list.last {
    Ok(ext) -> string.lowercase(ext)
    Error(Nil) -> ""
  }
  case ext {
    "html" -> "text/html; charset=utf-8"
    "js" | "mjs" -> "text/javascript; charset=utf-8"
    "css" -> "text/css; charset=utf-8"
    "json" -> "application/json"
    "md" | "txt" -> "text/plain; charset=utf-8"
    "svg" -> "image/svg+xml"
    "png" -> "image/png"
    "jpg" | "jpeg" -> "image/jpeg"
    "webp" -> "image/webp"
    "gif" -> "image/gif"
    "wav" -> "audio/wav"
    "ogg" -> "audio/ogg"
    "mp3" -> "audio/mpeg"
    _ -> "application/octet-stream"
  }
}
