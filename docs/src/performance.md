# Performance

Performance characteristics, benchmarks against PUC-Rio Lua 5.1.1, and
optimization history.

## Goal: PUC-Rio Parity

The target is matching PUC-Rio Lua 5.1.1 (compiled with `-O2`) on the
official test suite. PUC-Rio Lua is written in C and represents the
performance floor for a Lua 5.1 implementation.

### Benchmark Environment

| Property | Value |
|----------|-------|
| CPU | AMD Ryzen 9 9950X 16-Core |
| OS | Fedora Linux 45 (kernel 7.3.8) |
| Rust | Edition 2024, `--release` profile |
| PUC-Rio | Lua 5.1.1, compiled with `gcc -O2 -DLUA_USE_LINUX` |
| Runs | 10 per test, median reported |
| Date | 2026-12-11 |

### Per-Test Results (ms, median of 10 runs)

Tests from the [PUC-Rio test suite](https://lua.org/tests/) run
individually. `main.lua` and `big.lua` are excluded: `main.lua` tests
CLI features via `os.execute` (environment-dependent), and `big.lua`
requires a coroutine wrapper set by `all.lua`.

The timings are wall clock at 1 ms resolution. Tests that finish in
1-2 ms have coarse ratios; treat those as noise. Rerun
`scripts/benchmark-tests.sh` on your own hardware for comparable numbers.

| Test | PUC-Rio | rilua | Ratio |
|------|--------:|------:|------:|
| gc.lua | 47 | 51 | 1.09x |
| db.lua | 10 | 16 | 1.60x |
| calls.lua | 3 | 5 | 1.67x |
| strings.lua | 1 | 1 | 1.00x |
| literals.lua | 1 | 1 | 1.00x |
| attrib.lua | 1 | 2 | 2.00x |
| locals.lua | 2 | 3 | 1.50x |
| constructs.lua | 167 | 360 | 2.16x |
| code.lua | 1 | 1 | 1.00x |
| nextvar.lua | 7 | 17 | 2.43x |
| pm.lua | 6 | 5 | 0.83x |
| api.lua | 1 | 1 | 1.00x |
| events.lua | 1 | 1 | 1.00x |
| vararg.lua | 1 | 1 | 1.00x |
| closure.lua | 2 | 5 | 2.50x |
| errors.lua | 82 | 97 | 1.18x |
| math.lua | 2 | 3 | 1.50x |
| sort.lua | 35 | 60 | 1.71x |
| verybig.lua | 66 | 110 | 1.67x |
| files.lua | 5 | 5 | 1.00x |
| **Sum** | **441** | **745** | **1.69x** |

### Interpretation

rilua is 1.69x slower than PUC-Rio Lua overall. Most tests have small
absolute gaps. Large ratios on 1-2 ms tests (attrib, closure, nextvar)
reflect timing resolution, not a large absolute cost.

Four tests account for about 90 percent of the gap:

- **constructs.lua** (2.16x, +193ms): heavy control-flow constructs,
  deeply nested loops and conditionals. This test stresses the VM
  dispatch loop.
- **verybig.lua** (1.67x, +44ms): large function compilation and
  execution with many locals and upvalues.
- **sort.lua** (1.71x, +25ms): `table.sort` with comparison callbacks.
  Function call overhead per comparison.
- **errors.lua** (1.18x, +15ms): protected calls, error objects, and
  traceback construction.

Tests at or near parity (1.1x or better): `gc.lua`, `strings.lua`,
`literals.lua`, `code.lua`, `pm.lua`, `api.lua`, `events.lua`,
`vararg.lua`, `files.lua`.

### Reproducing

Build both interpreters and run the benchmark script:

```sh
# Build PUC-Rio Lua 5.1.1
cd lua-5.1.1 && make linux && cd ..

# Build rilua
cargo build --release

# Run benchmarks (default: 10 runs per test)
./scripts/benchmark-tests.sh [runs]
```

## Optimization History

Timings in this section are historical, recorded on an earlier host.
They are not comparable to the table above.

Starting from ~15.4s on the full suite, five optimization phases
reduced runtime to ~2.6s (83% total reduction).

### Phase 1: Lexer and Parser (~7% improvement)

- Keyword lookup: `match` dispatch replacing binary search on sorted
  array
- Parser advance: `mem::replace` replacing `Token::clone`
- Lexer: fast-path byte-slice scanning for common characters
- GC traverse: zero-allocation indexed access for tables and closures

### Phase 2: Constant Pool (~68% reduction)

- Hash-based constant pool deduplication replacing O(n) linear scan
- Mirrors PUC-Rio's `addk` approach using `luaH_set` on `fs->h`
- `ConstantKey` enum: `Num(u64)` / `Bool(bool)` / `Str(Vec<u8>)`
- 15.4s -> 4.9s

### Phase 3: GC and VM Inlining (~12% reduction)

- `#[inline]` on hot GC arena and collector methods
- `sweep_partial`: direct assignment replacing `mem::replace` on dead
  path
- `GCSWEEPMAX`: 40 -> 80 to amortize dispatch overhead
- `traverse_thread`: indexed access replacing `Vec` clone allocation
- `CallInfo.is_lua` cache: eliminates arena lookups in traceback
- 4.9s -> 4.3s

### Phase 4: SoA Sweep Layout (~40% reduction)

- Parallel `Vec<u8>` color array (Structure-of-Arrays layout)
- Sweep reads 1 byte per slot instead of loading full `Entry<T>` (~72
  bytes for tables)
- Iterator-based sweep: eliminates per-access bounds checks
- 4.3s -> 2.6s (10-run median)

### Phase 5: String Library Hot Path (2026-09-29)

- `format_with_spec`: byte-indexed spec parsing, removing the per-call
  `String` + `Vec<char>` allocations.
- `MatchState` reuse: one state per search operation with `reset()`
  per iteration instead of a fresh capture vector per start position.
- ASCII fast path for pattern character classes covering all classes
  (`a c d l p s u w x z`). The fast path matches the raw input byte so
  the case-sensitive classes `%l`/`%u` keep C `islower`/`isupper`
  semantics.

Validated by A/B against the unmodified tree on the same machine
(`git stash` build, 5-run median of the full-suite wall clock) plus
criterion baselines:

| Benchmark | Before | After | Delta |
|-----------|-------:|------:|------:|
| Full suite (`bench-puc-rio.sh`) | 1970 ms | 1891 ms | -4.0% |
| `format_loop_1k` | 19.72 µs | 18.34 µs | -7.0% |
| `gsub_string_1k` | 1.84 µs | 1.79 µs | -2.4% |
| `format_basic_1k` | 1.71 µs | 1.68 µs | -2.0% |

Rejected after measurement (reverted):

- Small-string optimization in `LuaString` (inline storage for
  ≤15-byte strings): the larger struct regressed call- and table-heavy
  paths; intern microbenchmark gains did not offset them end to end.
- Positive metamethod cache: the per-table `flags` negative cache
  already covers the absent-metamethod case, and the additional
  per-table state was a net loss on the `call_overhead/meta_*`
  benchmarks.

## Profiling

### Requirements

- Linux with `perf` installed (`linux-tools-common` or equivalent)
- [`cargo-flamegraph`](https://github.com/flamegraph-rs/flamegraph):
  `cargo install flamegraph`

### Generating Flamegraphs

The release profile sets `strip = true`, which removes the symbols that
flamegraphs need. Override it for the profiling run. `cargo flamegraph`
enables debug info automatically:

```sh
# Profile a specific test file
CARGO_PROFILE_RELEASE_STRIP=false cargo flamegraph --bin rilua -- \
  -e "dofile('lua-5.1-tests/constructs.lua')"

# Profile the full test suite
cd lua-5.1-tests
RILUA_TEST_LIB=1 CARGO_PROFILE_RELEASE_STRIP=false \
  cargo flamegraph --bin rilua -- all.lua
```

Flamegraph SVGs are interactive. Open them in a browser to click-zoom
into specific call stacks and search for function names.

Generated flamegraphs go in `flamegraphs/` (gitignored).

### Using `perf` Directly

```sh
CARGO_PROFILE_RELEASE_STRIP=false cargo build --release
perf record -g --call-graph dwarf target/release/rilua lua-5.1-tests/constructs.lua
perf report
```

## Benchmarks

### Criterion Microbenchmarks

`benches/interpreter.rs` contains criterion benchmarks covering:

- **State creation**: empty, base libs, full stdlib
- **Compilation**: minimal, loops, functions, tables
- **VM execution**: arithmetic loops, fibonacci, string concat, tables,
  closures, metatable dispatch
- **GC**: full collect, allocation churn, incremental stepping
- **String interning**: unique strings, dedup hits
- **Table operations**: integer keys, string keys, mixed Lua ops
- **End-to-end**: compile+run, coroutine cycles

Run with:

```sh
cargo bench
```

Results go to `target/criterion/`. Use `--save-baseline` and
`--baseline` flags to compare across changes.

### PUC-Rio Full Suite Benchmark

The primary wall-clock benchmark:

```sh
cargo build --release
./scripts/bench-puc-rio.sh [binary] [runs]
```

Arguments:

- `binary`: path to rilua binary (default: `target/release/rilua`)
- `runs`: number of runs (default: 5)

Output: min, median, and max times. Prints median to stdout.

## Regression Gate

`scripts/perf-gate.sh` compares the current build against the stored
baseline with a configurable threshold (default 5%).

```sh
./scripts/perf-gate.sh [baseline_ms] [threshold_pct]
```

If no arguments are given, reads `.perf-baseline` and uses 5%.

The script:

1. Builds release
2. Runs `bench-puc-rio.sh` with 5 iterations
3. Compares median against `baseline + baseline * threshold / 100`
4. Exits 0 (pass) or 1 (regression detected)

After a confirmed improvement, update the baseline:

```sh
./scripts/bench-puc-rio.sh > .perf-baseline
```

Plain release builds carry code-placement noise of up to ±13% on some
hosts. Read [Code Layout Sensitivity](#code-layout-sensitivity) before
trusting a gate reading.

## Code Layout Sensitivity

With `lto = true` and `codegen-units = 1`, the crate compiles as one LLVM
module. Any change to the module content can shift the machine-code
placement of unrelated hot code. Measured on the full-suite benchmark,
2026-12-16 (Zen 5 host):

- Two independent, semantically neutral changes each moved the suite from
  ~1340 ms to ~1520 ms (+13%): removing two unused `LuaError` enum
  variants, and a stdlib error-helper deduplication.
- Semantic neutrality proof: identical instruction counts (±0.03%),
  identical clock frequency, all correctness gates passing. The entire
  slowdown is lost IPC (4.4 to 3.95).
- Two distinct microarchitectural signatures appeared in `perf` counters:
  - The enum-variant case: front-end bound. Op-cache misses 2.4x, L1I
    misses +29%. The hot code no longer fits the op-cache footprint.
  - The deduplication case: back-end bound. No front-end, data-cache,
    TLB, or branch-counter anomaly. Consistent with register-allocation
    and scheduling differences under LTO.
- Not size-dependent: the slow binaries were +2.8 KB and -1 KB of `.text`
  relative to the fast build.

Consequence: the 5% gate threshold on plain release builds cannot
distinguish semantics from placement luck. Placement alone swings ±13% on
this host.

### PGO Neutralizes the Swing

Profile-guided optimization (stable Rust `-Cprofile-generate` /
`-Cprofile-use`, with `llvm-profdata` from `rustup component add
llvm-tools-preview`) reduces the placement sensitivity and improves on
the plain layout:

| State (all.lua suite) | Wall time |
|-----------------------|-----------|
| HEAD, plain release | 1.32-1.39 s |
| HEAD + PGO | 1.15-1.18 s |

On a held-out workload not used for training (string, gsub, sort,
closure, and float mix), PGO gives ~10% (1.29-1.33 s vs 1.41-1.45 s).
The stdlib error-helper deduplication measured neutral under PGO
(1.15 s suite; 1.29 s held-out).

PGO build placement can still vary with profile content: two profile
generations of the same source measured 1146-1312 ms. The committed
profile pins the gate's reference state. After regenerating it,
re-check the baseline if readings shift.

Workflow:

1. `./scripts/build-pgo.sh` runs the two-stage build: instrumented
   build, three training runs of the suite, profile merge into
   `.pgo/merged.prof`, optimized build.
2. `./scripts/perf-gate.sh` builds with `.pgo/merged.prof` when the
   file exists. Without it, the gate falls back to a plain build and
   warns that readings include placement noise.

The profile is source-state specific. Regenerate it after large code
changes. `-Cprofile-use` falls back to default optimization for
unmatched regions; it warns, it does not fail. The merged profile is
~300 KB and committed.

Training on the benchmark suite is circular for suite numbers; the
held-out check above covers generalization.

## Optimization Priorities

Based on the per-test benchmarks, these areas offer the largest
potential gains, ordered by impact:

### 1. VM Dispatch (constructs.lua: 2.16x, +193ms)

`constructs.lua` is the heaviest test and the largest absolute gap.
It exercises the main `execute()` loop with deeply nested control flow.

Since 2026-12-16 `execute()` is split into 12 per-opcode-group
helpers (`exec_binop`, `exec_data_ops`, ...): the dispatch loop is a
single match that routes to helpers, each returning the new pc.
`Call`, `TailCall`, and `Return` stay inline - they are the loop's
control plane. Measured cost of the split on PGO builds: +0.3%
instructions, ~2-3% cycles, within gate tolerance.

- **Instruction dispatch**: the `match`-based dispatch in `execute()`
  is the hot path. Layout optimization, opcode reordering to improve
  branch prediction, and reducing per-instruction overhead would have
  the highest impact.
- **FORPREP/FORLOOP specialization**: integer-only fast path for
  numeric `for` loops when bounds are integers.

### 2. Table Operations (nextvar.lua: 2.43x, sort.lua: 1.71x)

- **Hash traversal**: `next()` and `pairs()` iteration speed.
  `nextvar.lua` hammers these.
- **Comparison callback overhead**: `sort.lua` calls a Lua comparison
  function per element pair. Reducing function call setup/teardown cost
  would help.

### 3. Compilation (verybig.lua: 1.67x, +44ms)

- **AST allocation**: heap-allocated AST nodes dropped after
  compilation. A pool or arena built from `Vec`-based storage could
  reduce allocation pressure.
- **Constant folding**: limited constant folding during compilation
  could reduce VM work for arithmetic-heavy code.

### 4. Lower-Priority Opportunities

- **String concatenation**: batching consecutive `CONCAT` operations
  to reduce intermediate allocations.
- **Generational GC**: nursery for young objects, tenured for
  survivors. Would reduce per-cycle work for allocation-heavy programs.
- **Hash function**: alternative hash functions could reduce collision
  rates for specific workloads.
