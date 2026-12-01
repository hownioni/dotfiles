#!/usr/bin/env bash
# PreToolUse guard: Claude may not add, remove or change the lines that set
# friction for the user. Only the user edits them, by hand.
#   CLAUDE.md: the "@~/.claude/learning-mode.md" import and "learning-override" lines
#   CORE.md:   the "deadline:" line (creating a brand-new CORE.md is allowed)
# Exit 2 blocks the tool call; stderr is shown to Claude.
# Register for Edit|MultiEdit|Write|Bash|PowerShell with "onFailure": "block"
# (Claude Code v2.1.295+), so a crash blocks instead of letting the call through.

input=$(cat)

# Without jq the checks below can't run. Fail closed, but only for calls that
# touch a guarded file, so a missing jq doesn't block everything else.
if ! command -v jq >/dev/null 2>&1; then
    if grep -qiE 'CLAUDE\.md|CORE\.md' <<<"$input"; then
        echo "Blocked: the learning-lines guard needs jq, which isn't installed. Ask the user to install jq; do not try another way." >&2
        exit 2
    fi
    exit 0
fi

# jq -r with CRs dropped: some Windows jq builds print CRLF.
jqr() { jq -r "$@" | tr -d '\r'; }

tool=$(jqr '.tool_name // empty' <<<"$input")

claude_pat='learning-mode\.md|learning-override'
core_pat='^[[:space:]]*deadline:'

block() {
    echo "Blocked: only the user may change the $1 line in $2. Tell them which file and line to edit by hand; do not try another way." >&2
    exit 2
}

# Print the guarded lines of stdin, sorted, so two texts can be compared.
guarded() { grep -E "$1" | sed 's/[[:space:]]*$//' | sort; }

case "$tool" in
    Bash|PowerShell)
        # Heuristic: the file and the guarded word both appear AND the command
        # can write files. Reading or mentioning them (grep, git commit -m) passes.
        # Matched case-insensitively: PowerShell and Windows paths ignore case.
        cmd=$(jqr '.tool_input.command // empty' <<<"$input")
        writes='(sed|perl|ruby)[[:space:]]+(-[a-zA-Z]*[[:space:]]+)*-[a-zA-Z]*i|>>?[[:space:]]*[^[:space:]&|]*(CLAUDE|CORE)\.md|(^|[^[:alnum:]_-])(tee|mv|cp|rm|truncate|dd|ed|ex|awk|gawk|python3?|py|node|install|del|erase|ren|move|copy|ni|ri|sc|ac)([[:space:]]|$)|(set|add|clear)-content|out-file|(new|move|copy|remove|rename)-item|(write|append)all(text|lines|bytes)'
        grep -qiE "$writes" <<<"$cmd" || exit 0
        if grep -qi 'CLAUDE\.md' <<<"$cmd" && grep -qiE 'learning-mode|learning-override' <<<"$cmd"; then
            block "learning-mode/override" "a CLAUDE.md"
        fi
        if grep -qi 'CORE\.md' <<<"$cmd" && grep -qi 'deadline' <<<"$cmd"; then
            block "deadline:" "CORE.md"
        fi
        exit 0
        ;;
    Edit|MultiEdit|Write) ;;
    *) exit 0 ;;
esac

file=$(jqr '.tool_input.file_path // empty' <<<"$input")
# Windows paths: backslashes and any letter case. (bash 3.2-safe, for macOS.)
name=$(basename -- "${file//\\//}" | tr '[:lower:]' '[:upper:]')
case "$name" in
    CLAUDE.MD) pat=$claude_pat; what="learning-mode/override" ;;
    CORE.MD)   pat=$core_pat;   what="deadline:" ;;
    *) exit 0 ;;
esac

case "$tool" in
    Edit)
        before=$(jqr '.tool_input.old_string // ""' <<<"$input")
        after=$(jqr '.tool_input.new_string // ""' <<<"$input")
        ;;
    MultiEdit)
        before=$(jqr '[.tool_input.edits[]?.old_string] | join("\n")' <<<"$input")
        after=$(jqr '[.tool_input.edits[]?.new_string] | join("\n")' <<<"$input")
        ;;
    Write)
        if [[ ! -e "$file" ]]; then
            # A new CORE.md may be written with the agreed deadline.
            [[ "$what" == "deadline:" ]] && exit 0
            before=""
        else
            before=$(cat -- "$file")
        fi
        after=$(jqr '.tool_input.content // ""' <<<"$input")
        ;;
esac

if [[ "$(guarded "$pat" <<<"$before")" != "$(guarded "$pat" <<<"$after")" ]]; then
    block "$what" "$file"
fi
exit 0
