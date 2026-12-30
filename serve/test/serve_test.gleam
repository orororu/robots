import gleeunit
import serve

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn resolve_test() {
  assert serve.resolve("demo", "/") == Ok("demo")
  assert serve.resolve("demo", "/assets/textures.json")
    == Ok("demo/assets/textures.json")
  assert serve.resolve("demo", "/a%20b.json") == Ok("demo/a b.json")
}

pub fn resolve_refuses_climbing_out_test() {
  assert serve.resolve("demo", "/../secret") == Error(Nil)
  assert serve.resolve("demo", "/assets/%2e%2e/%2e%2e/x") == Error(Nil)
  assert serve.resolve("demo", "/a%2F..%2Fb") == Error(Nil)
}

pub fn content_type_test() {
  assert serve.content_type("x/index.html") == "text/html; charset=utf-8"
  assert serve.content_type("x/body.WEBP") == "image/webp"
  assert serve.content_type("x/noext") == "application/octet-stream"
}
