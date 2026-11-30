# Project: [Game Name]

[One line: genre and core idea.] GDScript unless otherwise specified.

Godot [4.x] -- [Forward+ / Mobile / GL Compatibility] renderer -- [Godot / Jolt] Physics.

For deeper architectural rationale, reference: `@docs/architecture-principles.md`

## Running & testing

- Run: `[godot --path . / scene to launch]`
- Tests: `[command, or "none yet"]`
- Visual debugging: when a visual bug is hard to describe, offer to look at it instead of guessing:
  - run the game from the terminal to read its logs;
  - `shot` / `record` from the `desktop-control` skill;
  - Movie Maker frames: `godot --path . --write-movie /tmp/frames/f.png --fixed-fps 60 --quit-after <frames>`, then compare crops;
  - `--debug-collisions` / `--debug-navigation` to draw shapes and paths.
  Game input via `wtype`/`ydotool` is untested with Godot (Wayland vs. Xwayland).

---

## Folder Structure

Organize by **game domain**, not file type. The folder tree should describe what the game does.
The structure below is an example -- actual folders are named after the game's specific domains.

```
res://
├── combat/           # damage, stats, status effects, targeting
├── inventory/        # items, equipment, loot
├── dialogue/         # conversation trees, speakers
├── world/            # maps, environment, spawning
├── characters/       # player, enemies, NPCs (each in a subfolder)
├── ui/               # menus, HUD, popups
├── core/             # autoloads, base classes, shared utilities
└── assets/           # textures, audio, fonts — mirrors above structure
```

Never use engine-centric top-level folders like `scripts/`, `scenes/`, `resources/`, or `nodes/`.
Each domain folder owns its own `.gd` files, `.tscn` scenes, and `.tres` resources.

---

## Architectural Rules

### Scene boundaries

- A scene must never reach into another scene's internal nodes (`$SubNode/Child` is fine inside the owner scene; `get_node("/root/SomeOtherScene/InternalNode")` is forbidden).
- Expose behavior through methods and signals only. Internal node structure is private.

### Communication

- Use **signals** for "something happened" events crossing scene or node boundaries.
- Use **exported variables** (`@export`) to inject dependencies rather than hardcoding node paths.
- Reserve `EventBus` autoload for game-wide broadcast events (e.g. `player_died`, `game_paused`). Don't route everything through it.

### Autoloads (singletons)

Only create an autoload for systems that are genuinely global and stateful across scenes:

- `EventBus` — signal hub for cross-scene events
- `GameState` — persisted data (score, progression, settings)
- `AudioManager` — pooled audio playback

Do **not** autoload something just to avoid passing a reference. Use `@export` instead.

### Composition over inheritance

- Prefer child nodes as components over subclassing. Add behavior by adding a child node.
- Maximum **2 levels** of class inheritance. If you need a 3rd, use composition instead.
- When an entity needs a new behavior (e.g. "can take damage"), add a `HealthComponent` child node — don't subclass the entity.

### Data lives in Resources

- Stats, item definitions, damage formulas, and tunable constants belong in `.tres` Resource files, not hardcoded in scripts.
- Scripts reference Resources via `@export` — this keeps logic and data separated and makes data editable in the Inspector without touching code.

### Module depth (interfaces)

- Each system (combat, inventory, etc.) should expose a **small, clear interface** and hide its implementation.
- Example: `CombatSystem.apply_damage(target: Node, amount: float, type: DamageType)` — callers don't know or care about resistances, shields, VFX, or animation triggers happening inside.
- Do not extract tiny helper nodes just to reduce line count. Meaningful encapsulation > many small files.

### Change cost test

If implementing a change requires editing **3 or more unrelated files**, stop and question the design before proceeding. That's a coupling smell.

---

## GDScript Conventions

- **Naming:** `snake_case` for variables/functions, `PascalCase` for classes/nodes, `ALL_CAPS` for constants.
- **Signals** declared at the top of the file, before variables.
- **No magic numbers.** Every numeric constant gets a named `const` or a Resource field.
- **Function length:** A function should do one thing. If you need a comment to separate "phases" inside a function, split it.
- **Type hints** on new or modified code: `: Type` on variables, `-> Type` on function signatures. Don't retrofit them onto code you aren't otherwise changing.
- **`@onready`** for node references; never assign node references in `_init()`.

---

## What to Do When Uncertain

1. **New system needed?** Start from the domain boundary — what is the minimal public interface? Build that first, fill internals second.
2. **Existing code smells?** Check `@docs/architecture-principles.md` §3 (Coding Practices) for the smell catalog and refactoring moves.
3. **Unsure which architecture pattern fits?** Check `@docs/architecture-principles.md` §4 (Architectures) for the decision table.
4. **Inheritance vs. composition?** Default to composition. Justify inheritance explicitly in a comment if you use it.

## Working style

- Keep it simple inside a system: no speculative features, no abstractions for one-off code. The structural rules above (composition, interfaces, scene boundaries) govern how systems fit together and take precedence.
- Keep explanations short; skip them when the change is obvious.
- Reviews: lead with the bugs and their fixes. Mention anything else important briefly, without expanding scope.
