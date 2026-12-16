# rilua WASM Demo

Browser Lua 5.1 interpreter built from rilua and WebAssembly. Type Lua
code, press **Run** or **Ctrl+Enter**, and see the output. All code runs
in the browser.

## Build and serve

```bash
rustup target add wasm32-unknown-unknown
cargo install wasm-pack

./build.sh
python3 -m http.server 8080
```

Open <http://localhost:8080>. An HTTP server is required because
browsers block ES module imports from `file://` URLs.

## Libraries

The demo loads `base`, `string`, `table`, `math`, and `coroutine`. It
leaves out `io`, `os`, `package`, and `debug`. See `docs/src/wasm.md` for the
full list.

`print` writes to a thread-local buffer because WASM has no stdout. The
demo returns that buffer after each run.
