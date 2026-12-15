# codemode-kit installer for Windows (Windows PowerShell 5.1 or PowerShell 7).
#   irm <raw url>/install.ps1 | iex
#   & ([scriptblock]::Create((irm <raw url>/install.ps1))) -DryRun | -Uninstall
# Clones (or updates) the kit, then wires it into every agent found on this machine:
#   Claude Code: plugin marketplace from the local clone, all plugins installed;
#   other agents (Codex, Gemini CLI, Copilot CLI, OpenCode...): junctions in ~\.agents\skills
#   (junctions need no administrator right).
# Rerun it to update. Only touches the clone, its own junctions and the Claude marketplace.
param([switch]$DryRun, [switch]$Uninstall)
& {  # own scope: nothing leaks into the session when run through iex
$ErrorActionPreference = 'Stop'

$Repo = if ($env:CODEMODE_KIT_REPO) { $env:CODEMODE_KIT_REPO } else { 'https://github.com/kallioli/codemode-kit.git' }
$Dir = if ($env:CODEMODE_KIT_DIR) { $env:CODEMODE_KIT_DIR } else { Join-Path $env:USERPROFILE '.codemode-kit' }
$Skills = if ($env:CODEMODE_KIT_SKILLS_DIR) { $env:CODEMODE_KIT_SKILLS_DIR } else { Join-Path $env:USERPROFILE '.agents\skills' }
$Name = 'codemode-kit'
$LinkAgents = 'codex', 'gemini', 'copilot', 'opencode', 'cursor-agent', 'amp', 'goose', 'qwen'

function Has($c) { [bool](Get-Command $c -ErrorAction SilentlyContinue) }
function Exec([string]$exe, [string[]]$argv) {
  if ($DryRun) { Write-Output "+ $exe $($argv -join ' ')"; return }
  & $exe @argv
  if ($LASTEXITCODE -ne 0) { throw "$exe $($argv -join ' ') failed ($LASTEXITCODE)" }
}
function Ours($p) {
  $i = Get-Item $p -Force -ErrorAction SilentlyContinue
  $i -and $i.LinkType -eq 'Junction' -and ("$($i.Target)" -like "$Dir\*")
}
function Listed([string]$exe, [string[]]$argv) { @(@(& $exe @argv 2>$null) -match $Name).Count -gt 0 }
function MarketplaceAdded { Listed claude @('plugin', 'marketplace', 'list') }

$claude = Has 'claude'
$others = @($LinkAgents | Where-Object { Has $_ })
$found = @(); if ($claude) { $found += 'claude' }; $found += $others
Write-Output "Agents found: $(if ($found) { $found -join ' ' } else { '(none)' })"

if ($Uninstall) {
  if (Test-Path $Skills) {
    Get-ChildItem $Skills -Force | Where-Object { Ours $_.FullName } | ForEach-Object {
      $_.Delete(); Write-Output "removed $($_.FullName)"   # removes the junction, not its target
    }
  }
  if ($claude -and (MarketplaceAdded)) {
    Get-ChildItem "$Dir\plugins" -Directory -ErrorAction SilentlyContinue | ForEach-Object {
      & claude plugin uninstall "$($_.Name)@$Name" *> $null
    }
    Exec claude @('plugin', 'marketplace', 'remove', $Name)
  }
  Write-Output "Done. The clone is kept: Remove-Item -Recurse -Force '$Dir' to delete it."
  return
}

if (-not (Has 'git')) { Write-Error 'git is required.' }
if (Test-Path "$Dir\.git") { Exec git @('-C', $Dir, 'pull', '--ff-only', '-q') }
else { Exec git @('clone', '-q', $Repo, $Dir) }

# Codex reads $Skills too: with its own codemode-kit plugins, each skill would show twice.
$codexDup = ($others -contains 'codex') -and (Listed codex @('plugin', 'list'))

$plugins = @(Get-ChildItem "$Dir\plugins" -Directory -ErrorAction SilentlyContinue | ForEach-Object Name)

if ($claude) {
  if (MarketplaceAdded) { Exec claude @('plugin', 'marketplace', 'update', $Name) }
  else { Exec claude @('plugin', 'marketplace', 'add', $Dir) }
  foreach ($p in $plugins) { Exec claude @('plugin', 'install', "$p@$Name") }
}

if ($codexDup -and $others.Count -eq 1) {
  Write-Output "Codex already has the $Name plugins: no junctions in $Skills (each skill would show twice)."
}
elseif ($others.Count -gt 0 -or -not $claude) {
  if (-not $DryRun) { New-Item -ItemType Directory -Force $Skills | Out-Null }
  Get-ChildItem "$Dir\plugins\*\skills\*" -Directory -ErrorAction SilentlyContinue | ForEach-Object {
    $t = Join-Path $Skills $_.Name
    if (Get-Item $t -Force -ErrorAction SilentlyContinue) {
      if (-not (Ours $t)) { Write-Output "skip $($_.Name): $t exists and is not from $Name"; return }
      if (-not $DryRun) { (Get-Item $t -Force).Delete() }
    }
    if ($DryRun) { Write-Output "+ junction $t -> $($_.FullName)" }
    else { New-Item -ItemType Junction -Path $t -Target $_.FullName | Out-Null }
  }
  Write-Output "Skills linked in $Skills"
  if ($codexDup) {
    Write-Output "Warning: Codex already has the $Name plugins and reads $Skills too, each skill shows twice in Codex: remove its $Name plugins."
  }
}

if ($DryRun) {
  if (-not (Test-Path "$Dir\plugins")) { Write-Output '(plugins and skills are listed once the clone exists)' }
  Write-Output 'Dry run: nothing changed.'
}
Write-Output 'Done. Rerun this installer to update.'
}
