# Tests for install.ps1. Run on Windows: pwsh -NoProfile -File tests/install.test.ps1
# Agents are replaced by .cmd stubs that log their arguments; HOME is a temporary directory.
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$T = Join-Path ([IO.Path]::GetTempPath()) ("cmk-test-" + [guid]::NewGuid().ToString('N'))
$script:fail = 0
$GitDir = Split-Path -Parent (Get-Command git -CommandType Application | Select-Object -First 1).Source

function Check($name, [scriptblock]$cond) {
  if (& $cond) { "ok   $name" } else { "FAIL $name"; $script:fail = 1 }
}

function Stubs([string[]]$agents) {
  Remove-Item -Recurse -Force $T -ErrorAction SilentlyContinue
  New-Item -ItemType Directory -Force "$T\home", "$T\bin" | Out-Null
  Set-Content "$T\calls" '' -NoNewline
  foreach ($a in $agents) {
    Set-Content "$T\bin\$a.cmd" @"
@echo off
>>"$T\calls" echo $a %*
if "%*"=="plugin marketplace list" if exist "$T\mk" echo codemode-kit
if "%*"=="plugin marketplace list" if not exist "$T\mk" echo other-kit
if "%*"=="plugin list" if exist "$T\cdx" echo jira@codemode-kit
if "%1 %2 %3"=="plugin marketplace add" type nul > "$T\mk"
exit /b 0
"@
  }
}

function Run([string[]]$opts) {
  $env:USERPROFILE = "$T\home"; $env:HOME = "$T\home"
  $env:PATH = "$T\bin;$GitDir;$env:SystemRoot\System32;$PSHOME"
  $env:CODEMODE_KIT_REPO = $Root
  & pwsh -NoProfile -File "$Root\install.ps1" @opts *> "$T\out"
  $LASTEXITCODE
}

$saved = @{ PATH = $env:PATH; USERPROFILE = $env:USERPROFILE; HOME = $env:HOME }
try {
  $K = "$T\home\.codemode-kit"; $S = "$T\home\.agents\skills"
  $calls = { Get-Content "$T\calls" }
  function IsLink($p) { (Test-Path $p) -and ((Get-Item $p -Force).LinkType -eq 'Junction') }

  Stubs @('claude', 'codex')
  $rc = Run @()
  Check 'install exits 0' { $rc -eq 0 }
  if ($rc -ne 0) { Get-Content "$T\out" | Select-Object -First 10 }
  Check 'kit cloned' { Test-Path "$K\.claude-plugin\marketplace.json" }
  Check 'claude marketplace added from the clone' { (& $calls) -contains "claude plugin marketplace add $K" }
  Check 'claude plugins installed' { @((& $calls) -match '^claude plugin install .*@codemode-kit$').Count -eq @(Get-ChildItem "$K\plugins" -Directory).Count }
  Check 'skills linked for codex' { (IsLink "$S\jira") -and ((Get-Item "$S\jira").Target -replace '\\$','') -eq "$K\plugins\jira\skills\jira" }
  Check 'annexes reachable' { Test-Path "$S\jira\windows.md" }

  $rc = Run @()
  Check 'rerun exits 0' { $rc -eq 0 }
  Check 'rerun updates the marketplace' { (& $calls) -contains 'claude plugin marketplace update codemode-kit' }
  Check 'rerun keeps links' { IsLink "$S\ghostbit" }

  Stubs @('codex')
  New-Item -ItemType Directory -Force "$S\github" | Out-Null; Set-Content "$S\github\SKILL.md" 'mine'
  $rc = Run @()
  Check 'foreign skill: exits 0' { $rc -eq 0 }
  Check 'foreign skill kept' { -not (IsLink "$S\github") -and (Get-Content "$S\github\SKILL.md") -eq 'mine' }
  Check 'foreign skill reported' { (Get-Content "$T\out" -Raw) -match 'skip github' }
  Check 'other skills linked' { IsLink "$S\gitlab" }

  Stubs @('codex'); Set-Content "$T\cdx" ''
  $rc = Run @()
  Check 'codex plugins, codex alone: exits 0' { $rc -eq 0 }
  Check 'codex plugins, codex alone: no links' { -not (Test-Path $S) }
  Check 'codex plugins, codex alone: reported' { (Get-Content "$T\out" -Raw) -match 'show twice' }

  Stubs @('codex', 'gemini'); Set-Content "$T\cdx" ''
  $null = Run @()
  Check 'codex plugins, other agents: links kept' { IsLink "$S\jira" }
  Check 'codex plugins, other agents: warned' { (Get-Content "$T\out" -Raw) -match 'Warning: Codex' }

  Stubs @('claude')
  $null = Run @()
  Check 'claude only: no links' { -not (Test-Path $S) }

  Stubs @('claude', 'codex')
  $rc = Run @('-DryRun')
  Check 'dry-run exits 0' { $rc -eq 0 }
  Check 'dry-run changes nothing' { -not (Test-Path $K) -and -not (Test-Path $S) -and -not ((& $calls) | Where-Object { $_ -and $_ -notmatch 'plugin (marketplace )?list\s*$' }) }
  Check 'dry-run prints commands' { (Get-Content "$T\out" -Raw) -match 'git clone' }

  Stubs @('claude', 'codex')
  $null = Run @()
  New-Item -ItemType Directory -Force "$S\mine" | Out-Null
  $rc = Run @('-Uninstall')
  Check 'uninstall exits 0' { $rc -eq 0 }
  Check 'uninstall removes links' { -not (Test-Path "$S\jira") -and -not (Test-Path "$S\ghostbit") }
  Check 'uninstall keeps the clone' { Test-Path "$K\plugins\jira\skills\jira\SKILL.md" }
  Check 'uninstall keeps other skills' { Test-Path "$S\mine" }
  Check 'uninstall removes claude marketplace' { (& $calls) -contains 'claude plugin marketplace remove codemode-kit' }
}
finally {
  $env:PATH = $saved.PATH; $env:USERPROFILE = $saved.USERPROFILE; $env:HOME = $saved.HOME
  Remove-Item Env:CODEMODE_KIT_REPO -ErrorAction SilentlyContinue
  Remove-Item -Recurse -Force $T -ErrorAction SilentlyContinue
}
exit $script:fail
