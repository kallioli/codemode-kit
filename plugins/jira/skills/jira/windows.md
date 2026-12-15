# Jira on Windows

Same rules as `SKILL.md` (core rules, Never table). jira-cli ships a Windows build
(`jira_<version>_windows_x86_64.zip` on its GitHub releases); put `jira.exe` in a folder on
`PATH`. On Windows it never uses a pager.

| Shell | Notes |
|---|---|
| Git Bash (default shell of several agents on Windows, Claude Code for example) | The `SKILL.md` recipes work as is. `jq` is not bundled with Git Bash: without it, skip the `--raw` recipe and use `view --plain`. |
| PowerShell | Separate each flag from its value (`-s "In Progress"`, `-a "$(jira me)"`): glued forms like `-s"In Progress"` are parsed differently. Use single quotes around JQL. Quote comma lists (`--columns 'key,status'`): unquoted, PowerShell turns them into an array and jira-cli silently shows the wrong columns. |

Configuration lives in `%USERPROFILE%\.config\.jira\.config.yml` (unless `XDG_CONFIG_HOME`
is set).

## Check

```powershell
if (-not (Get-Command jira -ErrorAction SilentlyContinue)) { 'missing' }
jira me 2>&1 | Select-Object -First 3   # your login, or the error message
```

## Token (the user does this, never the agent)

The token goes into the user's environment from a masked prompt (PowerShell 7.1 or later),
never through the chat or a command line:

```powershell
[Environment]::SetEnvironmentVariable('JIRA_API_TOKEN', (Read-Host -MaskInput 'Jira PAT'), 'User')
[Environment]::SetEnvironmentVariable('JIRA_AUTH_TYPE', 'bearer', 'User')
```

A user environment variable is stored in clear text in the registry. If the user has a secret
manager (DPAPI vault, `vault-ai`, 1Password CLI...), prefer setting the token for one call only,
so it never persists:

```bash
JIRA_AUTH_TYPE=bearer JIRA_API_TOKEN="$(<command that prints the token>)" jira issue list ...
```

Then open a new terminal (and restart the agent) and run
`jira init --installation local --server https://jira.example.com --login <user> --auth-type bearer --project <KEY>`.

## PowerShell recipes

```powershell
$c = @('--plain','--no-headers','--columns','key,status,assignee,summary','--paginate','30')   # PowerShell splats arrays
jira issue list -q 'assignee = currentUser() AND statusCategory != Done' @c
jira issue list -s "In Progress" @c
jira issue view OPS-123 --plain --comments 3 | Select-Object -First 80
$f = New-TemporaryFile
Set-Content -Path $f -Encoding utf8 -Value @'
Since the 30th the nightly backup ends with `exit 2`.
'@
jira issue comment add OPS-123 --template $f --no-input
Remove-Item $f
```
A single-quoted here-string (`@'...'@`) keeps backticks and `$` as typed. Use PowerShell 7:
Windows PowerShell 5.1 writes a byte order mark that ends up in the ticket.
