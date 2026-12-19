# Dotfiles

Dotfiles management tool + kaneshin's personal dotfiles.

## Commands

- `./bin/dotfiles install bundle` - Install dotfiles (symlinks bundle/ files to $HOME)
- `./bin/dotfiles install --dry-run bundle` - Preview installation (symlinks to /tmp/sandbox)
- `./bin/dotfiles install --force bundle` - Overwrite existing files
- `./tests/layout_test.sh` - Run tmux layout script tests
- `./tests/permissions_test.sh` - Run permissions hook tests
- `./tests/claude-md-audit_test.sh` - Run CLAUDE.md audit hook tests
- `for t in tests/*_test.sh; do ./$t || echo "FAILED: $t"; done` - Run all tests

## Architecture

- `bin/dotfiles` - Entry point (symlink to libexec/dotfiles)
- `libexec/` - Subcommands (dotfiles-install, dotfiles-help, dotfiles-version)
- `bundle/` - Dotfiles to install (shell configs, vim, tmux, emacs, claude, etc.)
  - `bundle/.tmux/layout` - tmux layout script (tested by tests/layout_test.sh)
  - `bundle/.claude/hooks/permissions.sh` - Bash PreToolUse permission hook
  - `bundle/.claude/hooks/claude-md-audit.sh` - Edit/Write PostToolUse hook; asks Claude to audit any edited CLAUDE.md with claude-md-improver
  - `bundle/.claude/hooks/notification.sh` - Notification hook; macOS notification on permission prompts
  - `bundle/.claude/hooks/copy-session-id.sh` - SessionEnd hook; copies the session ID to the clipboard on exit
- `tests/` - Bash tests (`./tests/<name>_test.sh`) for the tmux layout script and Claude hooks
  - `tests/layout_test.sh` - Tests for the tmux layout script
  - `tests/permissions_test.sh` - Tests for the permissions hook
  - `tests/claude-md-audit_test.sh` - Tests for the CLAUDE.md audit hook

## Gotchas

- `DOTFILES_ROOT` env var defaults to `~/.dotfiles` if unset.
- All shell scripts must be Bash 3.2 compatible (macOS `/bin/bash`) — no associative arrays, no `&>>`, no `|&`.
- `bundle/.claude/CLAUDE.md` is symlinked to `~/.claude/CLAUDE.md` — it is a **global** file affecting all projects. Do not add project-specific content there.
- `bundle/.claude/` contains Claude Code settings, hooks, and commands — edits to already-linked files are live immediately in all Claude Code usage.
- A new file under `bundle/.claude/hooks/` or `scripts/` is not live until `./bin/dotfiles install bundle` links it, but `settings.json` is already symlinked — reference a new script in `settings.json` only after installing it, or whatever calls it breaks (a hook errors on every matching event; the status line goes blank).
- Run test scripts directly (`./tests/x_test.sh`), never as `bash x` or `sh x` — those are denied by settings.json.
- Installation creates file-level symlinks for directories (not directory-level symlinks), so individual files inside e.g. `.vim/` are symlinked, not the `.vim/` directory itself.
