# AGENTS.md

Instructions for any coding agent (Claude Code, Codex, Gemini CLI, Copilot, Cursor...) working
in this repository. Claude Code does not read `AGENTS.md` by itself: create a local, untracked
`CLAUDE.md` holding the single line `@AGENTS.md`.

## What this repository is

A catalogue of plugins and skills following the Agent Skills standard, compatible with Claude
Code and Codex, and usable by any agent that reads `~/.agents/skills/`. Each plugin teaches an
agent to drive a **CLI** with short commands and compact output, to save tokens (no MCP server,
no large content in the context). The CLI is an existing one when possible, otherwise a Rust
tool published in its own repository (for example `zabctl`, github.com/kallioli/zabctl).
This repository holds no compiled code.

- `install.sh` (Linux, macOS) and `install.ps1` (Windows): installer that detects the agents
  and plugs the kit into them (Claude Code catalogue, links in `~/.agents/skills/`). The only
  exception to the Rust rule: code that calls `git` and the agents, with no business logic.
  Tests: `tests/install.test.sh` and `tests/install.test.ps1`.

- Two catalogues, kept identical (same plugins, same paths):
  `.claude-plugin/marketplace.json` (Claude Code, also read by Codex) and
  `.agents/plugins/marketplace.json` (native Codex format, `source: {"source": "local", "path": ...}`).
- Two manifests per plugin, with the same `name`, `version` and `description`:
  `plugins/<domain>/.claude-plugin/plugin.json` (Claude Code) and `plugins/<domain>/plugin.json`
  (Agent Plugins format: `$schema`, `license: MIT`, `repository`). Description in English.
- `plugins/<domain>/skills/<skill>/SKILL.md`: instructions for the agent;
  `tests/scenarios.md`: test scenarios and results; `windows.md`: Windows annex when needed.
- `docs/tools.md`: registry of the CLIs chosen and rejected, with the verified facts per tool.
  It is the reference for CLI behaviour (traps, defaults, exit codes).
- `docs/superpowers/`: design and plan of v1 (principles, architecture choices), kept in
  French as written.

## Rules of the kit (not negotiable)

1. Look for a complete, maintained CLI first; record the search in `docs/tools.md` **before**
   creating the plugin.
2. Any new development is in **Rust**, only when no CLI fits, in its own GitHub repository
   (MIT, cargo-dist releases for Linux, macOS and Windows); the kit keeps only the skill,
   which installs the tool from its releases.
3. Linux and macOS first; Windows through a `windows.md` when behaviour differs.
4. No secret and no instance URL in the repository: credentials come from each CLI's own
   login or from an environment variable named in the skill.

The full procedure for adding a tool is the skill
`plugins/codemode-core/skills/new-tool/SKILL.md`: follow it instead of reinventing it.

## Contract of a SKILL.md

- Body in **English**, under 150 lines. Order: frontmatter, a paragraph giving the intent and
  the core rule, "Before the first call" (presence and configuration check, never install by
  yourself), recipes, "Never" table, errors.
- `description` starts with "Use when" and lists triggers in French **and** English (users
  speak both); it does not summarize the steps.
- Written test-first: 4 to 6 scenarios in `tests/scenarios.md`, played on a fresh subagent
  without the skill (baseline recorded), then with it, until all pass.
- Docs, README and manifests in English. Scenario files written in French before the switch
  stay as they are; new ones are in English.

## Checks before committing

Portable commands (Linux, macOS, Git Bash), with `jq`:

```bash
command -v claude >/dev/null && claude plugin validate .   # when Claude Code is installed
for d in plugins/*/; do diff <(jq -S '{name,version,description}' "$d.claude-plugin/plugin.json") <(jq -S '{name,version,description}' "${d}plugin.json") >/dev/null || echo "manifests differ: $d"; done
diff <(jq -r '.plugins[]|"\(.name) \(.source)"' .claude-plugin/marketplace.json) <(jq -r '.plugins[]|"\(.name) \(.source.path)"' .agents/plugins/marketplace.json)
sh tests/install.test.sh                          # Linux, macOS; Windows: pwsh -File tests/install.test.ps1
wc -l plugins/*/skills/*/SKILL.md                 # each file < 150
LC_ALL=C grep -rlE "$(printf '\342\200\224|\342\200\223')" plugins docs tests .github README.md AGENTS.md install.sh install.ps1   # must print nothing
```

The workflow `.github/workflows/checks.yml` replays these checks on every push and pull
request, along with the installer tests on Linux, macOS and Windows.

A skill that drives a tool of the kit (such as `zabctl`) describes the published version:
change the tool in its repository, publish a release, and only then adapt the skill.

Conventional commit messages, for example `docs: add <cli> to tools registry` then
`feat(<domain>): add <domain> skill`.
