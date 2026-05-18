# shellcheck shell=sh
# =============================================================================
# 20-rust.sh - Rust (cargo) and Foundry toolchains
# =============================================================================
#
# Foundry is appended (not prepended) so it doesn't shadow system tools
# named `cast`, `forge`, etc.
# =============================================================================

# shellcheck disable=SC1091  # rustup-managed file, not part of repo
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# Shared build cache for all cargo invocations across all crates /
# repos on this machine. Reuses compiled artifacts of shared deps
# (serde, tokio, etc.) across crates instead of duplicating per-crate
# target/ trees. Trades a small file-lock cost on parallel cross-crate
# builds for substantial disk savings + warmer incremental builds.
# XDG-conformant location; does not collide with $CARGO_HOME contents.
export CARGO_TARGET_DIR="$HOME/.cache/cargo-target"
[ -d "$CARGO_TARGET_DIR" ] || mkdir -p "$CARGO_TARGET_DIR"

for _foundry in "$HOME/.foundry/bin" "/usr/local/foundry/bin"; do
    if [ -d "$_foundry" ]; then
        PATH="$PATH:$_foundry"
        break
    fi
done
unset _foundry
