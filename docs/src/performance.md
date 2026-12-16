# Performance

rilua runs the PUC-Rio Lua 5.1.1 test suite about 1.7 times slower than
PUC-Rio Lua 5.1.1 built with `-O2`. Most of the gap is in VM dispatch,
table iteration, compilation, and function calls. String, pattern, and
file tests are close to PUC-Rio speed.

For config files, scripting hooks, and game logic, this speed is usually
enough. If you need maximum speed, use LuaJIT or C Lua.

## Measure

Build release, then compare per-test times:

```bash
cargo build --release
./scripts/benchmark-tests.sh 10
```

Measure the full suite:

```bash
./scripts/bench-puc-rio.sh target/release/rilua 5
```

Both scripts need the PUC-Rio Lua 5.1.1 source and test suite (see
[testing.md](testing.md)).

## Profile

```bash
CARGO_PROFILE_RELEASE_STRIP=false cargo flamegraph --bin rilua -- script.lua
```

The release profile strips symbols. Set `CARGO_PROFILE_RELEASE_STRIP=false`
when you profile. On Linux, install `perf` first.
