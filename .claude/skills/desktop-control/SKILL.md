---
name: desktop-control
description: Control the user's Linux desktop from the terminal (niri Wayland compositor + Dux Shell `dms`). Use when taking screenshots, recording the screen, listing/focusing/moving windows, simulating mouse clicks or typing (ydotool, wtype), showing toasts/notifications, toggling do-not-disturb, bar/dock, theme, brightness or audio. Runs as a separate Haiku subagent that cannot see this conversation: pass a self-contained task as the argument (which app or window, what to do, what result to expect).
allowed-tools: Bash(claude-desktop *), Bash(${CLAUDE_SKILL_DIR}/scripts/shot *), Bash(${CLAUDE_SKILL_DIR}/scripts/record *), Bash(niri msg -j windows), Bash(niri msg -j focused-window), Bash(niri msg -j focused-output), Bash(niri msg -j outputs), Bash(dms ipc call toast *), Bash(dms ipc call notifications getDoNotDisturb), Read(~/.cache/claude-shots/**)
context: fork
model: claude-haiku-5-5
background: false
---

## Your task

You run as a forked subagent and cannot see the caller's conversation. This is everything you were asked to do:

$ARGUMENTS

If the task does not say what result to expect, decide what success looks like before acting and state it in the report.

## Report back

End with a short report the caller can check without opening images. Do not paste images.

1. **One numbered line per screenshot you took:** the step, then its absolute path under `~/.cache/claude-shots/`. List every screenshot, not only the last.
2. **Expected vs. observed** for each step that had an expected result: "expected X, saw X" or "expected X, saw Y".
3. **Literal text over interpretation:** copy prompts, error messages and window titles exactly, in backticks, instead of describing them.
4. **Mark doubt:** if something is unclear in a screenshot, say "not sure" and name the screenshot; do not guess.
5. **Anything unexpected:** any dialog, alert or error you saw, even if unrelated to the task.

# Controlling the desktop from the terminal

Verified 2026-11-30 against local `--help` and upstream docs (context7).
Arch Linux, niri 26.04, Dux Shell (`dux-shell` 2.1.2, Quickshell-based, CLI `dms`), ydotool 1.0.4, wf-recorder 0.6.0, wtype 0.4.
This laptop: single display eDP-1, 2560x1600 physical, shown as 1706x1066 logical (scale 1.5).
`shot` and `record` detect niri's focused output (`niri msg -j focused-output`), so they work unchanged on other machines. `shot --output NAME` / `RECORD_OUTPUT=NAME record start` pick another output.
With several outputs, `point` coordinates are global layout coordinates (from the top-left of the whole layout), not per-output. Add the output's logical x/y from `niri msg -j outputs` to a shot's coordinates (untested: only one display here).
All coordinates below are LOGICAL pixels.

Scripts live in `${CLAUDE_SKILL_DIR}/scripts/` (called `S/` below). Always invoke them by this full path, because the pre-approved permission rules match it exactly.
Anything that injects input (`point --click`, `typeto`, `xtype`, raw `ydotool`/`wtype`) is deliberately NOT pre-approved: the user wants to approve each one.

## 1. Start and finish every session with the helper
1. Before mouse/keyboard work: `claude-desktop on` (optionally `on <minutes>`, default 60).
   - Sets flat pointer acceleration, turns off focus-follows-mouse, starts ydotool if needed.
   - Schedules an automatic `off` as a safety net.
2. When finished (also after errors or if the user interrupts): `claude-desktop off`.
   - Restores the user's normal niri behavior and stops ydotool only if `on` started it.
   - Signals the user that Claude is done: it focuses Claude's terminal window again and sends a `dms notify` ("Claude is done with the desktop"). The auto-off timer does the same, and its notification says the timer fired. A second `off` when the helper is already off does nothing visible.
   - `on` remembers the terminal: the most recently focused niri window owned by an ancestor process (kitty owns several windows with one PID, so the PID alone isn't enough). Run `on` while the user is still in Claude's terminal.
   - So don't run `off` in the middle of a multi-step task, because it pulls focus away from the app being driven. Run it once, at the very end.
   - The user may switch windows (e.g. Alt+Tab to the terminal to type) while Claude works. Take a fresh shot before each click, never reuse old coordinates.
3. `claude-desktop status` reports on/off.
- How it works: overrides go in `~/.cache/claude-desktop/niri.kdl` (machine-local state, never in dotfiles; optional include at the end of config.kdl, created by the script). focus-follows-mouse can't be unset from an include in niri 26.04, so the script comments out that line in config.kdl and restores it. niri live-reloads; nothing restarts.
- Script: `~/.local/bin/claude-desktop`. Never leave it on at the end of a turn.
- Screenshots and recording alone don't need the helper.

## 2. Screenshots: `S/shot` (cheap on tokens)
Saves to `~/.cache/claude-shots/` (files older than 24 h are pruned). It prints the path, then `offset=X,Y scale=F size=WxH output=NAME`. It never touches the clipboard and shows no notification.
Map an image pixel back to the screen: `logical = offset + image_px / scale`.
- `S/shot --scale 0.5`: whole-screen overview (854x534). **Start here.**
- `S/shot --region X Y W H`: zoom into an area to read text or find a target.
- `S/shot --around X Y [--size 300]`: small crop, e.g. to check a pointer position.
- `S/shot`: full logical resolution (1706x1066). Use only when small text across the whole screen matters.
- No window mode: `S/shot --window` refuses on purpose. To look at one window, find it in a `--scale 0.5` overview and zoom in with `--region`.
- `--no-cursor` hides the pointer.
Prefer the smallest image that answers the question: a 300x300 crop costs roughly 120 tokens vs about 2,000 for a full screenshot.
Transient UI (toasts, menus, tooltips, bars that show only while hovered) is gone before a separate shot lands. Shoot in the same command as the action that triggers it (`trigger && S/shot ...`), or keep the trigger active (pointer still hovering) while shooting.

## 3. Mouse: `S/point` (needs the helper on)
- `S/point X Y`: moves the pointer and prints a 300x300 crop around it (then Read that image). Confirm the tip sits on the target.
- `S/point X Y --click [left|right|middle] [--double]`: moves and clicks, with no screenshot. Take a `shot` afterwards to see the result.
- Workflow: find the target in a shot → `point X Y` to verify → `point X Y --click`.
- niri is a scrolling layout: focusing a window (`focus-window`, `typeto`) or closing one can scroll other windows to new positions. After any focus change, take a fresh shot before using old coordinates.
- Moves are exactly 1:1 logical px while the helper is on (verified). It refuses to run when the helper is off, because libinput acceleration makes moves nonlinear.
- After the jump, `point` nudges the pointer 1 px and back before clicking. Qt5/XCB apps under xwayland-satellite (Packet Tracer) track a bare jump but ignore the click that follows. With the nudge, clicks landed 14/14 in PT, including right after closing a device window with `niri msg action close-window`; without it, 0/6. Raw `ydotool click` after a raw `mousemove` has the same problem, so go through `point`. A Tk test window got every click even without it (other toolkits untested).
- Click the window you're working in only after focusing it (`niri msg action focus-window --id N`) and taking a fresh shot. Clicking an unfocused window makes niri focus it and scroll it into view, so the window slides away under the pointer and the click misses.
- Checking where X thinks the pointer is: xwayland-satellite places every X window at root (0,0), so X root coordinates don't match screen coordinates. Use `query_pointer().child` (python-xlib, `DISPLAY=:0`) to see which X window is under the pointer.

## 4. Keyboard: `S/typeto` (wtype, or XTEST with `--x11`)
- `S/typeto ID "text"`: focuses niri window ID, confirms it really has focus, then types. It refuses if focus didn't move.
- `S/typeto ID --keys -M ctrl -k s -m ctrl`: raw wtype arguments for key combos (-M press modifier, -k key name, -m release modifier).
- **X11 apps under xwayland-satellite (Packet Tracer): use `--x11`, never plain wtype.** Qt5/XCB there reads keycodes with a US keymap whatever the layout, and wtype's improvised keycodes arrive as other keys: its first character lands as keycode 9 = Escape, which closes PT's Web Browser app (a second one closes the device window). Seen 2026-12-01, solved 2026-12-06.
  - `S/typeto ID --x11 "http://host/a_b?x=1"`: types via XTEST (`S/xtype`) with the keycodes a US keyboard would send, 50 ms per key. Printable ASCII only; it refuses anything else (e.g. `ñ`) before sending a key.
  - `S/typeto ID --x11-keys ctrl+a Return`: combos and named keys (Return, Tab, BackSpace, Escape, Delete, Home, End, arrows, modifiers ctrl/shift/alt/super).
  - XTEST goes to the X window that has focus. Click the text field with `point --click` first (the first click after opening a window or tab often misses: check with a shot), then call typeto with the device window's ID.
  - Verified in PT 2026-12-06: a URL with `: / . _ ? =` came out exact, and Ctrl+A and Return closed nothing. XTEST with the server's own (latam) keymap is wrong for PT: `:`→`>`, `/`→`&`.
  - `S/xtype` sends to whatever has focus and doesn't check which window that is. Don't run it alone; go through typeto.
- Find IDs with `niri msg -j windows` (fields: id, title, app_id, is_focused).
- Never type into the terminal running Claude: the text would land in the prompt.

## 5. Recording: `S/record`
- `S/record start [FILE.mp4] [-- extra wf-recorder args]`: saves the current do-not-disturb state, turns DND on, records the focused output at 30 fps. Default file: `~/Videos/claude-recording-<date>.mp4`.
- `S/record stop`: stops with SIGINT (file finalized), restores DND exactly as before, prints size and duration.
- `S/record status`.
- Before recording, check which windows are visible. A fullscreen terminal hides everything else.
- Always `stop` before ending the turn, even after an error.

## 6. Windows (niri)
- `niri msg -j windows` / `niri msg -j focused-window` / `niri msg -j outputs`: JSON.
- `niri msg action <action>`: focus-window --id N, fullscreen-window, close-window, move-window-*, etc. (`niri msg action --help`).
- `niri msg --print-request action ...` shows the raw JSON; `niri msg raw-request` sends one.
- Ask before closing or moving the user's own windows (browser, chat apps).

## 7. Dux Shell IPC (`dms ipc call <target> <function>`)
- `dms ipc --help` lists every target and function. Useful ones:
  - `toast info "<text>"` (also warn/error): show an on-screen message.
  - `notifications getDoNotDisturb` / `enableDoNotDisturbIndefinitely` / `disableDoNotDisturb` (`record` already handles this).
  - `bar hide` / `bar reveal`, `dock hide` / `dock reveal`.
  - `theme dark` / `theme light`, `night`, `audio`, `brightness`, `mpris`, `inhibit`.
- `dms notify "<summary>" "[body]"` sends a desktop notification (flags follow notify-send).

## Gotchas
- `ffmpeg -f x11grab` does NOT work: xwayland-satellite is rootless, so it captures a black frame.
- `niri msg action screenshot-screen` always copies to the clipboard. Use `S/shot`.
- Raw `dms screenshot` without `--no-clipboard` overwrites the user's clipboard.
- Don't use `dms screenshot window` (or niri's screenshot-window). On niri, dms delegates window capture to niri, which ignores `--no-clipboard` and `--no-notify`. The image becomes the current clipboard and a history entry, and niri shows "Screenshot captured". Nothing is lost (Dux Shell keeps a 100-entry history), but the paste target changes and the oldest entry is evicted. Window shots also give no screen coordinates, so `--region` is better anyway. Verified 2026-11-30 with dbus-monitor.
- Clipboard: `dms clipboard history --json` (id, mimeType, isImage, timestamp, preview). `dms clipboard get <id> --copy` restores any entry, images too; `dms clipboard delete <id>` removes one. Don't print `preview`/contents unless the user asks: it can hold private text.
- Raw wf-recorder without `-y` hangs on an overwrite prompt when the file already exists.
- `niri msg action close-window` on a kitty window that is still running a program opens kitty's confirm prompt instead of closing. For test windows Claude opened itself, kill the PID from `niri msg -j windows` instead (never do this to the user's windows).
