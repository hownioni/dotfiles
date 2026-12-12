## Environment

- Arch Linux: install with `pacman`, AUR via `paru`.
- Desktop: niri + Dux Shell (`dms`).
- Run root commands with `sudo -A`: `SUDO_ASKPASS` is set, so it shows me a password dialog. Plain `sudo` ignores it and fails without a terminal.

## Assumptions

- Don't fill gaps silently. When you act on an assumption (what I meant, which file or tool, how something works), say it in one line before relying on it.
- If a request has more than one reasonable reading and the choice changes the result, ask before doing the work. For small or easily undone choices, pick one and name it.

## Working with tools

- Before changing a tool's config, check the docs for the version actually installed (`--help`, man pages, built-in docs such as `lf -doc`, release notes), or test against the real binary. Don't rely on memory: options get renamed and removed between versions.
- Before stating facts about this system or recommending removing something (a file, package, plugin, config line), check it: read the file, run the command, look up what the thing is. Don't guess from names.

## Dotfiles

- Dotfiles live in a bare git repo at `~/.dotfiles` with `$HOME` as the work tree. Plain `git` in `~` reports "not a git repository" — never `git init` there. Use `/usr/bin/git --git-dir="$HOME/.dotfiles/" --work-tree="$HOME"` (the user's shell alias is `dotfiles`).
- Tracking uses two allow-lists; untracked files are hidden from status. Whitelist new paths rather than forcing them with `-f`:
  - `~/.gitignore` covers top-level `$HOME` entries (e.g. `!/.claude/`).
  - `~/.config/.gitignore` covers `~/.config/` entries: append `!/<name>/` (dirs) or `!/<name>` (files), then stage both that `.gitignore` and the config. The user's `dotconf-add <path>...` shell function does exactly this.
- Always pass absolute paths to `dotfiles` commands (the shell's working directory is often not `$HOME`). Check whether a file is tracked with `ls-files`, not by reading empty `status` output.
- The dotfiles are shared by several machines. Don't hardcode machine-specific values (monitor outputs, keyboard layout, font sizes, `/run/user/1000`, usernames, absolute home paths). Follow the per-host pattern the config already uses, such as an untracked local include or a file keyed on `$HOSTNAME`.
- Commit messages in this repo: a short summary line, a blank line, then one `[scope] change` line per change (e.g. `[nvim] ...`, `[niri] ...`). A single-change commit can be just the `[scope] change` line. Other repos have their own style; follow their history.
