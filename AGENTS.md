# AGENTS.md

Guide for coding agents that work on rilua.

## Project

rilua is a Lua 5.1.1 interpreter written in Rust. It targets the Lua
behavior of the World of Warcraft client and PUC-Rio Lua 5.1.1. It is
made for addon authors, hobby games, and small Rust applications.

Rules:

- Zero external dependencies. Use only the Rust standard library.
- Target Lua 5.1.1 only. Not 5.2+, not Luau.
- Match PUC-Rio Lua 5.1.1 output, errors, and library behavior.

## Commands

```bash
cargo build
cargo run --bin rilua -- script.lua
cargo run --bin rilua -- -e 'print("hi")'
cargo run --bin riluac -- -l script.lua
cargo test
cargo nextest run
cargo fmt -- --check
cargo clippy --all-targets -- -D warnings
cargo doc --no-deps
./scripts/quality-gate.sh
```

The crate has two binaries and no default. Always pass `--bin rilua` or
`--bin riluac` to `cargo run`.

Debug output is set at compile time:

```bash
LUA_DEBUG_LEXER=1 cargo build    # Tokens
LUA_DEBUG_PARSER=1 cargo build   # AST
LUA_DEBUG_COMPILER=1 cargo build # Bytecode
LUA_DEBUG_VM=1 cargo build       # VM instructions
LUA_DEBUG_GC=1 cargo build       # GC stats
```

## Reference Lua

The PUC-Rio source answers behavior questions. The official tests check
compatibility. Both are optional and ignored by git.

```bash
curl -fsSL https://lua.org/ftp/lua-5.1.1.tar.gz -o lua-5.1.1.tar.gz
echo "c5daeed0a75d8e4dd2328b7c7a69888247868154acbda69110e97d4a6e17d1f0  lua-5.1.1.tar.gz" | sha256sum -c
tar -xzf lua-5.1.1.tar.gz
make -C lua-5.1.1 linux
```

Oracle tests use `LUA_REFERENCE_BIN` (default `./lua-5.1.1/src/lua`).

Official tests:

```bash
curl -fsSL https://www.lua.org/tests/lua5.1-tests.tar.gz -o lua-5.1-tests.tar.gz
echo "49e4ca6561f82ea605908c5041ab5fad66ed9930fa0686675bd51b02767f18ad  lua-5.1-tests.tar.gz" | sha256sum -c
tar -xzf lua5.1-tests.tar.gz
mv lua5.1-tests lua-5.1-tests
cd lua-5.1-tests
mkdir -p libs
RILUA_TEST_LIB=1 ../target/release/rilua all.lua
```

Run tests from inside `lua-5.1-tests/`. Several tests use relative paths.

## Code map

Pipeline: Source -> Lexer -> Parser -> AST -> Compiler -> Proto -> VM

- `src/compiler/`: lexer, parser, AST, code generator
- `src/vm/`: state, instruction loop, GC, tables, strings, closures,
  bytecode dump and load
- `src/stdlib/`: one file per standard library
- `src/bin/`: `rilua` and `riluac`
- `tests/`: integration, oracle, property, and dynmod tests
- `examples/`: embedding and native module examples
- `docs/`: short guides for users and contributors

Use snake_case for functions, PascalCase for types, and
SCREAMING_SNAKE_CASE for constants.

`Val` in `src/vm/value.rs` is the Lua value enum. GC objects use
`GcRef<T>`, an index plus a generation counter.

## Style

The lint config in `Cargo.toml` is strict. It enables clippy pedantic,
nursery, and cargo groups.

- Return `Result` from library code. Do not use `unwrap()` or `expect()`
  outside tests.
- Keep `unsafe` limited to `src/platform.rs`, the `send` feature,
  `src/dynmod.rs`, and the test T module.
- Follow the existing code style. Make small, focused changes.
- Put facts in one place. Link to other docs instead of repeating them.

## Tests

- Unit tests live in `#[cfg(test)]` blocks in each module.
- Integration tests run the `rilua` binary.
- Oracle tests compare output with PUC-Rio Lua 5.1.1.
- Property tests check that random input does not panic.
- All 23 official Lua 5.1.1 test files pass through `all.lua`.

See [docs/src/testing.md](docs/src/testing.md) for the test layers and commands.

## Performance

The release binary should stay within about the same speed as before.
Use `./scripts/bench-puc-rio.sh` for the full suite and
`./scripts/benchmark-tests.sh` for per-test times. Both need the PUC-Rio
source and test suite.

See [docs/src/performance.md](docs/src/performance.md).

## Rules

1. Run `cargo fmt` before a commit.
2. Fix all clippy warnings.
3. Make all tests pass.
4. Do not add dependencies. Dev dependencies need a clear reason.
5. Read `lua-5.1.1/src/` for Lua behavior before you implement it.
6. Run `./scripts/quality-gate.sh` before you finish. It checks the MSRV
   toolchain (Rust 1.98) as CI does.
7. Do not commit local agent files such as `.claude/` or `.serena/`.
8. Apply the `karpathy-guidelines` skill for each code change. Keep the
   change small and verify it.

## Docs

- [Architecture](docs/src/architecture.md)
- [Rust API](docs/src/api.md)
- [Testing](docs/src/testing.md)
- [Performance](docs/src/performance.md)
- [WebAssembly](docs/src/wasm.md)

Docs are markdown in `docs/src/` and build with mdbook. Update
`docs/src/SUMMARY.md` and links when you add or rename a page.
