# Machine-wide git hooks

One dispatcher, reached by git through `core.hooksPath`, runs a declared set of guards and then the repo's own hook (pre-commit, husky, a hand-written hook), so repo hooks keep working.

| Hook | Guard | What it does |
| --- | --- | --- |
| `commit-msg` | `guards/commit-msg.session-link` | Rejects a commit message containing `Claude-Session:` or a `claude.ai/code/session_` URL. These link a private agent conversation into git history. |
| `pre-push` | `guards/pre-push.session-link` | Scans every outgoing commit message for the same pattern and refuses the push. Catches `--no-verify` commits, amends and cherry-picks. |
| `pre-commit` | `guards/pre-commit.gpg` | Stops a signed commit from hanging in a non-interactive shell when the GPG key is locked. |

## Install

Works on Linux and stock macOS (bash 3.2, BSD userland). Needs git 2.31 or later.

```sh
git clone https://github.com/corygabrielsen/dotfiles ~/dotfiles
ln -s ~/dotfiles/git/githooks ~/.githooks
git config --global core.hooksPath ~/.githooks
```

Copying the `githooks` directory to `~/.githooks` works too; keep the three symlinks (`commit-msg`, `pre-commit`, `pre-push` -> `dispatch`) and the executable bits.

A repo with its own local `core.hooksPath` (husky sets one) bypasses the global path. Find those with `git config --local --get core.hooksPath` inside the repo.

## Check it works

```sh
cd "$(mktemp -d)" && git init -q . && git commit --allow-empty -m "test" -m "Claude-Session: x"
```

The commit must be refused. A clean message must go through.

## Behaviour

- A declared guard that is missing or not executable fails the hook. "No guard ran" and "every guard passed" are never the same result.
- `GIT_CLAUDE_SESSION_GUARD=strip git commit ...` removes the line instead of rejecting.
- To add a guard, put an executable at `guards/<hook-type>.<id>` and add `<id>` to that hook type's list in `dispatch`.
