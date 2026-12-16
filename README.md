# rilua

A Lua 5.1.1 interpreter written in Rust. No C compiler, no runtime
dependencies, only the Rust standard library.

rilua matches the Lua 5.1.1 behavior of the World of Warcraft client and
the PUC-Rio reference interpreter. Use it for addon testing, small games,
and embedded scripting in Rust.

[**Try it in your browser**](https://wowemulation-dev.github.io/rilua/)

[![CI](https://github.com/wowemulation-dev/rilua/actions/workflows/ci.yml/badge.svg)](https://github.com/wowemulation-dev/rilua/actions/workflows/ci.yml)
[![crates.io](https://img.shields.io/crates/v/rilua.svg)](https://crates.io/crates/rilua)
[![docs.rs](https://img.shields.io/docsrs/rilua)](https://docs.rs/rilua)
[![License](https://img.shields.io/badge/license-MIT%20OR%20Apache--2.0-blue.svg)](LICENSE-MIT)

## Install

```bash
cargo install rilua
```

This installs `rilua` and `riluac`. You can also download a prebuilt
binary from [Releases](https://github.com/wowemulation-dev/rilua/releases/latest).

```bash
# Start the REPL
rilua

# Run a file
rilua script.lua

# Run a string
rilua -e 'print("hello")'

# Compile to bytecode
riluac -o script.luac script.lua
```

The command-line tools follow `lua` and `luac` from Lua 5.1.1. Run
`rilua --help` and `riluac --help` to see the options.

## Embed in Rust

Add the crate to `Cargo.toml`:

```toml
[dependencies]
rilua = "0.1"
```

Run Lua from a Rust program:

```rust
use rilua::{Lua, LuaApiMut};

fn main() -> rilua::LuaResult<()> {
    let mut lua = Lua::new()?;
    lua.exec(r#"print("hello from Lua")"#)?;
    Ok(())
}
```

Read and write values with `lua.global("x")` and `lua.set_global("x", value)`.
Load and call a function with `lua.load(source)` and `lua.call_function`.
See [examples/embedding.rs](examples/embedding.rs) for a complete example.

To limit what a script can do, load only the libraries you need:

```rust
use rilua::{Lua, StdLib};

let mut lua = Lua::new_with(
    StdLib::BASE | StdLib::STRING | StdLib::TABLE | StdLib::MATH,
)?;
```

`io`, `os`, `debug`, and `package` are not loaded in that example.
More examples are in `examples/`. See [docs/src/api.md](docs/src/api.md)
for the API guide and [docs.rs/rilua](https://docs.rs/rilua) for the full
API.

## What works

- All Lua 5.1.1 language features: closures, varargs, coroutines,
  metatables, environments, and tail calls
- All nine standard libraries
- PUC-Rio bytecode dump and load
- Binary chunks that load in PUC-Rio and the other way around
- The official Lua 5.1.1 test suite (23/23 files through `all.lua`)
- Linux, macOS, Windows, and `wasm32-unknown-unknown` builds

Known limits:

- rilua provides Lua 5.1.1. WoW API stubs and the WoW `bit` library are
  not included yet.
- `debug.debug()` is a stub.
- `package.loadlib` does not load PUC-Rio C modules. With the `dynmod`
  feature it loads Rust modules built against rilua.
- On WASM, the `io` and `os` libraries return errors for file and process
  operations.

See [docs/src/wasm.md](docs/src/wasm.md) for browser builds.

## Build and test

Rust 1.98 or newer is required.

```bash
cargo build
cargo test
```

For the full check, run `mise install` once and then:

```bash
./scripts/quality-gate.sh
```

The official Lua 5.1.1 tests and the reference binary are optional. See
[docs/src/testing.md](docs/src/testing.md) and
[CONTRIBUTING.md](CONTRIBUTING.md).

## Docs

- [Architecture](docs/src/architecture.md)
- [Rust API](docs/src/api.md)
- [Testing](docs/src/testing.md)
- [Performance](docs/src/performance.md)
- [WebAssembly](docs/src/wasm.md)

## License

MIT OR Apache-2.0. See `LICENSE-MIT` and `LICENSE-APACHE`.

rilua is not affiliated with Blizzard Entertainment.
