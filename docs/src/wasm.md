# WebAssembly

rilua builds for `wasm32-unknown-unknown`. The compiler, VM, and
libraries that do not need a filesystem or processes work as usual.

## Libraries on WASM

| Library | Status |
|---------|--------|
| `base`, `string`, `table`, `math`, `coroutine` | Work |
| `debug` | Works except `debug.debug` |
| `io` | Returns errors for file operations |
| `os` | Clock and date return defaults; file and process calls error |
| `package` | `require` works for preloaded modules only |

Load only the libraries you need:

```rust
use rilua::{Lua, StdLib};

let libs = StdLib::BASE | StdLib::STRING | StdLib::TABLE
    | StdLib::MATH | StdLib::COROUTINE;
let mut lua = Lua::new_with(libs)?;
```

`print` writes to stdout. WASM has no stdout, so replace `print` to
capture output as the browser demo does.

On WASM, number parsing uses `.` as the decimal point and has no locale
support. `dynmod` is not available. `send` works.

## Browser demo

The demo is in `examples/wasm-demo/`.

```bash
rustup target add wasm32-unknown-unknown
cd examples/wasm-demo
./build.sh
python3 -m http.server 8080
```

Open <http://localhost:8080>. The demo needs an HTTP server because
browsers block ES module imports from `file://` URLs.

## Use in a crate

Add both crates to `Cargo.toml`:

```toml
[dependencies]
rilua = "0.1"
wasm-bindgen = "0.2"

[lib]
crate-type = ["cdylib"]
```

Then expose a function with `wasm-bindgen`:

```rust
use wasm_bindgen::prelude::*;
use rilua::{Lua, StdLib};

#[wasm_bindgen]
pub fn eval_lua(code: &str) -> String {
    let libs = StdLib::BASE | StdLib::STRING | StdLib::TABLE
        | StdLib::MATH | StdLib::COROUTINE;

    let mut lua = match Lua::new_with(libs) {
        Ok(lua) => lua,
        Err(err) => return format!("init error: {err}"),
    };

    match lua.exec(code) {
        Ok(()) => String::new(),
        Err(err) => format!("{err}"),
    }
}
```

Build with `wasm-pack build --target web`.
