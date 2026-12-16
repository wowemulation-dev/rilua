#!/bin/bash
# Quality gate for rilua.
#
# Runs every check CI gates on. The MSRV (1.98) parity steps are
# mandatory: CI lints and documents with rustc 1.98, and newer local
# toolchains can miss lints 1.98 rejects (unused_braces case,
# 2026-12-16). The rustdoc step mirrors the CI Documentation job,
# which builds with RUSTDOCFLAGS=-D warnings.
#
# Requirements:
#   rustup toolchain install 1.98 --component clippy
#
# Usage: ./scripts/quality-gate.sh
# Exit code 0 if everything passes, 1 on the first failure.

set -euo pipefail

MSRV="1.98"

if ! rustup run "$MSRV" cargo --version >/dev/null 2>&1; then
    echo "Error: rustup toolchain $MSRV not found." >&2
    echo "Install it with: rustup toolchain install $MSRV --component clippy" >&2
    exit 1
fi

step() { echo ""; echo "==> $1"; }

step "1/8 formatting (cargo fmt -- --check)"
cargo fmt -- --check

step "2/8 clippy (default features)"
cargo clippy --all-targets -- -D warnings

step "3/8 clippy (send, dynmod features)"
cargo clippy --all-targets --features send,dynmod -- -D warnings

step "4/8 tests (cargo nextest run)"
cargo nextest run

step "5/8 dependency policy (cargo deny check)"
cargo deny check

step "6/8 documentation (RUSTDOCFLAGS=-D warnings)"
RUSTDOCFLAGS="-D warnings" cargo doc --no-deps

step "7/8 MSRV parity: clippy on rustc $MSRV (default + features)"
rustup run "$MSRV" cargo clippy --all-targets -- -D warnings
rustup run "$MSRV" cargo clippy --all-targets --features send,dynmod -- -D warnings

step "8/8 MSRV parity: documentation on rustc $MSRV"
RUSTDOCFLAGS="-D warnings" rustup run "$MSRV" cargo doc --no-deps

echo ""
echo "quality gate: all checks passed"