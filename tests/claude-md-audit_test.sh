#!/bin/bash
# claude-md-audit_test.sh - Tests for the CLAUDE.md audit PostToolUse hook
#
# Usage: ./claude-md-audit_test.sh
#
# The hook must ask Claude to audit a file only when the edited file is
# named exactly CLAUDE.md, and stay silent for every other file.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOOK_SCRIPT="$SCRIPT_DIR/../bundle/.claude/hooks/claude-md-audit.sh"
TEST_PASSED=0
TEST_FAILED=0

pass() {
  echo "  ✓ PASS: $1"
  ((++TEST_PASSED))
}

fail() {
  echo "  ✗ FAIL: $1"
  echo "    $2"
  ((++TEST_FAILED))
}

# Run the hook as Claude Code would: PostToolUse JSON on stdin.
run_hook() {
  local tool="$1"
  local path="$2"
  jq -n --arg tool "$tool" --arg path "$path" \
    '{"hook_event_name": "PostToolUse", "tool_name": $tool, "tool_input": {"file_path": $path}}' |
    "$HOOK_SCRIPT"
}

context_of() {
  echo "$1" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null || true
}

test_edit_of_claude_md_requests_audit() {
  echo "Test: editing a CLAUDE.md asks for an audit of that file"
  local out ctx
  out=$(run_hook Edit /repo/CLAUDE.md)
  ctx=$(context_of "$out")
  if [[ "$ctx" == *"claude-md-improver"* && "$ctx" == *"/repo/CLAUDE.md"* ]]; then
    pass "context names the skill and the edited path"
  else
    fail "context names the skill and the edited path" "Got output: '$out'"
  fi
}

test_audit_request_demands_full_checklist() {
  echo "Test: the audit request requires checking the whole file"
  local out ctx item
  out=$(run_hook Edit /repo/CLAUDE.md)
  ctx=$(context_of "$out")
  for item in "whole file" "every documented command" "every listed path exists" \
    "every existing file" "every claim" "conflicts" \
    "Do not run commands that overwrite"; do
    if [[ "$ctx" == *"$item"* ]]; then
      pass "checklist includes '$item'"
    else
      fail "checklist includes '$item'" "Got context: '$ctx'"
    fi
  done
}

test_write_of_nested_claude_md_requests_audit() {
  echo "Test: writing a nested CLAUDE.md asks for an audit"
  local out ctx
  out=$(run_hook Write /repo/packages/api/CLAUDE.md)
  ctx=$(context_of "$out")
  if [[ "$ctx" == *"/repo/packages/api/CLAUDE.md"* ]]; then
    pass "Write tool on a nested CLAUDE.md is covered"
  else
    fail "Write tool on a nested CLAUDE.md is covered" "Got output: '$out'"
  fi
}

test_other_files_stay_silent() {
  echo "Test: other files produce no output"
  local path out
  for path in /repo/README.md /repo/NOTCLAUDE.md /repo/CLAUDE.md.bak /repo/CLAUDE.md/notes.txt; do
    out=$(run_hook Edit "$path")
    if [ -z "$out" ]; then
      pass "silent for $path"
    else
      fail "silent for $path" "Got output: '$out'"
    fi
  done
}

test_input_without_file_path_is_silent() {
  echo "Test: input without a file_path is ignored"
  local out rc=0
  out=$(echo '{"tool_input": {}}' | "$HOOK_SCRIPT") || rc=$?
  if [ -z "$out" ] && [ "$rc" -eq 0 ]; then
    pass "no output and exit 0"
  else
    fail "no output and exit 0" "rc=$rc output='$out'"
  fi
}

echo ""
echo "Running CLAUDE.md audit hook tests..."
echo "====================================="
echo ""

test_edit_of_claude_md_requests_audit
test_audit_request_demands_full_checklist
test_write_of_nested_claude_md_requests_audit
test_other_files_stay_silent
test_input_without_file_path_is_silent

echo ""
echo "====================================="
echo "Results: $TEST_PASSED passed, $TEST_FAILED failed"
echo ""

if [ "$TEST_FAILED" -gt 0 ]; then
  exit 1
fi
