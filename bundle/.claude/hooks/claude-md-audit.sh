#!/bin/bash
# PostToolUse hook: after an Edit/Write to a CLAUDE.md file, ask Claude to
# audit that file with the claude-md-improver skill.

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')

[ "$(basename "$FILE_PATH")" = "CLAUDE.md" ] || exit 0

CONTEXT="You just changed $FILE_PATH. Once you have finished editing it, verify the changes with the claude-md-management:claude-md-improver skill: audit only this file and report the issues it finds. Do not apply further edits without the user's approval."

jq -n --arg ctx "$CONTEXT" \
  '{"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": $ctx}}'
