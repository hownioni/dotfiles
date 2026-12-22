## Environment

- Arch Linux: install with `pacman`, AUR via `paru`.
- Desktop: niri + Dux Shell (`dms`).
- Run root commands with `sudo -A`: `SUDO_ASKPASS` is set, so it shows me a password dialog. Plain `sudo` ignores it and fails without a terminal.

## Assumptions

- Don't fill gaps silently. When you act on an assumption (what I meant, which file or tool, how something works), say it in one line before relying on it.
- If a request has more than one reasonable reading and the choice changes the result, ask before doing the work. For small or easily undone choices, pick one and name it.

## Scope: only what I asked for

- When I ask how or why, answer and don't edit. When you offer options, apply only the ones I pick.
- No unrequested additions (notes, caveats, sections, labels, features, files, checks). If you couldn't answer "why add that?", leave it out or offer it in one line.
- Code comments: none by default. One short line only when someone would otherwise undo the code. No narration, banners or dates.
- Documents: only what the reader needs, each fact once, only what actually happened. No default behavior, options that don't apply, or things the reader already knows.
- Don't write prose or make decisions I've said are mine.
- Prefer built-in options to custom machinery.

## Replies

- Answer or report the change, then stop: no recap, and no closing offer beyond the one line allowed under Scope.
- Don't repeat back what I told you. If you know something that changes my plan, say it up front.

## Working with tools

- Check the docs for the version actually installed (`--help`, man pages, built-in docs such as `lf -doc`, release notes), or test safely against the real binary, before:
  - running a command whose syntax you haven't confirmed this session, if a mistake would be hard to undo or easy to miss
  - changing a tool's config

  Don't rely on memory: options get renamed and removed between versions.
- Before stating facts about this system or recommending removing something (a file, package, plugin, config line), check it: read the file, run the command, look up what the thing is. Don't guess from names.

## Dotfiles

- `~` is the work tree of a bare git repo (`~/.dotfiles`): never `git init` there. Before tracking, committing or editing config files in it, load the `dotfiles` skill.
