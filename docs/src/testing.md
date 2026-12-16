# Testing

## Run the tests

```bash
cargo test
```

`cargo nextest run` is faster. Run `mise install` to install it, then use
`cargo nextest run --features dynmod`.

Before a commit, run the full gate:

```bash
./scripts/quality-gate.sh
```

It checks format, clippy with default and extra features, tests,
dependency policy, and rustdoc. It also runs clippy and rustdoc with Rust
1.98 to match CI. Run `mise install` first to install the required tools.

## Test layers

| Layer | Location | What it checks |
|-------|----------|----------------|
| Unit tests | `src/**` `#[cfg(test)]` | Lexer, parser, compiler, VM, GC, libraries |
| Integration tests | `tests/integration.rs` | CLI and Lua behavior end to end |
| Oracle tests | `tests/oracle.rs` | Same snippet in rilua and PUC-Rio Lua 5.1.1 |
| Property tests | `tests/proptest_fuzz.rs` | No panics on random input |
| Dynmod tests | `tests/dynmod.rs` | Native Rust modules (`dynmod` feature) |

Oracle tests compare stdout, stderr, and exit codes with PUC-Rio Lua
5.1.1. They skip if the reference binary is missing.

## Reference Lua 5.1.1

Oracle tests find the reference binary with `LUA_REFERENCE_BIN`. The
default path is `./lua-5.1.1/src/lua`.

```bash
curl -fsSL https://lua.org/ftp/lua-5.1.1.tar.gz -o lua-5.1.1.tar.gz
echo "c5daeed0a75d8e4dd2328b7c7a69888247868154acbda69110e97d4a6e17d1f0  lua-5.1.1.tar.gz" | sha256sum -c
tar -xzf lua-5.1.1.tar.gz
make -C lua-5.1.1 linux
```

To run oracle tests:

```bash
LUA_REFERENCE_BIN=./lua-5.1.1/src/lua cargo test --test oracle
```

## Official Lua test suite

The official Lua 5.1.1 tests are optional. Download them from
<https://lua.org/tests/>:

```bash
curl -fsSL https://www.lua.org/tests/lua5.1-tests.tar.gz -o lua5.1-tests.tar.gz
echo "49e4ca6561f82ea605908c5041ab5fad66ed9930fa0686675bd51b02767f18ad  lua5.1-tests.tar.gz" | sha256sum -c
tar -xzf lua5.1-tests.tar.gz
mv lua5.1-tests lua-5.1-tests
```

Build release, then run the full suite from its directory:

```bash
cargo build --release
cd lua-5.1-tests
mkdir -p libs
RILUA_TEST_LIB=1 ../target/release/rilua all.lua
```

The `RILUA_TEST_LIB=1` flag loads the test helper module `T`, which
matches PUC-Rio's `ltests.c`. Build in release mode; some tests are slow
in debug builds.

Run one file:

```bash
cd lua-5.1-tests
RILUA_TEST_LIB=1 LUA_PATH="?;./?.lua" ../target/release/rilua gc.lua
```

All 23 files pass through `all.lua`. `big.lua` fails when run alone
because it needs the coroutine wrapper that `all.lua` adds. This is the
same in PUC-Rio.
