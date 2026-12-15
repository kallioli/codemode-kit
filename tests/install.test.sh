#!/bin/sh
# Tests for install.sh. Run on Linux or macOS: sh tests/install.test.sh
# Agents are replaced by stubs that log their arguments; HOME is a temporary directory.
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
GITDIR=$(dirname "$(command -v git)")
fail=0

check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }

stubs() { # stubs <agent>...: fresh HOME and fake agents
  rm -rf "$T/home" "$T/bin" "$T/calls" "$T/mk" "$T/cdx"; mkdir -p "$T/home" "$T/bin"; : > "$T/calls"
  for a in "$@"; do
    cat > "$T/bin/$a" <<EOF
#!/bin/sh
echo "$a \$*" >> "$T/calls"
case "\$*" in
  "plugin marketplace list") [ -f "$T/mk" ] && echo "codemode-kit" ;;
  "plugin list") [ -f "$T/cdx" ] && echo "jira@codemode-kit" ;;
  "plugin marketplace add "*) touch "$T/mk" ;;
esac
exit 0
EOF
    chmod +x "$T/bin/$a"
  done
}
run() { env -i HOME="$T/home" PATH="$T/bin:$GITDIR:/usr/bin:/bin" CODEMODE_KIT_REPO="$ROOT" \
  sh "$ROOT/install.sh" "$@" > "$T/out" 2>&1; }

K="$T/home/.codemode-kit"; S="$T/home/.agents/skills"

stubs claude codex
run; rc=$?
check "install exits 0" '[ $rc -eq 0 ]'
check "kit cloned" '[ -f "$K/.claude-plugin/marketplace.json" ]'
check "claude marketplace added from the clone" 'grep -qx "claude plugin marketplace add $K" "$T/calls"'
check "claude plugins installed" '[ "$(grep -c "^claude plugin install .*@codemode-kit$" "$T/calls")" -eq "$(ls -d "$K"/plugins/*/ | wc -l)" ]'
check "skills linked for codex" '[ -L "$S/jira" ] && [ "$(readlink "$S/jira")" = "$K/plugins/jira/skills/jira" ]'
check "codex plugin only listed" '! grep "^codex plugin" "$T/calls" | grep -qv "plugin list$"'

run; rc=$?
check "rerun exits 0" '[ $rc -eq 0 ]'
check "rerun updates the marketplace" 'grep -qx "claude plugin marketplace update codemode-kit" "$T/calls"'
check "rerun keeps links" '[ -L "$S/ghostbit" ]'

stubs codex
mkdir -p "$S/github"; echo mine > "$S/github/SKILL.md"
run; rc=$?
check "foreign skill: exits 0" '[ $rc -eq 0 ]'
check "foreign skill kept" '[ ! -L "$S/github" ] && grep -qx mine "$S/github/SKILL.md"'
check "foreign skill reported" 'grep -q "github" "$T/out" && grep -qi "skip" "$T/out"'
check "other skills linked" '[ -L "$S/gitlab" ]'

stubs codex; touch "$T/cdx"
run; rc=$?
check "codex plugins, codex alone: exits 0" '[ $rc -eq 0 ]'
check "codex plugins, codex alone: no links" '[ ! -e "$S" ]'
check "codex plugins, codex alone: reported" 'grep -q "show twice" "$T/out"'

stubs codex gemini; touch "$T/cdx"
run
check "codex plugins, other agents: links kept" '[ -L "$S/jira" ]'
check "codex plugins, other agents: warned" 'grep -q "^Warning: Codex" "$T/out"'

stubs claude
run
check "claude only: no links" '[ ! -e "$S" ]'

stubs claude codex
run --dry-run; rc=$?
check "dry-run exits 0" '[ $rc -eq 0 ]'
check "dry-run changes nothing" '[ ! -e "$K" ] && [ ! -e "$S" ] && ! grep -v "plugin marketplace list$" "$T/calls" | grep -v "plugin list$" | grep -q .'
check "dry-run prints commands" 'grep -q "git clone" "$T/out"'

stubs claude codex
run; mkdir -p "$S/mine"; run --uninstall; rc=$?
check "uninstall exits 0" '[ $rc -eq 0 ]'
check "uninstall removes links" '[ ! -e "$S/jira" ] && [ ! -e "$S/ghostbit" ]'
check "uninstall keeps other skills" '[ -d "$S/mine" ]'
check "uninstall removes claude marketplace" 'grep -qx "claude plugin marketplace remove codemode-kit" "$T/calls"'

run --bogus; rc=$?
check "unknown option fails" '[ $rc -ne 0 ]'

exit $fail
