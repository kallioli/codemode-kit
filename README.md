<p align="center"><img src="docs/assets/logo.svg" width="120" alt="codemode-kit logo"></p>

<h1 align="center">codemode-kit</h1>

<p align="center">
  <b>Skills that teach your coding agent to drive command-line tools.</b><br>
  Short commands, compact output, fewer tokens spent.
</p>

<p align="center">
  <a href="https://github.com/kallioli/codemode-kit/actions/workflows/checks.yml"><img src="https://github.com/kallioli/codemode-kit/actions/workflows/checks.yml/badge.svg" alt="Checks"></a>
  <a href="https://github.com/kallioli/codemode-kit/releases/latest"><img src="https://img.shields.io/github/v/release/kallioli/codemode-kit" alt="Latest release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
  <a href="https://agentskills.io"><img src="https://img.shields.io/badge/standard-Agent%20Skills-8A2BE2" alt="Agent Skills standard"></a>
</p>

```bash
curl -fsSL https://raw.githubusercontent.com/kallioli/codemode-kit/main/install.sh | sh
```

## Why

A coding agent that queries Jira, GitLab or Zabbix through an MCP server or the raw API gets
complete JSON answers: it pays in tokens for thousands of fields it never reads. Good CLIs
already exist. What the agent lacks is knowing which one to call, with which options, and
which traps to avoid. That is what each skill of the kit provides.

A few measurements taken while writing the skills (details in [`docs/tools.md`](docs/tools.md)):

| Request | Raw output | With the skill |
|---|---|---|
| Three GitLab merge requests | 8.9 KB of JSON | 250 bytes |
| Logs of three failed GitHub Actions jobs | 81 KB | 18 lines, with the cause |
| One commented Jira issue | 9.8 KB | 1.9 KB |
| Thirty Jira issues | several KB per issue as JSON | 2 KB in total |

## What a skill does

- **It picks the tool**: an official or maintained CLI when one exists, otherwise a Rust tool
  written for the kit and published separately ([`zabctl`](https://github.com/kallioli/zabctl),
  [`ik`](https://github.com/kallioli/ik-cli)).
- **It bounds the output**: chosen columns, capped lists, logs reduced to the error lines.
- **It protects secrets**: a token or a password never goes through the conversation; the
  agent does not print it, ask for it or write it.
- **It frames writes**: free reading, writing on explicit request, dry run before mass changes.
- **It is tested**: each skill is written from scenarios played on a fresh agent, first
  without it, then with it, until all of them pass.

The skills follow the open [Agent Skills](https://agentskills.io) standard: they work with
**Claude Code**, **Codex** (OpenAI) and any agent that reads `~/.agents/skills/` (Gemini CLI,
Copilot CLI, Cursor...). Only the description of each skill stays in the context; the body is
read when the agent needs it. Trigger words are in English and French.

## Plugins

| Plugin | Tool driven | What the agent can do |
|---|---|---|
| `ghostbit` | `gbit` | Share code, files or secrets through an end-to-end encrypted link, without the secret entering its context. |
| `zabbix` | [`zabctl`](https://github.com/kallioli/zabctl) | Diagnose (problems, metric history), acknowledge, set a maintenance, administer hosts, groups, templates, macros, proxies and users. |
| `infomaniak` | [`ik`](https://github.com/kallioli/ik-cli) | Read domains, DNS, mail, kDrive, Public Cloud, Swiss Backup, VOD, streaming and newsletter; change DNS records, mail aliases and forwardings; find any API operation offline. |
| `gitlab` | `glab` | Follow merge requests, pipelines, issues and releases; read a job log reduced to its error lines. |
| `github` | `gh` | Follow pull requests, Actions runs, releases and secrets; read a log reduced to its error lines. |
| `jira` | `jira-cli` | Search issues with JQL, read, move, assign and comment them; sprints and epics. Jira Cloud or self-hosted. |
| `codemode-core` | (none) | Add a tool to the kit by following the method: the `new-tool` skill. |

## Rules of the kit

1. **Do not reinvent the wheel**: for each need, look for a complete, maintained CLI first.
   The search is recorded in [`docs/tools.md`](docs/tools.md).
2. **Any new development is in Rust**, and only when no CLI fits, in its own GitHub
   repository with Linux, macOS and Windows releases; the kit keeps only the skill. The one
   exception: `install.sh` and `install.ps1`, which only call `git` and the agents.
3. **Linux and macOS first**; Windows adapts (a `windows.md` file when useful).
4. **No secret in the repository**, and no instance URL in the configuration. Credentials
   come from each CLI's own login or from an environment variable.

## Install

### Automatic (recommended)

The script detects the agents present and plugs the kit into each one, its native way: Claude
Code gets the plugin catalogue (from the local clone) and every plugin; Codex, Gemini CLI,
Copilot CLI, OpenCode and the others get links in `~/.agents/skills/`. It needs only `git`,
touches only the clone (`~/.codemode-kit`), its own links and the Claude Code catalogue, and
leaves in place any skill of the same name that does not come from the kit.

```bash
curl -fsSL https://raw.githubusercontent.com/kallioli/codemode-kit/main/install.sh | sh
```

```powershell
irm https://raw.githubusercontent.com/kallioli/codemode-kit/main/install.ps1 | iex   # Windows: junctions, no administrator right
```

To read the script before running it, clone the repository and run the script of the clone:

```bash
git clone https://github.com/kallioli/codemode-kit.git ~/.codemode-kit && sh ~/.codemode-kit/install.sh
```

- Update: run the same command again.
- Dry run: `sh install.sh --dry-run` (PowerShell: `-DryRun`) prints the commands and changes
  nothing.
- Uninstall: `sh install.sh --uninstall` (PowerShell: `-Uninstall`) removes the links and the
  Claude Code catalogue; the clone stays, to delete by hand.
- Variables: `CODEMODE_KIT_DIR` (clone), `CODEMODE_KIT_SKILLS_DIR` (links folder),
  `CODEMODE_KIT_REPO` (source repository, a mirror for example).

### Manual

**Claude Code**

```
/plugin marketplace add https://github.com/kallioli/codemode-kit.git
/plugin install ghostbit@codemode-kit      # same for zabbix, infomaniak, gitlab, github, jira, codemode-core
```

Update: `/plugin marketplace update codemode-kit`.

**Codex (OpenAI)**

```bash
codex plugin marketplace add https://github.com/kallioli/codemode-kit.git
codex plugin add ghostbit@codemode-kit      # same for zabbix, infomaniak, gitlab, github, jira, codemode-core
```

Update: `codex plugin marketplace upgrade`. Open a new session to load the skills. Do not use
the Codex plugins and the links of `~/.agents/skills/` at the same time, since Codex reads
both: each skill would show twice. The install script detects it: when Codex already has the
plugins of the kit, it creates no link if Codex is the only other agent, and warns you about
the duplicate otherwise.

**Other agents**

```bash
git clone https://github.com/kallioli/codemode-kit.git ~/.codemode-kit
mkdir -p ~/.agents/skills
for s in ~/.codemode-kit/plugins/*/skills/*/; do ln -sfn "${s%/}" ~/.agents/skills/; done
```

Optional, if you already use one of these tools (none is required):
`gh skill install --from-local ~/.codemode-kit --all --agent <agent> --scope user` (GitHub CLI,
preview) or `DISABLE_TELEMETRY=1 npx skills@<version> add <repository> -g -a <agent>` (Vercel
Labs, Node.js 22.20 or later, pin the version).

## Configuration per tool

### Ghostbit

```bash
pipx install ghostbit-cli
gbit config set server https://paste.example.com   # example: your instance
gbit config show
```

On Windows without Python, the `Ghostbit` PowerShell module does the same: see
`plugins/ghostbit/skills/ghostbit/windows.md`.

### Zabbix

`zabctl` lives in its own repository, [github.com/kallioli/zabctl](https://github.com/kallioli/zabctl)
(Zabbix 6.4 or later). Linux and macOS:

```bash
curl --proto '=https' --tlsv1.2 -LsSf https://github.com/kallioli/zabctl/releases/latest/download/zabctl-installer.sh | sh
```

Windows (PowerShell):

```powershell
powershell -ExecutionPolicy Bypass -c "irm https://github.com/kallioli/zabctl/releases/latest/download/zabctl-installer.ps1 | iex"
```

Create an API token in Zabbix (Users > API tokens) and set, in your shell profile or a
`chmod 600` file it sources:

```bash
export ZABBIX_URL=https://zabbix.example.com      # example: your instance
export ZABBIX_API_TOKEN=...                        # never in the repository
zabctl check
```

Several instances: `ZABBIX_<NAME>_URL` and `ZABBIX_<NAME>_API_TOKEN`, then `zabctl -i <name> ...`
or `ZABCTL_INSTANCE=<name>`.

### Infomaniak (`ik`)

`ik` lives in its own repository, [github.com/kallioli/ik-cli](https://github.com/kallioli/ik-cli)
(Linux, macOS and Windows releases):

```bash
curl --proto '=https' --tlsv1.2 -LsSf https://github.com/kallioli/ik-cli/releases/latest/download/ik-cli-installer.sh | sh
```

```powershell
powershell -ExecutionPolicy Bypass -c "irm https://github.com/kallioli/ik-cli/releases/latest/download/ik-cli-installer.ps1 | iex"
```

Create an API token in the Infomaniak Manager, with the scopes of the products you need, and
set, in your shell profile or a `chmod 600` file it sources:

```bash
export INFOMANIAK_TOKEN=...                        # never in the repository
ik check
```

Several tokens: `INFOMANIAK_<NAME>_TOKEN`, then `ik -p <name> ...` or `IK_PROFILE=<name>`.
`IK_ACCOUNT=<id>` sets the default organisation (ids: `ik accounts`).

### GitLab and GitHub

```bash
glab auth login        # https://docs.gitlab.com/cli (self-hosted instance: --hostname)
gh auth login          # https://cli.github.com
```

### Jira

Install `jira` from the releases of github.com/ankitpokhrel/jira-cli (Linux, macOS, Windows),
then, for a self-hosted Jira with a personal access token (Profile, Personal Access Tokens):

```bash
# ~/.config/jira/secrets.env (chmod 600), sourced by your shell: JIRA_API_TOKEN=... and JIRA_AUTH_TYPE=bearer
jira init --installation local --server https://jira.example.com --login <user> --auth-type bearer --project <KEY>
```

On Windows, see `plugins/jira/skills/jira/windows.md` (user environment variables typed
without echo).

## Contributing

To add a tool, ask your agent with the `codemode-core` plugin installed: the `new-tool` skill
enforces the search for an existing CLI, the entry in `docs/tools.md`, test scenarios written
before the skill, and the checks before committing.

Layout:

```
AGENTS.md                           instructions for agents (Claude Code: local CLAUDE.md with @AGENTS.md)
.claude-plugin/marketplace.json     Claude Code catalogue (also read by Codex)
.agents/plugins/marketplace.json    native Codex catalogue
plugins/<domain>/                   one plugin per domain
  .claude-plugin/plugin.json        Claude Code manifest
  plugin.json                       Agent Plugins manifest (Codex and others)
  skills/<skill>/SKILL.md           instructions for the agent (English, under 150 lines)
  skills/<skill>/tests/scenarios.md test scenarios
install.sh, install.ps1             installers (Linux and macOS, Windows)
tests/                              installer tests
.github/workflows/checks.yml        automatic checks on every push
docs/tools.md                       registry of the tools chosen and rejected
docs/superpowers/                   designs and plans (in French)
```

## License

MIT.
