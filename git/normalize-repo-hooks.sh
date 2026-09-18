#!/usr/bin/env bash
#
# normalize-repo-hooks.sh [--apply] [ROOT]
#
# Retires the per-repo hook-chain wiring now that core.hooksPath carries the
# machine-wide guards. For each repo hooks dir and each hook type T:
#
#   * if T dispatches through hook-chain, the repo's OWN hook is recovered from
#     T.50-local or T.legacy (whichever is not itself the chain) and restored to T,
#     so the global dispatcher's single downward delegation reaches it;
#   * the chain, its numbered guards, and any leftover T.legacy / T.50-local move
#     into <hooks>/superseded/ -- a subdirectory, which git never executes.
#
# Nothing is deleted; every move is reversible. Dry run unless --apply.
set -o errexit
set -o nounset
set -o pipefail

APPLY=no
[ "${1:-}" = "--apply" ] && { APPLY=yes; shift; }
ROOT="${1:-$HOME/code}"

is_chain() { [ -e "$1" ] && case "$(readlink -f -- "$1" 2>/dev/null)" in */hook-chain) return 0;; esac; return 1; }
act() { if [ "$APPLY" = yes ]; then "$@"; else printf '    would: %s\n' "$*"; fi; }

moved=0; restored=0; dirs=0
while IFS= read -r repo; do
  gd=$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || continue
  H="$gd/hooks"; [ -d "$H" ] || continue
  # --local, never the effective value: once the global dispatcher is configured,
  # every repo reports a core.hooksPath and an effective read skips them all.
  case "$(git -C "$repo" config --local --get core.hooksPath || true)" in ?*) continue;; esac
  seen_dir=no
  for T in commit-msg pre-commit pre-push post-commit; do
    have=no
    for f in "$H/$T" "$H/$T".*; do [ -e "$f" ] && have=yes; done
    [ "$have" = yes ] || continue
    if [ "$seen_dir" = no ]; then printf '  %s\n' "$H"; seen_dir=yes; dirs=$((dirs+1)); fi

    # recover the repo's own hook if the chain occupies the slot
    if is_chain "$H/$T"; then
      for cand in "$H/$T.50-local" "$H/$T.legacy"; do
        if [ -f "$cand" ] && [ -x "$cand" ] && ! is_chain "$cand"; then
          act mkdir -p "$H/superseded"
          act mv "$H/$T" "$H/superseded/$T.chain-link"
          act mv "$cand" "$H/$T"
          restored=$((restored+1)); break
        fi
      done
    fi
    # retire chain wiring and the now-global guards
    for f in "$H/$T".00-* "$H/$T".01-* "$H/$T.legacy" "$H/$T.50-local" "$H/$T.legacy".*; do
      [ -e "$f" ] || continue
      act mkdir -p "$H/superseded"
      act mv "$f" "$H/superseded/$(basename "$f")"
      moved=$((moved+1))
    done
    if is_chain "$H/$T"; then
      act mkdir -p "$H/superseded"
      act mv "$H/$T" "$H/superseded/$T.chain-link"
      moved=$((moved+1))
    fi
  done
  if [ -f "$H/hook-chain" ]; then
    act mkdir -p "$H/superseded"; act mv "$H/hook-chain" "$H/superseded/hook-chain"; moved=$((moved+1))
  fi
done < <(find "$ROOT" -maxdepth 5 \( -type d \( -name node_modules -o -name target -o -name dist \
          -o -name vendor -o -name .venv -o -name .next -o -name .cache -o -name build \) -prune \) \
          -o \( -type d -name .git -print \) 2>/dev/null | xargs -n1 dirname 2>/dev/null | sort -u)

printf '\n== %s ==\n' "$( [ "$APPLY" = yes ] && echo APPLIED || echo 'DRY RUN (use --apply)')"
printf 'hooks dirs touched : %s\nrepo hooks restored: %s\nfiles superseded   : %s\n' "$dirs" "$restored" "$moved"
