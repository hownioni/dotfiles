## Environment

- Arch Linux: install with `pacman`, AUR via `paru`.
- Desktop: niri + Dux Shell (`dms`).

## Dotfiles

- Dotfiles live in a bare git repo at `~/.dotfiles` with `$HOME` as the work tree. Plain `git` in `~` reports "not a git repository" — never `git init` there. Use `/usr/bin/git --git-dir="$HOME/.dotfiles/" --work-tree="$HOME"` (the user's shell alias is `dotfiles`).
- Tracking uses two allow-lists; untracked files are hidden from status. Whitelist new paths rather than forcing them with `-f`:
  - `~/.gitignore` covers top-level `$HOME` entries (e.g. `!/.claude/`).
  - `~/.config/.gitignore` covers `~/.config/` entries: append `!/<name>/` (dirs) or `!/<name>` (files), then stage both that `.gitignore` and the config. The user's `dotconf-add <path>...` shell function does exactly this.
- Commit messages in this repo: a short summary line, a blank line, then one `[scope] change` line per change (e.g. `[nvim] ...`, `[niri] ...`). A single-change commit can be just the `[scope] change` line. Other repos have their own style; follow their history.
