# Changelog

This file documents all notable changes to this project.

This project uses the [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) format,
and this project adheres to
[Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/).

## [Unreleased]

## [0.1.35](https://github.com/wowemulation-dev/rilua/compare/v0.1.34...v0.1.35) - 2026-12-16

### Fixed

- *(ci)* ship only Apple Silicon macOS binaries
- *(ci)* build both macOS targets in one job
- *(ci)* cross-build macOS arm64 on Intel runner

## [0.1.34](https://github.com/wowemulation-dev/rilua/compare/v0.1.33...v0.1.34) - 2026-12-16

### Fixed

- *(ci)* use native Intel runner for x86_64 macOS
- *(ci)* install release targets and allow tag rebuilds

## [0.1.32](https://github.com/wowemulation-dev/rilua/compare/v0.1.31...v0.1.32) - 2026-12-16

### Fixed

- remove leftover unnecessary braces around the fgets size argument

### Changed

- *(meta)* consolidate the quality gate into `scripts/quality-gate.sh`
  (referenced from AGENTS.md, README.md, testing.md); it adds
  `RUSTDOCFLAGS=-D warnings` and mandatory rustc 1.98 clippy/rustdoc
  parity to match CI

### Fixed

- *(io)* remove leftover unnecessary braces around the `fgets`
  buffer-size argument; rustc 1.98 (MSRV, CI toolchain) rejects them,
  which failed the documentation and quick-checks CI jobs
- *(ci)* name the `mado` package in the git install; upstream v0.4.0
  ships a second binary package, which broke the unqualified install

## [0.1.31](https://github.com/wowemulation-dev/rilua/compare/v0.1.30...v0.1.31) - 2026-12-16

### Changed

- make GcRef unconditionally Send and Sync via a fn-pointer marker
- remove the unused LuaError::ErrorHandler and Io variants
- split the 963-line execute() dispatch loop into group helpers
- remove 111 redundant inline cast-suppression attributes
- deduplicate stdlib error helpers and error literals
- remove dead code from the audit

### Documentation

- document the native_module example
- document every unsafe site with SAFETY comments and expect-reason
- align local quality gate with CI clippy enforcement

### Added

- *(ci)* dependency policy job running `cargo deny check`
- *(ci)* markdown lint job (mado), gated on documentation changes
- *(ci)* run the feature-gated dynmod tests in the test job
  (`--features dynmod`); they previously compiled but never ran
- *(build)* PGO profile workflow: `scripts/build-pgo.sh` generates
  `.pgo/merged.prof`; the performance gate builds with the committed
  profile and warns on plain builds that readings include placement
  noise

### Changed

- *(ci)* align the compatibility workflow with the MSRV toolchain (1.98)
- *(meta)* reframe the crate description around behavioral equivalence
  with PUC-Rio
- *(performance)* re-establish the perf baseline under PGO: 1338 →
  1168 ms
- *(stdlib)* deduplicate error helpers and inline error literals: 32
  duplicated helper fns consolidated into `stdlib/mod.rs` and the
  canonical `runtime_error()` / `RuntimeError::new()` constructors;
  `LUA_T` dump tags and the CLI version banner deduplicated
- *(build)* regenerate the PGO profile for the new source state
- *(unsafe)* replace bare `#[allow(unsafe_code)]` suppressions with
  staleness-checked `#[expect(unsafe_code, reason = ...)]` and add
  `// SAFETY:` justifications at pointer, dereference, transmute, and
  FFI sites; remove suppressions on functions without unsafe code
- *(lint)* remove 111 redundant inline `clippy::cast_*` allow
  attributes; the four lints are already allowed crate-wide in
  `Cargo.toml`. The `cast_lossless` and `trivial_numeric_casts`
  allows not covered by the crate-wide config remain.
- *(vm)* split the 963-line `execute()` dispatch loop into 12
  per-opcode-group helpers; behavior byte-identical (oracle and
  PUC-Rio suite verify)
- *(dynmod)* reject a null `RILUA_MODULE_INFO` symbol instead of
  dereferencing it; `dlsym` can legitimately return null
- *(meta)* ignore agent-local configuration directories (`.pig/`,
  `.claude/`, `.serena/`, `.cursor/`, `.aider*`) in the repository
  `.gitignore`, per AGENTS.md rule 8
- *(gc)* make `GcRef<T>` unconditionally `Send`, `Sync`, `UnwindSafe`,
  and `RefUnwindSafe` for any `T`: the marker is now
  `PhantomData<fn() -> T>`, and the two feature-gated `unsafe impl`s
  are gone. Verified `.text` byte-identical before and after

### Removed

- *(examples)* delete `examples/test_native_module.lua`: nothing
  referenced it, and the `require_native_module_via_cpath` test in
  `tests/dynmod.rs` already covers the same require-and-call path
- *(api)* remove the unused `LuaError::ErrorHandler` and `Io` variants
  with their `Display`, `source()`, and `From<std::io::Error>`
  implementations; no code path constructs them

### Documentation

- *(readme)* correct MSRV badge, unsafe-code scope, and metamethod and
  stdlib counts
- *(agents)* correct the `Val` variant list, flamegraph, and
  dev-dependency notes
- *(api)* rewrite the internal stack model and remove unimplemented
  PUC-Rio sections
- *(features)* correct the empty-statement row and lexer and xpcall
  references
- *(references)* correct PUC-Rio and rilua line counts
- *(comparison)* rebuild the micro-benchmark table from
  `benchmark-results.csv`
- *(testing)* correct the `compare.sh` attribution
- *(performance)* correct the optimization-phase count
- *(wasm)* correct stdlib function counts and MSRV
- *(future-api)* remove conversions that are already implemented
- *(stdlib)* correct the coroutine-library file reference and NaN wording
- *(examples)* document `native_module/` in the examples README:
  build, `require` via `package.cpath`, and the `dynmod` test coverage

### Style

- apply clippy fixes across the crate: `map_or_default`, `assert_ne!`,
  `bit_width`, iterator loops, and `LibcFile` as a `c_void` alias

## [0.1.30](https://github.com/wowemulation-dev/rilua/compare/v0.1.29...v0.1.30) - 2026-12-01

### Performance

- *(error)* return `Cow<str>` from chunkid to avoid allocations

## [0.1.29](https://github.com/wowemulation-dev/rilua/compare/v0.1.28...v0.1.29) - 2026-12-01

### Changed

- *(tooling)* bump MSRV to 1.98 and update linters
  - Update mado from v0.3.2 to v0.4.0
  - Replace abandoned actionlint with the maintained jactionlint fork
  - Update author email

## [0.1.28](https://github.com/wowemulation-dev/rilua/compare/v0.1.27...v0.1.28) - 2026-12-01

### Added

- *(error)* implement `From<String>` for `LuaError`

### Changed

- *(tooling)* replace markdownlint-cli with mado

### Documentation

- *(changelog)* add `From<String>` for `LuaError` entry

### Testing

- *(error)* cover the ok_or_else ergonomic pattern for `From<String>`

### Added

- *(error)* implement `From<String>` for `LuaError`, enabling `.ok_or_else(|| "msg".into())`

### Tooling

- replace markdownlint-cli with mado (Rust, ~60x faster)
  - migrate `.markdownlint.jsonc` → `.mado.toml` configuration
  - migrate `.markdownlintignore` → `exclude` in `.mado.toml`
  - update `.mise.toml` to install via cargo instead of npm

## [0.1.27](https://github.com/wowemulation-dev/rilua/compare/v0.1.26...v0.1.27) - 2026-10-03

### Fixed

- *(vm)* single bounds check for instruction fetch (PUC-Rio match)
- *(platform)* only link ucrt on MSVC, not MinGW
- *(platform)* use 64-bit fseek/ftell/mktime on Windows

### Fmt

- fix indentation on cfg_attr link directives

## [0.1.26](https://github.com/wowemulation-dev/rilua/compare/v0.1.25...v0.1.26) - 2026-10-03

### Fixed

- *(gc)* disable debug hooks during __gc finalizers (PUC-Rio compat)
- *(string)* clamp init to string length in find/match (PUC-Rio compat)
- *(vm)* prefix builtin function errors with caller location (PUC-Rio compat)
- *(debug)* simplify stack level 0 handling to match PUC-Rio
- *(error)* byte-exact port of PUC-Rio's luaO_chunkid for source IDs
- *(parser)* reject '...' outside vararg functions (PUC-Rio compat)
- *(lexer)* reject nested [[...]] at level 0 (PUC-Rio compat)
- *(lexer)* accept unknown escapes as themselves and improve error messages
- *(codegen)* use explicit modulo formula matching PUC-Rio semantics

### Fmt

- apply cargo formatting to PUC-Rio correctness fixes

## [0.1.25](https://github.com/wowemulation-dev/rilua/compare/v0.1.24...v0.1.25) - 2026-10-03

### Performance

- *(string)* optimize pattern matching and format spec parsing (~28% faster)

### Performance

- optimize string library pattern matching — reuse `MatchState` across
  iterations, add ASCII-only fast path for character classes (`%l`, `%u`,
  `%a`, `%d`, `%w`, `%x`, `%c`, `%s`, `%p`) avoiding libc FFI overhead
- optimize `format_with_spec` — parse format specs using byte indices
  instead of allocating a `String`/`Vec<char>` for every call

### Testing

- add string library benchmarks (find, gsub, match, gmatch, format variants)
- add call overhead benchmarks (regular/tail calls, metamethod dispatch, C functions, nesting)
- add regression tests for `%l`/`%u` case sensitivity and `%c`/`%p` character classes

### Performance

- reduce PUC-Rio test suite baseline from 2630ms to 1891ms (~28% improvement)

## [0.1.24](https://github.com/wowemulation-dev/rilua/compare/v0.1.23...v0.1.24) - 2026-08-24

### Testing

- add regression test for issue #46 nil field call misattribution

## [0.1.22](https://github.com/wowemulation-dev/rilua/compare/v0.1.21...v0.1.22) - 2026-08-24

### Added

- *(api)* expose check_/push_/error helpers on LuaState

### Documentation

- update unsafe code descriptions across project docs

### Fixed

- *(ci)* silence unknown lint on MSRV toolchain

### Changelog

- add unreleased entries for compiler, docs, tooling, and fixes

### Compiler

- fix debug line numbers and PUC-Rio ordering

### Examples

- fix import ordering and formatting

### Tooling

- switch from markdownlint-cli2 to markdownlint-cli

### Vm

- fix line continuation in arg_error

### Compiler

- fix debug line numbers to use self.current_line for accurate source positions
- reorder remove_locals before emit_abc(Return) to match PUC-Rio close_func ordering
- remove unused (for step) local variable from numeric for loop
- use self.current_span() in lexer for accurate span info in string tokens

### Documentation

- clarify unsafe code boundaries (confined to libc FFI and dynmod)
- update comparison table with actual unsafe code descriptions
- remove misleading binary compatibility non-goal

### Tooling

- switch from markdownlint-cli2 to markdownlint-cli

### Fixes

- fix import ordering in examples
- fix line continuation in vm/state.rs

## [0.1.21](https://github.com/wowemulation-dev/rilua/compare/v0.1.20...v0.1.21) - 2026-02-27

### Added

- add multi-implementation benchmark script

### Documentation

- add lua-rs (CppCXY) to implementation comparison
- update comparison with measured benchmark data
- add "Why rilua" section to README
- add comparison with PUC-Rio, mlua, and Luau

### Performance

- add #[inline] to table lookup hot paths

## [0.1.20](https://github.com/wowemulation-dev/rilua/compare/v0.1.19...v0.1.20) - 2026-02-25

### Documentation

- add CppCXY/lua-rs reference, replace local paths with GitHub URLs

## [0.1.19](https://github.com/wowemulation-dev/rilua/compare/v0.1.18...v0.1.19) - 2026-02-24

### Documentation

- add WASM demo link to README

## [0.1.18](https://github.com/wowemulation-dev/rilua/compare/v0.1.17...v0.1.18) - 2026-02-24

### Documentation

- update test counts and lockfile to match v0.1.16

## [0.1.17](https://github.com/wowemulation-dev/rilua/compare/v0.1.16...v0.1.17) - 2026-02-23

### Added

- add per-test benchmark script for PUC-Rio vs rilua comparison

### Documentation

- update benchmarks with bench-all.lua results after dead-key fix
- update CHANGELOG with dead-key fix and benchmark additions
- add per-test benchmark results and optimization priorities

### Fixed

- reuse dead hash slots in new_key to prevent chain corruption

### Fixed

- Fix hash chain corruption when inserting keys into tables with GC-swept
  nil-valued entries. After GC sweeps key strings, stale GcRefs caused
  `main_position` to return incorrect buckets, corrupting hash chains via
  Brent's Case A relocation. Globals such as `assert` became nil.
  GC swept key strings between test files.

### Added

- Per-test benchmark script (`scripts/benchmark-tests.sh`) for comparing
  PUC-Rio and rilua performance on each test file individually

### Documentation

- Update per-test benchmark results with bench-all.lua: rilua is 1.75x
  slower individual (1.93x combined runner) vs PUC-Rio
- Add optimization priority analysis and profiling workflow

## [0.1.15](https://github.com/wowemulation-dev/rilua/compare/v0.1.14...v0.1.15) - 2026-02-22

### Documentation

- remove duplicate Trace doc comment in LuaString
- apply KISS and DRY principles across documentation
- restructure docs/ as mdbook with mermaid support
- add WASM documentation and sync with recent changes

### Fixed

- add mdbook-mermaid to PATH in RTD build command
- remove quotes from RTD yaml commands
- use explicit install path for mdbook on Read the Docs

### Changed

- Simplify `.mise.toml`: use `"latest"` versions for all dev tools, remove
  inline task definitions, add profiling tools (flamegraph, inferno) and
  coverage tool (cargo-llvm-cov), organize sections with comments

### Documentation

- Add `docs/wasm.md`: WebAssembly target documentation covering library
  availability, platform stubs, building for browser, and limitations
- Add platform support section to `docs/architecture.md` with target
  matrix and platform abstraction design
- Add platform support section to `README.md`
- Update docs index (`docs/README.md`) with WASM documentation link
- Fix Read the Docs mdbook build (use `--root` for predictable
  install path with asdf-managed Rust)

### Other

- Track `examples/wasm-demo/Cargo.lock` for reproducible builds

## [0.1.14](https://github.com/wowemulation-dev/rilua/compare/v0.1.13...v0.1.14) - 2026-02-21

### Added

- WASM support: compile rilua to `wasm32-unknown-unknown` with pure-Rust
  replacements for all C FFI (strtod, localeconv, strcoll, ctype functions).
  Stdlib I/O and OS functions return errors since there is no filesystem
  in WASM. Loads base, string, table, math, and coroutine libraries.
- Browser-based WASM demo (`examples/wasm-demo/`): single-page HTML UI
  that runs Lua code in the browser via wasm-pack + wasm-bindgen.
  Custom print captures output to a thread-local buffer.

## [0.1.13](https://github.com/wowemulation-dev/rilua/compare/v0.1.12...v0.1.13) - 2026-02-20

### Documentation

- update sponsor link and tailor .editorconfig
- standardize README badges
- add performance documentation and gitignore flamegraphs
- fix stale test counts, loadlib description, and contradictions

## [0.1.12](https://github.com/wowemulation-dev/rilua/compare/v0.1.11...v0.1.12) - 2026-02-20

### Added

- add property-based fuzzing for lexer, parser, compiler, and VM

## [0.1.11](https://github.com/wowemulation-dev/rilua/compare/v0.1.10...v0.1.11) - 2026-02-20

### Fixed

- Use correct MSVC symbol names and link libraries for CRT functions
- Link `legacy_stdio_definitions` for `fprintf`/`fscanf` on MSVC (inline since VS2015)
- Use `_gmtime64_s`/`_localtime64_s` symbol names on MSVC (header wrappers don't exist in ucrtbase.dll)

## [0.1.10](https://github.com/wowemulation-dev/rilua/compare/v0.1.9...v0.1.10) - 2026-02-20

### Fixed

- Link `ucrt` on Windows MSVC for libc FFI symbols (`gmtime_s`, `localtime_s`, `fprintf`, `fscanf`)

## [0.1.9](https://github.com/wowemulation-dev/rilua/compare/v0.1.8...v0.1.9) - 2026-02-20

### Added

- add advanced embedding example with API extensions

## [0.1.7](https://github.com/wowemulation-dev/rilua/compare/v0.1.6...v0.1.7) - 2026-02-20

### Added

- implement package.loadlib with rilua-native module ABI

## [0.1.6](https://github.com/wowemulation-dev/rilua/compare/v0.1.5...v0.1.6) - 2026-02-20

### Added

- `dynmod` feature: native module loading via `package.loadlib`. Modules
  are Rust `cdylib` crates compiled against the same rilua/rustc version.
  ABI validation (magic, version, struct sizes) before calling module code.
  Platform support: Unix (`dlopen`), Windows (`LoadLibraryA`), fallback stub.
  Disabled by default; without the feature, `package.loadlib` returns `"absent"`.
- Example native module (`examples/native_module/`) demonstrating the ABI
- Cross-platform SIGINT handling (Unix via raw `signal()` FFI, Windows
  via `SetConsoleCtrlHandler`). Second Ctrl+C terminates immediately.
  No-op on other platforms (e.g. WASM).
- `set_interrupted()` and `clear_interrupted()` public API for embedders
  to integrate custom interrupt sources
- `examples/run_file.rs` embedding example with `hello.lua` sample script

### Documentation

- add embedding example and examples README

### Changed

- Interrupt flag is unconditional (`AtomicBool` with `Relaxed` ordering,
  no `#[cfg]` gates). Compiles on all targets including wasm32.
- `INTERRUPTED` static is now private; `check_interrupted()` is `pub(crate)`

### Removed

- `libc` crate dependency (replaced with raw `extern "C"` FFI, restoring
  zero external runtime dependencies)

## [0.1.5](https://github.com/wowemulation-dev/rilua/compare/v0.1.4...v0.1.5) - 2026-02-19

### Documentation

- sync documentation with current code state

## [0.1.4](https://github.com/wowemulation-dev/rilua/compare/v0.1.3...v0.1.4) - 2026-02-16

### Performance

- arena sweep cache optimization (phase 4)

## [0.1.3](https://github.com/wowemulation-dev/rilua/compare/v0.1.2...v0.1.3) - 2026-02-16

### Performance

- GC and traceback optimizations (phase 3)
- hash-based constant pool deduplication in compiler

## [0.1.2](https://github.com/wowemulation-dev/rilua/compare/v0.1.1...v0.1.2) - 2026-02-15

### Performance

- phase 1 optimizations for compiler and GC hotspots

## [0.1.1](https://github.com/wowemulation-dev/rilua/compare/v0.1.0...v0.1.1) - 2026-02-15

### Changed

- centralize platform FFI and migrate safe operations to Rust std

### Added

- Cross-platform compilation support for Linux, macOS, and Windows
- Centralized platform abstraction layer (`src/platform.rs`) with
  `#[cfg(target_os)]` dispatch for all libc FFI declarations

### Changed

- Replaced `isatty` FFI with `std::io::IsTerminal` in CLI binary
- Replaced `time(NULL)` FFI with `SystemTime::now()` for current time
- Replaced `errno`/`strerror` FFI with `std::io::Error::last_os_error()`
  in I/O library error reporting (4 sites)
- Replaced `mkstemp`/`tmpnam` FFI with `File::create_new()` and
  `std::env::temp_dir()` for `os.tmpname`
- Moved scattered libc FFI declarations from `io.rs`, `os.rs`, and
  `execute.rs` into `platform.rs`

## [0.1.0] - 2026-02-15

### Added

- Full Lua 5.1.1 compilation pipeline: lexer, parser, AST, code generator
  producing PUC-Rio-compatible bytecode (38 register-based opcodes)
- Register-based VM with instruction dispatch, call stack (CallInfo),
  closures with open/closed upvalue model, tail call optimization
- Arena-based mark-sweep GC with generational indices, incremental
  collection (5-state machine), write barriers, `__gc` finalizers
- Value representation: 9-variant enum (Nil, Boolean, Number, String,
  Table, Function, UserData, Thread, LightUserData)
- String interning with PUC-Rio hash algorithm and cached hash values
- Table implementation: array + hash dual representation, Brent's
  collision resolution, 3-phase resize with optimal array/hash split
- Metatables and metamethods: arithmetic, comparison, concat, len,
  `__index`/`__newindex` (table and function), `__call`, `__eq`,
  `__lt`, `__le`, `__gc`, `__tostring`
- Protected calls: `pcall`, `xpcall` with Result-based error propagation
- Coroutines: create, resume, yield, wrap, status, running
- Standard library (all Lua 5.1.1 functions):
  - Base: 28 functions including print, assert, type, tostring, tonumber,
    pcall, xpcall, error, setmetatable, getmetatable, select, unpack,
    loadstring, loadfile, dofile, load, pairs, ipairs, next, rawget,
    rawset, rawequal, setfenv, getfenv, collectgarbage, newproxy
  - String: 14 functions (len, byte, char, sub, rep, reverse, lower,
    upper, format, find, match, gmatch, gsub, dump) with pattern
    matching engine
  - Table: 9 functions (concat, insert, remove, sort, maxn, getn, setn,
    foreach, foreachi) with PUC-Rio's median-of-three quicksort
  - Math: 28 functions (abs through tanh), math.pi, math.huge constants,
    glibc-compatible LCG random number generator
  - I/O: 11 library functions, 7 file methods, 3 standard handles,
    lines iterator with auto-close, libc FFI for C stdio
  - OS: 11 functions (clock, date, difftime, execute, exit, getenv,
    remove, rename, setlocale, time, tmpname) via libc FFI
  - Debug: 14 functions (getinfo, getlocal, setlocal, getupvalue,
    setupvalue, traceback, getregistry, getmetatable, setmetatable,
    getfenv, setfenv, gethook, sethook, debug)
  - Package: require, module, 4 loaders (preload, Lua file, 2 native module
    loaders via `dynmod` feature), path searching,
    package.loaded/preload/loaders/config/path/cpath
- Userdata infrastructure: typed arena, per-instance metatables,
  `__gc` support, registry metatable helpers
- Public Rust embedding API: `Lua` struct, `IntoLua`/`FromLua` traits,
  `Table`/`Function`/`Thread`/`AnyUserData` handle types, `StdLib`
  bitflags for selective library loading
- CLI interpreter (`rilua`): PUC-Rio `lua.c`-compatible command line
  interface with `-e`, `-l`, `-i`, `-v`, `--` flags, `LUA_INIT` env
  var, `arg` table, REPL with multiline detection
- Bytecode compiler/lister (`riluac`): `-l`/`-l -l`/`-p`/`-v`/`-o`/`-s`
  flags, binary chunk output, multiple file combining
- Bytecode serialization: `string.dump` and binary chunk loading,
  cross-compatible with PUC-Rio (byte-identical output)
- Byte-based source loading (`&[u8]` pipeline) for non-UTF-8 support
- Error message formatting with variable name resolution: `getobjname`,
  `symbexec`, `getfuncname` ported from PUC-Rio's `ldebug.c`. Messages
  include variable kind and name (local, global, field, upvalue, method)
- CLI stack tracebacks on unhandled errors via `call_function_traced`
- `LUA_COMPAT_VARARG`: implicit `arg` table for old-style vararg functions
- `LUA_COMPAT_GFIND`: `string.gfind` as alias for `string.gmatch`
- Architecture documentation in `docs/` (9 documents covering architecture,
  API, features, stdlib, testing, future API, references, use cases)
- T test module (`RILUA_TEST_LIB=1`): 25 functions for PUC-Rio test
  suite compatibility. Includes T.testC mini-interpreter (28 C API
  commands), remote state management (newstate/closestate/doremote),
  userdata reference tracking (ref/unref/getref), upvalue access,
  OOM memory limit simulation (totalmem), and string substitution (gsub)
- 1304 tests: 596 unit + 431 integration + 277 oracle comparison
- PUC-Rio test suite: 23/23 pass via `all.lua` runner

### Changed

- Complete rewrite from scratch. Previous implementation (based on
  lua-in-rust) replaced with new architecture:
  - AST-based pipeline (was: single-pass bytecode emission)
  - Register-based VM with PUC-Rio opcodes (was: stack-based custom opcodes)
  - Arena GC with generational indices (was: raw-pointer mark-sweep)
  - Trait-based API (was: stack-based C API mirror)

### Fixed

- Or-shortcircuit in EQ operand causing infinite loop
- Parser accepting bare names as statements
- Vararg table constructor capturing only first argument
- Mixed named params + varargs register misassignment
- Closure + for-loop break not closing upvalues
- Table constructor named field constant index overflow (9-bit truncation)
- `load(func_reader)` hang with infinite readers (added size limit)
- Non-ASCII bytes in pattern matching bracket classes
- `%z` character class not matching null bytes
- `gsub` `%n` replacement with position captures
- `%b` balanced match off-by-one
- Backref `%1` matching pointer offset
- `gsub` table replacement not invoking `__index` metamethods
- `debug.getinfo` activelines not populated
- `lastlinedefined` always 0 in function prototypes
- Shebang line handling in source files
- String coercion in stdlib functions
- While-true-if-break compiler bug: `compile_while` used `patch_jump`
  (single instruction) instead of `patch_list` (linked list walk) for
  the loop-back JMP, causing false-branch JMPs from conditions inside
  `while true` bodies to self-loop instead of jumping to the loop top.
  Unblocked math.lua and nextvar.lua in PUC-Rio test suite.
- Parenthesized call/vararg not truncating to single value: `(f())`
  returned all values instead of 1. Added `Expr::Paren` AST variant so
  codegen calls `discharge_vars`/`set_one_ret`, matching PUC-Rio's
  `prefixexp` -> `luaK_dischargevars` -> `luaK_setoneret` chain.
  Also fixes `(f())` as statement correctly being a syntax error.
- GC finalization order: userdata finalized in wrong order (oldest-first
  instead of newest-first). Added `alloc_seq` counter to track allocation
  order, sort `to_finalize` list to match PUC-Rio's LIFO semantics.
- GC traverse_table marking nil-valued hash keys: kept dead objects alive
  by marking keys of nil-valued entries. Now skips nil-valued entries,
  matching PUC-Rio's `removeentry` behavior.
- `lua_equal` returning true for out-of-range stack indices: PUC-Rio
  returns 0 for invalid indices (`luaO_nilobject`). Added validity checks.
- xpcall error handler collected by GC: handler closure stored only in
  Rust local was invisible to GC mark phase. Now stored on Lua stack.
- `call_gc_finalizer` not restoring state on `__gc` error: ci/base/top
  left in bad state after finalizer error. Added save/restore.
- `package.loaded` not set by library openers in remote states: caused
  `require("_G")` to fail. Added `set_package_loaded` helper.
- Table resize memory not tracked in `total_bytes`: OOM simulation
  (T.totalmem) couldn't detect table growth. Added memory delta tracking
  in `table_set` and `vm_settable`.
