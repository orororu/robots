# serve

A tiny static file server for the demos, on the Erlang target with mist.

```sh
cd serve
gleam run                          # serves ../demos/frame at http://localhost:8000
gleam run -- ../demos/frame 8080   # another folder or port
```

- It listens on localhost only.
- It sends `cache-control: no-store`, so edits show on reload.
- It follows symlinks, such as `demos/frame/assets`.
- It refuses paths with `..`.
