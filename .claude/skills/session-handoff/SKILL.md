---
name: session-handoff
description: Use when the user wants to end a session and hand its state to a fresh one ("session handoff", "wrap up session"), or says they are about to `/clear`. Writes a timestamped handoff file to ~/.claude/handoffs/ covering decisions, shipped changes, key files, running state, verification steps, deferrals, and open questions so a fresh agent can continue by reading the file.
---

# Session Handoff

Produce a repeatable end-of-session summary so the user can `/clear` and start a fresh agent without losing continuity. The next agent should be able to pick up by reading the handoff file alone.

The handoff is written to a **file**, not chat. This is the point: chat is wiped by `/clear`, so a chat-only summary dies exactly when it's needed. A file on disk survives the clear, and the next agent resumes by reading it.

This is a **context-handoff artifact**, not a status report. The audience is a future instance of you, not a stakeholder.

## How to produce the summary

1. **Review the full conversation**, not just the last few turns. Handoffs miss things when they only summarize recent context.
2. **Pull state from these sources (in order):**
   - Plan files referenced this session — use the exact path shown when the plan was written or approved; don't guess a directory.
   - Task list state — any in-progress or pending tasks.
   - Background tasks you started with `run_in_background` — record the task ID **and** the command/process it runs, so the next agent can find it with `pgrep -af` even if the task ID is no longer reachable from a fresh session.
   - Files created or modified this session — you know what you touched; don't grep to re-discover.
   - Memory files written or updated (`~/.claude/projects/<project>/memory/`).
   - Unresolved questions — things you asked the user that never got a clear answer, or things the user asked that got deflected.
3. **Do NOT audit the filesystem.** This is synthesis of what happened in THIS session. No `git log`, no broad `Glob` sweeps. If you didn't touch it this session, it doesn't belong here.
4. **Write the summary to a file** (see "Where to write it" below). Do not update memory from this skill.

## Where to write it

The handoff lives in a central directory, timestamped, so it never risks being committed to a project repo and so each handoff is preserved instead of clobbering the last one.

Compute the path and ensure the directory exists. Run:

```bash
mkdir -p ~/.claude/handoffs
echo ~/.claude/handoffs/"$(basename "$PWD" | sed 's/^\./_/')-$(date +%Y-%m-%d-%H%M).md"
```

- **Directory:** `~/.claude/handoffs/` (created if missing).
- **Filename:** `<project>-<YYYY-MM-DD-HHMM>.md`, where `<project>` is the basename of the current working directory. Use the `date` command above to get the timestamp — don't guess it.
- The `sed 's/^\./_/'` replaces a leading dot with an underscore so a session run from a dot-directory (e.g. `~/.claude`) yields `_claude-...md` rather than a hidden file.

Then use the Write tool to write the template below to that absolute path.

### After writing, confirm in chat

The file sits in a central directory, so the next agent will **not** find it on its own — surfacing the path is what makes the handoff usable. Print exactly this, with the real values filled in (no other commentary, no echo of the file's contents):

```
Handoff written: <absolute path>

To resume in a fresh session, run:
  Read <absolute path>

Clear this session, naming it so it's easy to find later:
  /clear <3-6 word descriptive title>
```

The `/clear` line is a chat-only suggestion — it does not go in the file. Derive the title from what the session was actually about (the same framing as the handoff's one-line title), e.g. `/clear session-handoff file output`. The name labels the session being cleared, which makes it findable in `/resume`, complementing the on-disk file.

To find the most recent handoff later: `ls -t ~/.claude/handoffs/ | head`.

## Output template — write exactly this structure into the file, every time

```
# Session Handoff — <one-line title of what this session was about>

## Where it started
<2-3 sentences: what the user asked for, key framing or constraints that emerged>

## Decisions locked + what shipped
- <decision or change> — <why, and where it lives (absolute path if a file)>
- ...

## Key files for next session
- `<absolute path>` — <why the next agent should read this first>
- Plan file: `<path>` (if a plan drove the session)
- Memory files touched: `<paths>` (if any)

## Running state
- Background processes: <task ID + command + how to stop (TaskStop in this session; `pkill -f '<pattern>'` from a fresh one)> — or "none"
- Dev servers / ports: <url + port> — or "none"
- Open worktrees / branches: <paths> — or "none"

## Verification — how to confirm things still work
- `<command>` — <expected outcome>
- ...

## Deferred + open questions
- Deferred: <item> — <why pushed to later>
- Open: <question needing the user's input> — <context>

## Pick up here
<1-2 sentences: the single most likely next action for a fresh agent>
```

## Hard rules

1. **Write to the file, then surface its path in chat.** The handoff is the file; the only thing chat needs is the confirmation block (path, resume command, `/clear` suggestion). Never update memory from this skill.
2. **Never invent state.** If a section has nothing to report, write "none" — do not omit the section. Structure stability is the whole point.
3. **Absolute paths always.** The next agent may have a different working directory, and the handoff file itself lives outside the project.
4. **If a plan file drove the session, name it first** in "Key files" so the next agent reads it before anything else.
5. **Write it like an engineer handing off at end of shift:** paths, commands, task IDs and decisions, in plain sentences.
6. **Background processes are critical.** If you started any `run_in_background` tasks, their IDs and commands must appear in "Running state" with how to stop them — the next agent cannot find them otherwise.

The handoff covers state, not a retrospective, and its only recommendation is the "Pick up here" line: the next agent decides the rest.
