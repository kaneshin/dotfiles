#!/bin/bash
# PostToolUse hook: after an Edit/Write to a CLAUDE.md file, ask Claude to
# audit that file with the claude-md-improver skill.

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')

[ "$(basename "$FILE_PATH")" = "CLAUDE.md" ] || exit 0

CONTEXT="You just changed $FILE_PATH. Once you have finished editing it, verify the changes with the claude-md-management:claude-md-improver skill: audit only this file and report the issues it finds. Do not apply further edits without the user's approval.

Audit the whole file, not only the lines you changed, and complete every check before reporting:
1. Run every documented command that is safe to run and report its result. Do not run commands that overwrite, install, deploy, or push; use their dry-run form if one is documented, and otherwise list them as not run.
2. Check that every listed path exists, and that every existing file of the kinds the file lists is listed.
3. Check every claim about behavior (X happens when Y) against the code or config.
4. Check every rule for conflicts with the file's other rules and with the settings it refers to.
If these checks find nothing to fix, say so instead of reporting cosmetic issues."

jq -n --arg ctx "$CONTEXT" \
  '{"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": $ctx}}'
