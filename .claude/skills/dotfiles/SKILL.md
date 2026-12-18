---
name: dotfiles
description: Use before any git operation in the home dotfiles repo, or before tracking, committing or editing config files there (~/.config, ~/.bashrc, ~/.claude, other dotfiles), whatever the session's working directory.
---

- Bare repo at `~/.dotfiles`, work tree `$HOME`. Use `/usr/bin/git --git-dir="$HOME/.dotfiles/" --work-tree="$HOME"` (the user's alias is `dotfiles`). Always pass absolute paths. Check tracking with `ls-files`, not empty `status` output.
- Two allow-lists; untracked files are hidden from status. Whitelist new paths, never force with `-f`:
  - `~/.gitignore` covers top-level `$HOME` entries (e.g. `!/.claude/`).
  - `~/.config/.gitignore` covers `~/.config/` entries: append `!/<name>/` or `!/<name>`, then stage that `.gitignore` too. `dotconf-add <path>...` does this.
- Shared by several machines: no machine-specific values (outputs, layouts, font sizes, `/run/user/1000`, usernames, home paths). Follow the per-host pattern the config already uses.
- Commit messages: a summary line, a blank line, then one `[scope] change` line per change (`[nvim] ...`). A single change can be just the `[scope]` line.
