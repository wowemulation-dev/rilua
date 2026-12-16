# Examples

Rust examples:

```bash
cargo run --example embedding
cargo run --example native_function
cargo run --example selective_stdlib
cargo run --example advanced_embedding
cargo run --example run_file -- examples/hello.lua
```

- `embedding.rs`: create a state, run code, read and write globals,
  call a Lua function.
- `native_function.rs`: expose a Rust function to Lua.
- `selective_stdlib.rs`: load only some standard libraries.
- `advanced_embedding.rs`: userdata, metatables, coroutines, and error
  handling. Uses `advanced.lua`.
- `run_file.rs`: run a Lua file from the command line.

`hello.lua` is a small script used by `run_file`.

## Native module

`native_module/` is a Rust `cdylib` for the `dynmod` feature:

```bash
cargo build --manifest-path examples/native_module/Cargo.toml
```

Set `package.cpath` to the build directory and use `require("hello")`.
The file name is `libhello.so` on Linux.

```lua
package.cpath = "examples/native_module/target/debug/lib?.so"
local hello = require("hello")
print(hello.greet("world")) --> Hello, world!
```

Run the dynmod tests with `cargo nextest run --features dynmod`.

## WASM demo

`wasm-demo/` is the browser demo. See `wasm-demo/README.md`.
