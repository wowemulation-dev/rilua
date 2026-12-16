# Contributing

## Setup

Install Rust 1.98 or newer with `rustup`, or run `mise install` to get the
pinned toolchain and test tools.

```bash
cargo build
cargo run --bin rilua -- examples/hello.lua
cargo run --bin riluac -- -l examples/hello.lua
```

## Test

```bash
cargo test
```

`cargo nextest run` is an optional faster runner. `mise install` installs
it with the other tools.

For the full check, run `./scripts/quality-gate.sh`. It runs format,
clippy, tests, dependency checks, and rustdoc. It matches CI.

Oracle tests and the official Lua 5.1.1 suite need the PUC-Rio source and
test files. See [docs/src/testing.md](docs/src/testing.md) for the short
setup and commands.

## Rules

- Keep zero runtime dependencies.
- Target Lua 5.1.1 only.
- Match PUC-Rio Lua 5.1.1 output and errors.
- Return `Result` from library code.
- Run `cargo fmt` and the quality gate before you finish.

Coding agents must read [AGENTS.md](AGENTS.md).
