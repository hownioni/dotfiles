#!/usr/bin/env bash
# PreToolUse guard: Claude may not add, remove or change the lines that set
# friction for the user. Only the user edits them, by hand.
#   CLAUDE.md: the "@~/.claude/learning-mode.md" import and "learning-override" lines
#   CORE.md:   the "deadline:" line (creating a brand-new CORE.md is allowed)
# Exit 2 blocks the tool call; stderr is shown to Claude.

input=$(cat)
tool=$(jq -r '.tool_name // empty' <<<"$input")

claude_pat='learning-mode\.md|learning-override'
core_pat='^[[:space:]]*deadline:'

block() {
    echo "Blocked: only the user may change the $1 line in $2. Tell them which file and line to edit by hand; do not try another way." >&2
    exit 2
}

# Print the guarded lines of stdin, sorted, so two texts can be compared.
guarded() { grep -E "$1" | sed 's/[[:space:]]*$//' | sort; }

case "$tool" in
    Bash)
        # Heuristic: the file and the guarded word both appear AND the command
        # can write files. Reading or mentioning them (grep, git commit -m) passes.
        cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
        writes='(sed|perl|ruby)[[:space:]]+(-[a-zA-Z]*[[:space:]]+)*-[a-zA-Z]*i|>>?[[:space:]]*[^[:space:]&|]*(CLAUDE|CORE)\.md|(^|[^[:alnum:]_-])(tee|mv|cp|rm|truncate|dd|ed|ex|awk|gawk|python3?|node|install)([[:space:]]|$)'
        grep -qE "$writes" <<<"$cmd" || exit 0
        if grep -q 'CLAUDE\.md' <<<"$cmd" && grep -qE 'learning-mode|learning-override' <<<"$cmd"; then
            block "learning-mode/override" "a CLAUDE.md"
        fi
        if grep -q 'CORE\.md' <<<"$cmd" && grep -q 'deadline' <<<"$cmd"; then
            block "deadline:" "CORE.md"
        fi
        exit 0
        ;;
    Edit|MultiEdit|Write) ;;
    *) exit 0 ;;
esac

file=$(jq -r '.tool_input.file_path // empty' <<<"$input")
case "$(basename -- "$file")" in
    CLAUDE.md) pat=$claude_pat; what="learning-mode/override" ;;
    CORE.md)   pat=$core_pat;   what="deadline:" ;;
    *) exit 0 ;;
esac

case "$tool" in
    Edit)
        before=$(jq -r '.tool_input.old_string // ""' <<<"$input")
        after=$(jq -r '.tool_input.new_string // ""' <<<"$input")
        ;;
    MultiEdit)
        before=$(jq -r '[.tool_input.edits[]?.old_string] | join("\n")' <<<"$input")
        after=$(jq -r '[.tool_input.edits[]?.new_string] | join("\n")' <<<"$input")
        ;;
    Write)
        if [[ ! -e "$file" ]]; then
            # A new CORE.md may be written with the agreed deadline.
            [[ "$what" == "deadline:" ]] && exit 0
            before=""
        else
            before=$(cat -- "$file")
        fi
        after=$(jq -r '.tool_input.content // ""' <<<"$input")
        ;;
esac

if [[ "$(guarded "$pat" <<<"$before")" != "$(guarded "$pat" <<<"$after")" ]]; then
    block "$what" "$file"
fi
exit 0
