#!/bin/bash
# Run the same checks as CI.
#
# Requirements: rustup toolchain 1.98 with clippy, cargo-nextest, and
# cargo-deny. Run "mise install" to install them.

set -euo pipefail

MSRV="1.98"

if ! rustup run "$MSRV" cargo --version >/dev/null 2>&1; then
    echo "Error: rustup toolchain $MSRV not found." >&2
    echo "Install it with: rustup toolchain install $MSRV --component clippy" >&2
    exit 1
fi

if ! command -v cargo-nextest >/dev/null 2>&1; then
    echo "Error: cargo-nextest not found." >&2
    echo "Install it with: mise install" >&2
    exit 1
fi

if ! command -v cargo-deny >/dev/null 2>&1; then
    echo "Error: cargo-deny not found." >&2
    echo "Install it with: mise install" >&2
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