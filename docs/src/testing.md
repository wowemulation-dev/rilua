# Testing Strategy

## Decision

**Spec-driven, multi-layer testing. Unit tests for internals,
oracle comparison for behavioral equivalence, integration tests
for language semantics, PUC-Rio official test suite as the
compatibility target.**

Current: 1343 tests (626 unit, 435 integration, 277 oracle, 5 proptest).
With the `dynmod` feature: 1351 tests (628 unit, 435 integration,
277 oracle, 5 proptest, 6 dynmod). All five layers are active.

## Test Layers

### Layer 1: Unit Tests

In-module `#[cfg(test)]` blocks testing internal components in
isolation. Every implementation chunk includes unit tests.

**Lexer tests** (`src/compiler/lexer.rs`):

- Token type recognition for all keywords and symbols
- Number literal parsing (decimal, hex, float, exponent)
- String literal parsing (escapes, long brackets)
- Comment handling (single-line, long comments)
- Error cases (unterminated strings, invalid escapes)
- Source position tracking

**Parser tests** (`src/compiler/parser.rs`):

- Expression parsing with operator precedence
- Statement parsing for each statement type
- Block and scope handling
- Error recovery and error messages
- AST structure verification

**Compiler tests** (`src/compiler/codegen.rs`):

- Instruction emission for each AST node type
- Register allocation
- Constant pool management
- Upvalue resolution
- Jump backpatching

**VM tests** (`src/vm/`):

- Instruction dispatch correctness
- Stack manipulation
- GC arena allocation and collection
- Table operations (get, set, resize)
- String interning
- Closure creation and upvalue management

### Layer 2: Oracle Comparison Tests

Oracle comparison tests run the same Lua code in both rilua and
PUC-Rio Lua 5.1.1, comparing output to verify behavioral equivalence.
Unit tests and integration tests might not catch these divergences.

#### Reference Binaries

- **lua** (interpreter): `./lua-5.1.1/src/lua`
- **luac** (compiler/lister): `./lua-5.1.1/src/luac`

You build both from the official PUC-Rio Lua 5.1.1 tarball. See
`AGENTS.md` for download, verification, and build instructions.

Set the `lua` binary path with the `LUA_REFERENCE_BIN`
environment variable (defaults to `./lua-5.1.1/src/lua`). Tests
that require the reference binary skip gracefully if it is not
available.

CI enforces equivalence. The **Oracle Equivalence** job in
`.github/workflows/ci.yml` builds the reference binary, pins
`LUA_REFERENCE_BIN` to an absolute path, and runs
`cargo test --test oracle`. The tests run rather than skip, so any
divergence from PUC-Rio fails the job. `ci-success` makes it a
required check.

#### Oracle Test Framework

Test helpers in `tests/helpers/`:

```text
// tests/helpers/oracle.rs

/// Path to the PUC-Rio binary (LUA_REFERENCE_BIN or the default).
pub fn reference_bin() -> PathBuf;

/// Whether the reference binary is present.
pub fn reference_available() -> bool;

/// Run code in PUC-Rio and return its output, or None if unavailable.
pub fn run_reference(code: &str) -> Option<LuaOutput>;

/// Run code in the rilua binary.
pub fn run_rilua(code: &str) -> LuaOutput;

/// Assert expected stdout from PUC-Rio.
pub fn assert_reference_output(code: &str, expected_stdout: &str);

/// Run in both interpreters, assert stdout matches.
pub fn assert_matches_reference(code: &str);

/// Same, comparing stderr with the program name stripped.
pub fn assert_matches_reference_stderr(code: &str);
```

Usage in tests:

```text
#[test]
fn arithmetic_matches_reference() {
    assert_matches_reference("print(1 + 2)");
    assert_matches_reference("print(2 ^ 10)");
    assert_matches_reference("print(10 % 3)");
    assert_matches_reference("print(-7 % 3)");  // floor modulo
}
```

#### Bytecode Compatibility

There is no automated bytecode-comparison test suite. Bytecode
equivalence is checked in two ways:

- The PUC-Rio suite's `all.lua` round-trips every test file through
  `string.dump` and `loadstring`, which exercises the binary chunk
  reader and writer.
- Manual comparison: compile a snippet with `riluac -l` and PUC-Rio
  `luac -l` and compare the instruction listings.

Binary chunks are cross-compatible: PUC-Rio loads rilua chunks and
rilua loads PUC-Rio chunks. Simple programs produce byte-identical
output. Constant pool order and debug formatting may differ without
affecting semantics.

#### Test Categories

| Category | Binary | Mechanism |
|----------|--------|-----------|
| Unit tests | `rilua` (lib) | `cargo test --lib` |
| Integration tests | `tests/integration.rs` | Runs the `rilua` binary end to end |
| Oracle comparison | `tests/oracle.rs` | Runs code in both rilua and PUC-Rio |
| Property tests | `tests/proptest_fuzz.rs` | proptest, checks for panics on random input |
| Dynmod tests | `tests/dynmod.rs` | `cargo test --features dynmod` |
| PUC-Rio suite | external | `scripts/compare.sh` or `all.lua` |

### Layer 3: Integration Tests

Rust integration tests in `tests/` exercise language features through the
full pipeline. Most call the `rilua` binary via `CARGO_BIN_EXE_rilua` and
compare stdout, stderr, and exit code.

- `tests/integration.rs`: end-to-end tests for the CLI, language
  semantics, and standard libraries.
- `tests/oracle.rs`: runs the same code in rilua and PUC-Rio and compares
  output (see Layer 2).
- `tests/proptest_fuzz.rs`: property tests check that the lexer, parser,
  compiler, and VM do not panic on arbitrary input.
- `tests/dynmod.rs`: native module loading (`dynmod` feature).
- `tests/helpers/oracle.rs`: reference-binary discovery and runners.

Tests are grouped by section comments inside each file rather than by
separate `.lua` files. The section order follows the Lua 5.1 Reference
Manual: language semantics first, then the standard libraries.

### Layer 4: PUC-Rio Official Test Suite

The PUC-Rio Lua 5.1.1 test suite (`./lua-5.1-tests/`) is the
compatibility target. These are verbatim test files from the
official Lua test tarball. See `AGENTS.md` for download instructions.

#### Official Running Modes

Per [lua.org/tests/](https://lua.org/tests/), the test suite has
three running modes:

1. **Portable mode**: `lua -e"_U=true" all.lua` -- skips
   system-dependent tests and memory-intensive operations.
2. **Full mode**: `lua all.lua` -- tests every corner of the
   language. Requires compiled C libraries in `libs/` subdirectory.
3. **Internal mode**: Recompile Lua with `ltests.c`/`ltests.h` to
   enable the T (testC) library for internal VM tests.

#### What `all.lua` Does

The `all.lua` runner is not a simple file list. It modifies the
runtime environment before running each test:

- Sets GC parameters: `collectgarbage("setstepmul", 180)` and
  `setpause(190)`.
- Redefines `dofile` to round-trip every test file through
  `string.dump` + `loadstring`, implicitly testing binary chunk
  serialization and deserialization.
- Wraps `big.lua` in `coroutine.wrap` (the file yields values).
- `calls.lua` expects a `deep` variable set by `main.lua`.
- Sets a `debug.sethook` call/return hook during cleanup (line 118).

#### How rilua Runs These Tests

rilua can run `all.lua` directly. Individual file execution is also
supported and gives clearer failure attribution. Two approaches are
available:

**Important**: Run tests from the `lua-5.1-tests/` directory.
Several tests depend on relative paths. `attrib.lua` creates files
in `libs/`. `math.lua` and `verybig.lua` require `checktable.lua`
via `LUA_PATH`. File tests reference paths relative to the test
directory. Running from the project root will cause false failures.

**Individual file execution** (primary):

```bash
# Run from the test directory (required)
cd lua-5.1-tests
mkdir -p libs

# Run a single test
RILUA_TEST_LIB=1 LUA_PATH="?;./?.lua" ../target/release/rilua <test>.lua

# Run all tests
for f in *.lua; do
  [ "$f" = "all.lua" ] && continue
  echo -n "$(basename $f .lua): "
  timeout 30 env RILUA_TEST_LIB=1 LUA_PATH="?;./?.lua" \
    ../target/release/rilua "$f" >/dev/null 2>&1 && echo "PASS" || echo "FAIL"
done
```

**Comparison script** (`scripts/compare.sh`):

```bash
# Compare all test files between PUC-Rio and rilua
scripts/compare.sh ./lua-5.1.1/src/lua ./target/release/rilua
```

The comparison script runs each `.lua` file individually (except
`all.lua`) with a 10-second timeout, reporting PASS/FAIL/TIMEOUT
for both interpreters. This differs from `all.lua` in that:

- No `string.dump`/`loadstring` round-trip (tests run directly).
- No GC parameter tuning.
- No inter-test state (`big.lua` runs standalone, not in a
  coroutine; `calls.lua` runs without `deep` from `main.lua`).
- Each test gets a fresh interpreter state.

The Compatibility workflow
(`.github/workflows/compatibility.yml`) runs this script after CI and
posts the table as a report. It is informational: the script exits 0
regardless of mismatches. Standalone file runs produce false
mismatches. For example, `main.lua` fails under PUC-Rio without the
`all.lua` harness. The enforced equivalence gate is the oracle job in
CI, not this script.

rilua also passes `all.lua` directly (see
[What `all.lua` Does](#what-alllua-does) for its additional
requirements).

#### T Module

rilua implements PUC-Rio's internal test library (`T` global),
the Rust equivalent of `ltests.c`. Activate it with the
`RILUA_TEST_LIB=1` environment variable. 25 functions are
registered:

| Function | Description |
|----------|-------------|
| `T.querytab` | Returns (array size, hash size) for a table |
| `T.hash` | Returns hash-part index for a key in a table |
| `T.int2fb` | Converts integer to float-byte encoding |
| `T.log2` | Returns floor(log2(x)) |
| `T.listcode` | Returns list of opcodes for a function |
| `T.setyhook` | Sets yield-on-hook for a coroutine thread |
| `T.resume` | Resumes a coroutine (no arguments) |
| `T.d2s` | Converts f64 to 8-byte native-endian string |
| `T.s2d` | Converts 8-byte native-endian string to f64 |
| `T.testC` | C API mini-interpreter |
| `T.newuserdata` | Create userdata with given byte size |
| `T.udataval` | Return unique integer ID for userdata |
| `T.pushuserdata` | Find/create userdata by its ID |
| `T.ref` | Store object in registry, return integer key |
| `T.unref` | Remove registry entry |
| `T.getref` | Get value from registry by key |
| `T.upvalue` | Get/set upvalue n of closure f |
| `T.checkmemory` | No-op stub (GC consistency check) |
| `T.gsub` | String substitution |
| `T.doonnewstack` | Run code in a new coroutine |
| `T.newstate` | Create independent Lua state |
| `T.closestate` | Close a state created by newstate |
| `T.doremote` | Execute code string in remote state |
| `T.loadlib` | Load standard libraries into remote state |
| `T.totalmem` | Get/set memory limit (OOM simulation) |

Four tests (`api.lua`, `checktable.lua`, `closure.lua`, `code.lua`)
use T extensively. When `T` is nil, guarded sections (`if T then ...
end`) are skipped. All four pass with `RILUA_TEST_LIB=1`.

#### Test Files

| Test File | Area |
|-----------|------|
| `all.lua` | Test runner (chains all tests with dump/undump) |
| `api.lua` | C API interactions (requires T.testC) |
| `attrib.lua` | require/package system, assignments, operators |
| `big.lua` | String overflow, large line counts, table constructs |
| `calls.lua` | Function calls and returns |
| `checktable.lua` | Table invariant checker (utility functions only) |
| `closure.lua` | Closures, upvalues, and coroutines |
| `code.lua` | Code generation, optimizations (uses T.listcode) |
| `constructs.lua` | Syntax, operator priority, language constructs |
| `db.lua` | Debug library |
| `errors.lua` | Error handling |
| `events.lua` | Metatables and metamethods |
| `files.lua` | I/O library |
| `gc.lua` | Garbage collection |
| `literals.lua` | Scanner/lexer and literal parsing |
| `locals.lua` | Local variables |
| `main.lua` | Standalone interpreter (lua.c) options |
| `math.lua` | Math library |
| `nextvar.lua` | Tables, next(), size operator, for loops |
| `pm.lua` | Pattern matching |
| `sort.lua` | table.sort |
| `strings.lua` | String library |
| `vararg.lua` | Vararg functions |
| `verybig.lua` | Very large programs |

#### Current Status

All 23 files pass through the `all.lua` runner. Run individually,
22 of 23 pass: `big.lua` needs the coroutine wrapper that `all.lua`
installs, so it fails on its own in both rilua and PUC-Rio. The
comparison script reports `big.lua` as failing for both interpreters.

Files: api, attrib, big, calls, checktable, closure, code,
constructs, db, errors, events, files, gc, literals, locals, main,
math, nextvar, pm, sort, strings, vararg, verybig.

The `all.lua` runner also passes (see
[What `all.lua` Does](#what-alllua-does) for its additional
requirements beyond individual file execution).

**Compatibility flags**: The PUC-Rio test suite was written with
default compat options enabled (e.g., `LUA_COMPAT_VARARG` enables
the `arg` table in vararg functions). WoW's Lua disables some of
these. Compat options affect some tests. These tests need conditional
handling.

### Layer 5: Behavioral Equivalence Tests

Tests that specifically verify behavioral equivalence with PUC-Rio
Lua 5.1.1. These test edge cases where implementations commonly
diverge:

- Numeric formatting (`tostring(0.1)`, `string.format("%g", 0.1)`)
- Error message wording (programs may match on error strings)
- GC behavior (`collectgarbage` return values)
- Weak table clearing timing
- Finalizer execution order
- String-to-number coercion edge cases
- Integer overflow behavior (all numbers are f64)
- Modulo with negative operands (floor division)
- Concatenation type coercion

These tests use the oracle comparison framework to run each case in
both rilua and PUC-Rio, comparing exact output. They are the last
line of defense before the PUC-Rio test suite.

## Test Workflow

### Test-Driven Development

Implement new features test-first where possible:

1. Write a Lua test script that exercises the feature.
2. Run the test against PUC-Rio Lua 5.1.1 to verify expected
   behavior.
3. Implement the feature in rilua.
4. Run the test and fix until it passes.
5. Run the oracle comparison to verify matching output.
6. Run the full test suite to check for regressions.

You validate every feature against the reference implementation.

### Quality Gate

Every commit must pass:

```bash
cargo fmt -- --check && \
cargo clippy --all-targets -- -D warnings && \
cargo nextest run && \
cargo deny check && \
cargo doc --no-deps
```

This ensures:

1. Consistent formatting
2. No lint warnings
3. All tests pass (unit, integration, oracle, property)
4. Dependency policy holds (no new external crates)
5. Documentation builds without errors

### Coverage Tracking

Measure test coverage with these methods:

1. **Feature coverage** -- which Lua 5.1.1 features are implemented
   and tested (tracked in CHANGELOG.md).
2. **PUC-Rio test suite progress** -- 23 of 23 official test files
   passing through `all.lua` (`scripts/compare.sh` runs files
   individually).
3. **Oracle comparison count** -- number of Lua snippets verified
   against PUC-Rio output.
4. **Code coverage** -- `cargo-tarpaulin` or `llvm-cov` for line
   coverage metrics (informational, not a gate).
