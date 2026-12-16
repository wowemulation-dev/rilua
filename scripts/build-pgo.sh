#!/bin/bash
# Two-stage profile-guided optimization (PGO) build for rilua.
#
# Stages:
#   1. Instrumented release build (-Cprofile-generate)
#   2. Training runs of the PUC-Rio suite (lua-5.1-tests/all.lua)
#   3. Profile merge into .pgo/merged.prof
#   4. Optimized release build (-Cprofile-use)
#
# Usage:
#   ./scripts/build-pgo.sh
#
# Environment:
#   TRAIN_RUNS  Number of training runs (default: 3)
#
# The profile is source-state specific. Regenerate it after large code
# changes. -Cprofile-use falls back to default optimization for
# unmatched regions; it warns, it does not fail.
#
# Requires: llvm-profdata (rustup component add llvm-tools-preview)
# and the PUC-Rio test suite (see AGENTS.md setup).

set -euo pipefail

cd "$(dirname "$0")/.."

PGO_DIR=".pgo"
PROFILE="$PGO_DIR/merged.prof"
TRAIN_RUNS="${TRAIN_RUNS:-3}"
TESTDIR="lua-5.1-tests"

# Locate llvm-profdata: PATH first, then the active Rust toolchain.
LLVM_PROFDATA=""
if command -v llvm-profdata >/dev/null 2>&1; then
    LLVM_PROFDATA=$(command -v llvm-profdata)
else
    SYSROOT=$(rustc --print sysroot)
    HOST=$(rustc -vV | sed -n 's/^host: //p')
    CANDIDATE="$SYSROOT/lib/rustlib/$HOST/bin/llvm-profdata"
    if [ -x "$CANDIDATE" ]; then
        LLVM_PROFDATA="$CANDIDATE"
    fi
fi
if [ -z "$LLVM_PROFDATA" ]; then
    echo "Error: llvm-profdata not found." >&2
    echo "Install: rustup component add llvm-tools-preview" >&2
    exit 1
fi

if [ ! -f "$TESTDIR/all.lua" ]; then
    echo "Error: test suite not found at $TESTDIR/all.lua" >&2
    echo "See AGENTS.md for the setup script." >&2
    exit 1
fi

mkdir -p "$PGO_DIR"
rm -f "$PGO_DIR"/run-*.profraw
PGO_DIR_ABS="$PWD/$PGO_DIR"

echo "==> Stage 1: instrumented build"
RUSTFLAGS="-Cprofile-generate=$PGO_DIR_ABS" cargo build --release --bin rilua 2>&1 | tail -1

echo "==> Stage 2: training ($TRAIN_RUNS runs of $TESTDIR/all.lua)"
for i in $(seq 1 "$TRAIN_RUNS"); do
    (cd "$TESTDIR" && \
        LLVM_PROFILE_FILE="$PGO_DIR_ABS/run-%p.profraw" \
        RILUA_TEST_LIB=1 ../target/release/rilua all.lua > /dev/null 2>&1)
    echo "    training run $i done"
done

# Fail loudly if training produced no profile data.
shopt -s nullglob
PROFRAW=("$PGO_DIR"/run-*.profraw)
shopt -u nullglob
if [ ${#PROFRAW[@]} -eq 0 ]; then
    echo "Error: no profile data generated in $PGO_DIR" >&2
    exit 1
fi

echo "==> Stage 3: merge profiles"
"$LLVM_PROFDATA" merge -output="$PROFILE" "$PGO_DIR"/run-*.profraw
ls -la "$PROFILE"

echo "==> Stage 4: PGO-optimized build"
RUSTFLAGS="-Cprofile-use=$PGO_DIR_ABS/merged.prof" cargo build --release 2>&1 | tail -1

echo "Done: target/release/rilua is PGO-optimized; profile at $PROFILE"
