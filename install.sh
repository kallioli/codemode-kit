#!/bin/sh
# codemode-kit installer for Linux and macOS.
#   curl -fsSL <raw url>/install.sh | sh
#   curl -fsSL <raw url>/install.sh | sh -s -- --dry-run | --uninstall
# Clones (or updates) the kit, then wires it into every agent found on this machine:
#   Claude Code: plugin marketplace from the local clone, all plugins installed;
#   other agents (Codex, Gemini CLI, Copilot CLI, OpenCode...): symlinks in ~/.agents/skills.
# Rerun it to update. Only touches the clone, its own symlinks and the Claude marketplace.
set -eu

REPO="${CODEMODE_KIT_REPO:-https://github.com/kallioli/codemode-kit.git}"
DIR="${CODEMODE_KIT_DIR:-$HOME/.codemode-kit}"
SKILLS="${CODEMODE_KIT_SKILLS_DIR:-$HOME/.agents/skills}"
NAME=codemode-kit
LINK_AGENTS="codex gemini copilot opencode cursor-agent amp goose qwen"

MODE=install
case "${1:-}" in
  "") ;;
  --dry-run) MODE=dry ;;
  --uninstall) MODE=uninstall ;;
  -h|--help) sed -n '2,8p' "$0" 2>/dev/null || true; exit 0 ;;
  *) echo "unknown option: $1 (use --dry-run or --uninstall)" >&2; exit 2 ;;
esac

say() { printf '%s\n' "$*"; }
run() { if [ "$MODE" = dry ]; then say "+ $*"; else "$@"; fi; }
has() { command -v "$1" >/dev/null 2>&1; }
ours() { [ -L "$1" ] && case "$(readlink "$1")" in "$DIR"/*) true ;; *) false ;; esac; }

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) say "Windows detected: use install.ps1 instead." >&2; exit 1 ;;
esac

claude_found=no; has claude && claude_found=yes
others=""
for a in $LINK_AGENTS; do has "$a" && others="$others $a"; done
say "Agents found: $([ $claude_found = yes ] && printf 'claude ')${others:- (none besides claude)}"

if [ "$MODE" = uninstall ]; then
  if [ -d "$SKILLS" ]; then
    for l in "$SKILLS"/*; do ours "$l" && rm "$l" && say "removed $l"; done
  fi
  if [ $claude_found = yes ] && claude plugin marketplace list 2>/dev/null | grep -q "$NAME"; then
    for p in "$DIR"/plugins/*/; do p=$(basename "$p"); claude plugin uninstall "$p@$NAME" >/dev/null 2>&1 || true; done
    claude plugin marketplace remove "$NAME"
  fi
  say "Done. The clone is kept: rm -rf '$DIR' to delete it."
  exit 0
fi

has git || { say "git is required." >&2; exit 1; }
if [ -d "$DIR/.git" ]; then
  run git -C "$DIR" pull --ff-only -q
else
  run git clone -q "$REPO" "$DIR"
fi

# Codex reads $SKILLS too: with its own codemode-kit plugins, each skill would show twice.
codex_dup=no
case " $others " in
  *" codex "*) if codex plugin list 2>/dev/null | grep -q "$NAME"; then codex_dup=yes; fi ;;
esac

plugins() { if [ -d "$DIR/plugins" ]; then for p in "$DIR"/plugins/*/; do basename "$p"; done; fi; }

if [ $claude_found = yes ]; then
  if claude plugin marketplace list 2>/dev/null | grep -q "$NAME"; then
    run claude plugin marketplace update "$NAME"
  else
    run claude plugin marketplace add "$DIR"
  fi
  for p in $(plugins); do run claude plugin install "$p@$NAME"; done
fi

if [ $codex_dup = yes ] && [ "$others" = " codex" ]; then
  say "Codex already has the $NAME plugins: no links in $SKILLS (each skill would show twice)."
elif [ -n "$others" ] || [ $claude_found = no ]; then
  run mkdir -p "$SKILLS"
  for s in "$DIR"/plugins/*/skills/*/; do
    [ -d "$s" ] || continue
    s=${s%/}; n=$(basename "$s"); t="$SKILLS/$n"
    if [ -e "$t" ] || [ -L "$t" ]; then
      ours "$t" || { say "skip $n: $t exists and is not from $NAME"; continue; }
    fi
    run ln -sfn "$s" "$t"
  done
  say "Skills linked in $SKILLS"
  if [ $codex_dup = yes ]; then
    say "Warning: Codex already has the $NAME plugins and reads $SKILLS too, each skill shows twice in Codex: remove its $NAME plugins."
  fi
fi

if [ "$MODE" = dry ]; then
  [ -d "$DIR/plugins" ] || say "(plugins and skills are listed once the clone exists)"
  say "Dry run: nothing changed."
fi
say "Done. Rerun this installer to update."
