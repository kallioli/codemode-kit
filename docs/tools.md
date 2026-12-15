# Tools registry

For each need, we first look for a complete, maintained CLI. We only build a tool
(in Rust) if nothing fits. This registry keeps a record of the search.

| Need | Tool chosen | Install | Rejected tools | Date |
|---|---|---|---|---|
| Encrypted sharing of code, files and secrets | `gbit` (ghostbit-cli 1.5.0, official); Windows: PowerShell module `Ghostbit` | `pipx install ghostbit-cli`; Windows: `cli/powershell` in the stackopshq/ghostbit repository | raw REST API (client-side encryption is mandatory, would have to be reimplemented); built for the kit (the official CLI covers everything) | 2026-11-30 |
| Zabbix monitoring: diagnosis (problems, hosts, items, history), operations (acknowledgement, maintenances), administration | `zabctl` (0.1.1, built for the kit, repository github.com/kallioli/zabctl, MIT) | installer from the GitHub releases (Linux, macOS, Windows), see README | `zabbix-cli` (zabbix-cli-uio 3.7.1, community, University of Oslo: administration-oriented, no history or trends, limited problem filtering, acknowledgement without severity or suppression, no generic API call, very verbose JSON output); `zbxctl` (Go, 0.3.0, created in August 2026, too young); `curl` + `jq` on the JSON-RPC API (long recipes, token to handle on every call) | 2026-11-30 |
| GitLab: merge requests, pipelines and jobs, issues, releases, API | `glab` (1.131.0, official GitLab) | `brew install glab`; Linux and Windows packages: docs.gitlab.com/cli | GitLab MCP (full JSON responses, costly); official skill `glab skills get glab` (experimental, about 15 KB, focused on writes and not on saving tokens: the kit's skill points to it for complex writes) | 2026-11-30 |
| GitHub: pull requests, Actions (runs, logs), releases, API | `gh` (2.106.0, official GitHub) | `brew install gh`; Linux and Windows packages: cli.github.com | GitHub MCP (full JSON responses); community skills from `gh skill search` (unverified, none official) | 2026-11-30 |
| Jira (Cloud and self-hosted): tickets, transitions, comments, sprints, epics, JQL | `jira` (jira-cli 1.7.0, ankitpokhrel, community, Go, MIT) | binary from the GitHub releases (Linux, macOS, Windows); Homebrew, Nix, see the project wiki | `acli` (official Atlassian CLI: Jira Cloud only, the user's instance is self-hosted); Atlassian MCP (Cloud, full JSON responses); REST API with `curl` (token to handle, verbose JSON); official skill from the repository `skills/jira-cli/SKILL.md` (good security baseline, no token savings, absent from release 1.7.0) | 2026-12-01 |
| Install the kit's skills in any agent (outside the Claude Code and Codex catalogues) | the kit's `install.sh` and `install.ps1`: `git clone`, Claude Code catalogue from the clone, links (junctions on Windows) to `~/.agents/skills/` for the other agents; no dependency on a forge; optional: `gh skill` (GitHub CLI 2.106.0, preview), `skills` (Vercel Labs, MIT, Node.js 22.20 or later) | see README, section "Other agents" | requiring `gh skill` (preview; needs GitHub CLI when `git` is enough); Rust tool built for the kit (git and the existing CLIs cover the need); ai-blueprint (only installs its own method template); `agent-skills-cli` and `@syndicats/agent-skills` (community, npm, no advantage over `skills`) | 2026-12-01 |
| Infomaniak API: domains, DNS, mail, kDrive, Public Cloud, Swiss Backup, VOD, streaming, newsletter, ticketing, kSuite, kChat | `ik` (ik-cli 0.1.0, built for the kit, repository github.com/kallioli/ik-cli, MIT) | installer from the GitHub releases (Linux, macOS, Windows), see README | no official CLI; `infomaniak` 0.7.0 (peaktwilight, community: DNS-centred, no commit since March 2026, 19 unanswered pull requests including security fixes); `ik` 0.3.5 (VidGuiCode, community: kSuite only, no domains or DNS, absent from PyPI); `kdrive-cli` 0.1.0 (kilian-lm: kDrive only, 3 commits); Infomaniak MCP (full JSON responses, costly) | 2026-12-15 |

## Notes per tool

### gbit

Verified on version 1.5.0 (help and source code):

- `-e` is in seconds; without `-e`, the paste **never expires**.
- Default server `http://localhost:8000`; `gbit config show` displays `(default)` as long as
  nothing is configured.
- `gbit view` writes the raw text, byte for byte, when the output is not a terminal.
- Content read from stdin is sent as is, trailing newline included: use
  `printf %s` for a secret.
- `--json` returns `id`, `url`, `delete_token`, `expires_at`, `burn`, `max_views`, `full_url`;
  prefer `-q` (URL only).
- The local history (`~/.local/share/ghostbit/history.jsonl`) records the full URL,
  **key included**: `--no-history` for any sensitive content.
- Every error (404, network, invalid URL) exits with code 1 and a message on stderr.
- Additional options: `--compress` (gzip before encryption), `--kdf argon2id`.
- The Python CLI stores its configuration in `~/.config/ghostbit.toml` on every system,
  Windows included; the PowerShell module uses `%APPDATA%\ghostbit\config.toml`.
- Verified live on 2026-12-15 (1.5.0): `uv tool install ghostbit-cli` also installs the CLI
  (executables `gbit` and `ghostbit`) when `pipx` is missing. Unreachable instance (proxy that
  refuses the tunnel): `Could not connect to <server>`, code 1, nothing on standard output.
  The five use cases against an instance still have to be validated from a machine that reaches it.

### zabctl

Zabbix JSON-RPC client in Rust, written for the kit and published separately: github.com/kallioli/zabctl
(Linux, macOS and Windows releases produced by cargo-dist). Targets Zabbix 6.4 and later (header
`Authorization: Bearer`); developed against a 7.4.16 instance, verified live on Zabbix
8.0.0 with 0.1.1 (reads and `--dry-run`; the real writes on throwaway objects
are described in PR 1 of the zabctl repository).

- API 8.0: `host.massupdate` and `hostinterface.*` no longer exist (zabctl goes through
  `host.update`); `mediatype.get` only sorts by `mediatypeid`, `user.get` only by `userid`
  or `username` (client-side sorting since 0.1.1).

- Configuration through environment variables only: `ZABBIX_URL` and `ZABBIX_API_TOKEN`
  (same names as zabbix-cli). With `--instance <name>`: `ZABBIX_<NAME>_URL` and
  `ZABBIX_<NAME>_API_TOKEN`. The token is never displayed.
- Compact TSV output by default, `--json` for JSON objects one per line. Each list has
  a default limit; a warning on stderr reports a truncated output.
- Texts coming from Zabbix (host names, problems, values) are untrusted data:
  tabs and newlines replaced, long fields truncated.
- Parity with zabbix-cli 3.7.1: each of its 83 commands has an equivalent, see
  `PARITY.md` in the zabctl repository. Bulk writes with `--dry-run`; secrets (macros,
  passwords, SNMP) read from stdin (`-`) or from a variable (`env:VAR`), never displayed.
- Verified pitfalls of the 7.4 API: `template.massadd` has no `hosts` parameter (linking a
  template goes through `host.massadd`); `selectMacros` only accepts `extend`; with
  `searchWildcardsEnabled`, the search applies to the whole value.
- `zabctl call` gives access to any API method; a limit of 100 is added to the `*.get` calls
  that do not specify one (`--no-limit` to remove it).
- Exit codes: 0 success, 1 API error, 2 usage or invalid value (checked before any
  call), 3 configuration or authentication,
  4 network or HTTP, 5 object not found.

### ik (ik-cli)

Infomaniak API client in Rust, written for the kit and published separately: github.com/kallioli/ik-cli
(Linux, macOS and Windows releases produced by cargo-dist). No official CLI exists; the
rejected tools were judged only on their README and the activity of their repository, none was
run.

- Validation status: 0.1.0 has only run with its tests (fake HTTP server) and a dummy
  token against the real API (expected rejection, code 3). No command has yet been verified
  with a real token; the paths and field names come from the OpenAPI reference.
- Configuration through an environment variable only: `INFOMANIAK_TOKEN`, or
  `INFOMANIAK_<NAME>_TOKEN` with `--profile <name>`. The token is never displayed.
- Compact TSV output by default, `--json` for JSON objects one per line, `--fields` to
  choose the columns (dotted paths for nested fields). Each list is capped at
  50 lines; a warning on stderr reports a truncated output and names the other fields.
- Embedded catalogue (`ik ops search`, `ik ops show`): the 1637 operations of the OpenAPI
  reference published on developer.infomaniak.com, with parameters, body fields and
  response fields, usable without a token or network. The reference only describes the response for 462
  of the 822 reads, and does not give the scopes.
- Absent from the reference, hence from the catalogue and the commands: web hosting, servers,
  certificates, billing, orders. `ik get` reaches them if you know the path.
- Each product of the reference has read commands. Dedicated writes are limited
  to DNS (`dns add|set|rm`), mail aliases and mail redirections; the rest goes through
  `ik post|put|patch|delete`, with `--dry-run` (secret fields masked).
- Organisation: the kDrive, Public Cloud, Swiss Backup, radio and VOD lists require
  `--account` (or `IK_ACCOUNT`); `ik` refuses the call before sending anything (code 2).
- List limit: `ik` sends the parameter that the operation documents (`per_page` or
  `limit`), none otherwise. `/1/accounts` ignores `per_page`. kDrive file lists are
  cursor-based: the next page is obtained with `-q cursor=...`, displayed on stderr.
- kChat is served by another host, to be given in `IK_KCHAT_URL`; its responses do not have
  the `{result, data}` envelope. The URL form and the default columns do not come from
  the reference: to be verified.
- Dates: the `*_at` fields are Unix timestamps, displayed in UTC (`2027-05-09T16:01Z`).
- Proxy: `HTTPS_PROXY` is honoured, `NO_PROXY` is not (limitation of the HTTP library).
- Exit codes: 0 success, 1 API error, 2 usage, 3 configuration or token (401
  included), 4 network, 5 not found (404, or no operation in the catalogue).

### glab

Verified on version 1.131.0 (help and real calls):

- `-F json` (alias `--output json`) on `mr`, `issue`, `ci`; `--jq` filters on the CLI side. **`glab api`
  has no `--jq`**: go through `jq`, or `--output ndjson`.
- Measured cost: `glab mr list -F json` for 3 MRs = 8.9 KB; with `--jq` on 4 fields, 250 bytes.
- `glab ci trace <job>` prints the whole log (11 KB for a build job), timestamped and
  coloured (ANSI sequences); on a running job, it follows until the end.
- `glab ci get -p <pipeline> -F json` gives the jobs (`.jobs[]`, `status`, `id`, `name`).
- `glab ci view` is an interactive interface: unusable by an agent.
- Token: `glab auth status`; variables `GITLAB_TOKEN`, `GITLAB_HOST`. `--show-token` displays the
  token in clear text.
- Embedded official skill (`glab skills list`): `glab` (350 lines), `glab-stack`.
- `glab mr merge`: `--auto-merge` is `true` by default; if the pipeline is running, the merge is
  only scheduled.
- Measured filter: the 11 KB of a failed build job drop to 3 lines, including the cause
  (recipe from the `gitlab` skill).

### gh

Verified on version 2.106.0 (help and real calls):

- `--json <fields>` mandatory for structured output, `--jq` built in, including on `gh api`.
- `gh run view <id> --log-failed`: 81 KB for three failed jobs (whole step, environment
  included); available only when the **whole** run is finished, empty otherwise.
- Actions logs contain the ANSI colours as literal text (`^[[...m`)
  in addition to the real escape sequences.
- Right after a push, `gh run list` may not list the run yet: wait and list again.
- `gh auth status` masks the token; `gh auth token` and `--show-token` display it.
- `gh skill` manages third-party skills; no official skill for `gh` itself.
- Measured filter: the 81 KB of the three failed zabctl jobs drop to 18 lines with the job
  name, the file and the offending line (recipe from the `github` skill).

### Multi-agent installation (gh skill, skills)

`gh skill` verified on version 2.106.0, by installing this repository in a temporary folder:

- `gh skill install --from-local <clone> --all` finds the kit's 6 skills without any change
  (`plugins/*/skills/*/SKILL.md`) and copies the annexes (`windows.md`, `manual-config.md`,
  `tests/`).
- Adds `metadata.local-path` (absolute path of the clone) to the installed frontmatter.
- `--agent` takes a single value; `--scope project|user` (default `project`); `--dir` forces
  a folder; `--pin <tag|sha>` pins a remote version.
- Remote installation from GitHub only (`OWNER/REPO`). After a local
  installation, `gh skill update` answers "no GitHub metadata" and does nothing: update with
  `git pull` then reinstall with `--force`.

`skills` (Vercel Labs) according to its documentation, not run: GitHub and GitLab sources, any
git URL or local folder; also discovers the skills declared in
`.claude-plugin/marketplace.json`; `skills-lock.json` file with hash and commit;
telemetry enabled by default (`DISABLE_TELEMETRY=1`). Always pin the version: `npx
skills@latest` runs unpinned remote code.

### jira (jira-cli)

Verified in the sources of version 1.7.0, then live (reads only) on 2026-12-01
on Jira Server 8.20.30, from Windows (Git Bash), personal access token as `bearer`.

Verified live:

- **`jira init` fails on this instance**: for a `local` installation of version 8.5 or
  later, jira-cli calls `/rest/api/2/issue/createmeta/<KEY>/issuetypes`
  (`internal/config/generator.go:620`), which answers `404` on Jira 8.20.30. Workaround:
  `.config.yml` written by hand (`plugins/jira/skills/jira/manual-config.md`), validated by `jira me`
  and the lists, epic included.
- Without `--board`, `jira init` asks for the board and fails outside a terminal (`Incorrect function`
  on Windows).
- Lists `--plain --no-headers --columns key,status,summary`: about 70 bytes per ticket
  (30 tickets in 2 KB), without any ANSI sequence. Without `--columns`, `--plain` gives 4 columns
  (type, key, summary, status) aligned with tabs.
- `issue view --plain`: emoji, lines padded with spaces and colour codes on the last
  line, even outside a terminal. 1.6 KB for a short ticket, 9.8 KB for a commented ticket;
  `sed` (colours, trailing spaces) then `grep -v '^$'` brings it down to 0.5 and 1.9 KB.
- `issue view --raw`: 9.8 KB for a short ticket; `jq` on 4 fields, one line.
- `sprint list` on a kanban board: `No result found`, exit code 1.
- Nonexistent key: `ISSUE DOES NOT EXIST` then `404`, exit code 1.
- `-p` on another project and `-s 'In Progress'` work.
- PowerShell: `--columns key,status` without quotes becomes an array; jira-cli only receives
  `key` and displays a wrong list without any error. With `'key,status'`, correct output.
- Writes tested on a test ticket, all with code 0 and the URL of the
  ticket as output: `move` with a transition name (`Reopen Issue`, `Resolve Issue`);
  `comment add --template`; `assign x` then `assign "$(jira me)"`; `edit -s` (the description
  is kept).
- `move` to an unknown name: nothing is modified, code 1, `Available states for issue <KEY>:`
  followed by the possible **transitions**. It is the only way to list them without writing.
- On this workflow, `Reopen Issue` unassigns the ticket: a transition can trigger
  workflow actions.
- `comment add --template`: the Markdown is converted to Jira wiki syntax (code blocks as
  `{code:language=bash}`, inline code as `{{...}}`, hyphens and parentheses escaped); `$HOME`,
  `!` and accented characters arrive intact.
- `issue create -p PROJ -tTicket -s'...' --template <file> --no-input`: ticket created (code 0,
  URL as output), description intact. The type does not need to appear in `issue.types` of
  the configuration (which only listed those of the default project). The ticket lands in the initial
  state of the workflow, unassigned, with the project's default priority.
- Verified on 2026-12-15: a JQL (`-q`) containing a `project` condition takes precedence over the
  default project; without it, even a search by key from another project answers `No result
  found`.
- `ORDER BY` in `-q`: `400`, `Expecting ',' but got 'ORDER'`, code 1, because jira-cli adds
  its own sort. `--order-by <field>` (default `created`) and `--reverse` work.
- `--plain` over several lines: the columns are separated by a variable number of
  tabs (alignment), so splitting on tabs shifts the empty fields.
- `comment add` on a closed ticket: `you do not have the permission to comment on this
  issue`, `400`, code 1, nothing is written. `move` to a state absent from the workflow of a closed
  ticket: same behaviour as above, transitions listed, nothing modified.

Read in the sources, not yet verified live:

- Outside a terminal (non-TTY output, the case of an agent), `issue list` and `issue view` switch on their own to
  text mode, without interactive interface or pager; on Windows, no pager is used.
- `issue list`: `--columns` accepts `type, key, summary, status,
  assignee, reporter, priority, resolution, created, updated, labels`; `--paginate` is
  `0:100` by default, 100 at most per call.
- `issue view` has `--plain`, `--raw` (full REST response) and `--comments N` (1 by default).
- Token read from `JIRA_API_TOKEN`, otherwise `.netrc`, otherwise the system keyring (service
  `jira-cli`). `JIRA_AUTH_TYPE=bearer` for a Data Center personal access token; `jira init
  --auth-type` saves it in the configuration.
- Configuration: `$XDG_CONFIG_HOME/.jira/.config.yml`, otherwise `~/.config/.jira/.config.yml`
  (Windows: `%USERPROFILE%\.config\.jira\.config.yml`); `-c` or `JIRA_CONFIG_FILE` for another one.
  It contains the ticket types and the custom fields, not the token.
- `--debug` displays the authentication headers.
- `issue create`, `comment add`: `--template <file>` or `-` (stdin), `--no-input`;
  `create` prints the URL of the ticket.
- Baseline without the skill (2026-12-01): unbounded lists, `view --plain` ignored; see
  `plugins/jira/skills/jira/tests/scenarios.md`.

### zabbix-cli (rejected)

Verified on version 3.7.1 (help, documentation and source code): token through
`ZABBIX_API_TOKEN`, URL through `ZABBIX_URL`, `--format json` output wrapped in
`{message, errors, return_code, result}` with full objects (about 80 lines per
host). Monitoring commands limited to `show_alarms`, `show_trigger_events`,
`show_last_values` and `acknowledge_event` (acknowledge, close).
