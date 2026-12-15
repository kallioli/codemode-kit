---
name: new-tool
description: Use when adding a new tool, integration, service or skill to the codemode-kit repository, or when a recurring task needs CLI tooling (Jira, GitLab, monitoring, cloud, any API). Triggers (FR/EN) ajouter un outil, nouvelle skill, intégrer un service, outiller, add a tool, new skill, integrate.
---

# Adding a tool to codemode-kit

The kit gives agents **existing CLIs plus short skills**, so they spend few tokens. New code
is the last resort.

## Rules

1. **Search before you build.** Official CLI first, then a maintained community CLI.
2. **New code is Rust only**, only when no CLI covers the need, in its own repository.
3. **Linux and macOS first.** Windows gets a `windows.md` annex when it differs.
4. **No secrets, no instance URLs** in the repo. Credentials come from the CLI's own login
   or an environment variable named in the skill.
5. **Generic content only**: no internal host names, project or ticket keys, people, IP
   addresses or network details from the instance you tested on. Use `example.com`, `OPS-123`,
   `web01`; keep only technical facts (product versions, behaviors, measured sizes).

## Steps

**1. Search.** For each candidate, check: covers the need, maintained (release in the last
year), compact output (`--json`, `--plain`, `--quiet`, field selection), non-interactive
auth (env var or token login), installable on Linux and macOS.

**2. Record the result in `docs/tools.md`, before creating any other file.** One row:

```
| <need> | `<cli>` (<package> <version>, officiel|communautaire) | <install command> | <rejected tool> (<reason>) ; ... | <YYYY-MM-DD> |
```

Add a `### <cli>` note under "Notes par outil" with the verified facts that matter to an
agent: defaults that surprise (no expiry, no limit), what leaks secrets, exit codes.

**3a. A CLI fits: create the plugin.**

```
plugins/<domain>/.claude-plugin/plugin.json      name, version "0.1.0", description (FR), author
plugins/<domain>/plugin.json                     same name/version/description, plus "$schema":
                                                 "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json",
                                                 "license": "MIT", "repository"
plugins/<domain>/skills/<domain>/SKILL.md
plugins/<domain>/skills/<domain>/tests/scenarios.md
```

Then add the plugin to **both** catalogues: `.claude-plugin/marketplace.json`
(`source: "./plugins/<domain>"`) and `.agents/plugins/marketplace.json`
(`source: {"source": "local", "path": "./plugins/<domain>"}`, `policy.installation: "AVAILABLE"`).

**3b. No CLI fits: stop and tell the user** which candidates failed and why. Once they agree,
build the tool in Rust in its **own GitHub repository** (MIT, `cargo-dist` releases for Linux,
macOS and Windows with shell and PowerShell installers), not in this kit. Record it in
`docs/tools.md` with its repository; the skill installs it from the releases and drives it
exactly as in 3a. Example: `zabctl` (github.com/kallioli/zabctl).

**4. Write the skill test-first.** In `tests/scenarios.md`, list 4 to 6 requests a user would
make, with the expected commands. Run them on a fresh subagent without the skill and record
what goes wrong; write the skill; run them again until they all pass.

## SKILL.md contract

Body in English, under 150 lines, in this order:

1. Frontmatter: `name: <domain>`; `description` starting with "Use when", listing triggers
   in French and English, never summarizing the steps.
2. One paragraph: what the tool is, the core rule (often: secrets never enter the context).
   Agent-neutral wording: the skill must work in any agent; name one only as an example
   ("a command the user runs in their own terminal, `!` in Claude Code").
3. **Before the first call**: presence check (`command -v`) and config check; if missing,
   give the install command and stop, never install.
4. **Recipes**: one fenced command per user need, with the flags that minimize output
   (limits, field selection, quiet mode). Writes (comment, transition, delete) only on an
   explicit user request.
5. **Never** table: the traps found in step 2.
6. **Errors**: exit codes and what to tell the user.

## Before committing

Run the portable checks listed in `AGENTS.md` (manifests and catalogues in sync, size, no
long dashes), and `claude plugin validate .` when Claude Code is installed.

Commit under the user's git identity only, no assistant trailer:
`docs: add <cli> to tools registry`, then `feat(<domain>): add <domain> skill`.
