# Ghostbit on Windows

Same rules as `SKILL.md` (core rule, profiles, Never table). Two ways to run Ghostbit:

| Option | When | Notes |
|---|---|---|
| Python `gbit` (`pipx install ghostbit-cli`) | Python available | Same flags as on Linux. Config in `~/.config/ghostbit.toml`. Use the POSIX recipes from Git Bash. |
| PowerShell 7 module `Ghostbit` | No Python | Copy `cli/powershell/Ghostbit.*` from github.com/stackopshq/ghostbit into a `$env:PSModulePath` folder. Config in `%APPDATA%\ghostbit\config.toml`. **No `-NoHistory`**: pastes go to `%LOCALAPPDATA%\ghostbit\history.jsonl` with their key; clear it with `gbith -Clear` after a sensitive paste. |

## Check

```powershell
if (-not (Get-Command gbit -ErrorAction SilentlyContinue)) { 'missing' }
gbit config show
```

## PowerShell module recipes

The module uses `-Burn`, `-ExpiresIn <s>`, `-MaxViews`, `-Quiet`; `gbitv` reads, `gbitd`
deletes. Never use `-Password` (interactive prompt, or value visible in history).

```powershell
# Share part of a file holding secrets (one string, so one paste)
(Select-String -Path .env.prod -Pattern '^(DB_USER|DB_PASSWORD)=' | ForEach-Object Line) -join "`n" | gbit -Burn -ExpiresIn 3600 -Quiet

# Context for another session: code or plan you wrote / log or diff you did not read
Get-Content plan.md -Raw | gbit -ExpiresIn 86400 -Quiet
Get-Content build.log -Raw | gbit -Burn -ExpiresIn 3600 -Quiet

# Read once into a fresh file readable only by the current user
$d = Join-Path $env:TEMP 'codemode-kit'; New-Item -ItemType Directory -Force $d | Out-Null
icacls $d /inheritance:r /grant:r "${env:USERNAME}:(OI)(CI)F" | Out-Null
$f = Join-Path $d ([IO.Path]::GetRandomFileName())
(gbitv '<url>') -join "`n" | Set-Content -NoNewline -Encoding utf8 $f
(Get-Item $f).Length; (Select-String -Path $f -Pattern 'pass(word)?|secret|token|api[_-]?key|private key|ghp_|glpat-|AKIA|eyJ').Count
```

A secret only the user knows: give them this to run themselves:

```powershell
$s = Read-Host 'Secret' -AsSecureString; [Net.NetworkCredential]::new('', $s).Password | gbit -Burn -ExpiresIn 3600 -Quiet; Remove-Variable s
```

Delete the file in `$env:TEMP\codemode-kit` as soon as the secret has been used.
