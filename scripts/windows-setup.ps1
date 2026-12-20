# Windows counterpart of bootstrap.sh's linking (no stow, no bash scripts): links this repo's Claude,
# skills, git and mise config into $HOME, and gives the machine its own .claude\settings.json (hosts\
# <name>\own) with Windows paths. Tools come from winget: Git.Git GitHub.cli jdx.mise jqlang.jq
# Microsoft.PowerShell Starship.Starship eza-community.eza ajeetdsouza.zoxide junegunn.fzf sharkdp.bat
# sharkdp.fd BurntSushi.ripgrep.MSVC JesseDuffield.lazygit (Herdr's terminals use PowerShell 7 when it's there).
# Run from an admin PowerShell (file symlinks need it, or Developer Mode):
#   powershell -ExecutionPolicy Bypass -File scripts\windows-setup.ps1
# Herdr: Konsole Glass comes from github.com/indfn/herdr-konsole-glass (scripts\install.ps1).
$ErrorActionPreference = "Stop"
$Repo = Split-Path -Parent $PSScriptRoot
$Host_ = Join-Path $Repo "hosts\$env:COMPUTERNAME"
if (-not (Test-Path $Host_)) { # a new machine starts from the example; edit it after
  Copy-Item -Recurse (Join-Path $Repo "hosts\example") $Host_
  Write-Host "Made hosts\$env:COMPUTERNAME from hosts\example: describe this machine in its claude.md."
}

# A link at $Path to $Target; a real file or folder already there is kept as .bak.
function Link($Target, $Path) {
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Path) | Out-Null
  $old = Get-Item $Path -Force -ErrorAction SilentlyContinue
  if ($old -and $old.LinkType) { $old.Delete() }
  elseif ($old) { Move-Item $Path "$Path.bak-$(Get-Date -Format yyyyMMdd-HHmmss)" }
  $type = if (Test-Path $Target -PathType Container) { "Junction" } else { "SymbolicLink" }
  New-Item -ItemType $type -Path $Path -Target $Target | Out-Null
}

$C = Join-Path $Repo "claude\.claude"
Link (Join-Path $C "CLAUDE.md") "$HOME\.claude\CLAUDE.md"
Link (Join-Path $C "statusline-command.sh") "$HOME\.claude\statusline-command.sh"
Get-ChildItem (Join-Path $C "agents") -File | ForEach-Object { Link $_.FullName "$HOME\.claude\agents\$($_.Name)" }
Link $Host_ "$HOME\.config\host"
Link (Join-Path $Repo "agents\.agents") "$HOME\.agents"
Link (Join-Path $Repo "git\.gitconfig") "$HOME\.gitconfig"
Link (Join-Path $Repo "git\.config\git\ignore") "$HOME\.config\git\ignore"
Link (Join-Path $Repo "mise\.config\mise\config.toml") "$HOME\.config\mise\config.toml"
Link (Join-Path $Repo "bin\.local\bin\agent-verify") "$HOME\.local\bin\agent-verify"
Link (Join-Path $Repo "starship\.config\starship.toml") "$HOME\.config\starship.toml"
# Windows PowerShell won't run any profile under its default policy (Restricted); local scripts may run.
if ((Get-ExecutionPolicy -Scope CurrentUser) -eq "Undefined") { try { Set-ExecutionPolicy RemoteSigned -Scope CurrentUser -Force } catch {} } # "overridden" (this run's Bypass) is reported as an error
$Docs = [Environment]::GetFolderPath("MyDocuments") # moved into OneDrive on some machines
foreach ($d in "PowerShell", "WindowsPowerShell") { Link (Join-Path $Repo "powershell\profile.ps1") "$Docs\$d\Microsoft.PowerShell_profile.ps1" }

# Skills: as link-skills.sh, one link per shared skill; links to removed skills go.
New-Item -ItemType Directory -Force "$HOME\.claude\skills" | Out-Null
Get-ChildItem "$HOME\.agents\skills" -Directory | ForEach-Object { Link $_.FullName "$HOME\.claude\skills\$($_.Name)" }
Get-ChildItem "$HOME\.claude\skills" | Where-Object { $_.LinkType -and -not (Test-Path $_.Target) } | ForEach-Object { $_.Delete() }

# settings.json is this machine's own (the context-mode plugin adds its hook with a local path):
# made once from the repo's, with Windows paths; later edits stay here.
$S = "$HOME\.claude\settings.json"
$mine = if (Test-Path $S) { Get-Content $S -Raw | ConvertFrom-Json } else { $null }
if (-not $mine -or -not $mine.hooks) { # a fresh Claude Code writes only theme/model
  $New = Get-Content (Join-Path $C "settings.json") -Raw | ConvertFrom-Json
  $New.statusLine.command = 'bash "$HOME/.claude/statusline-command.sh"'
  $New.hooks.PSObject.Properties.Remove("SessionStart") # the plugin deploys its own cache-heal hook
  $New.hooks.PSObject.Properties.Remove("PreToolUse")   # claude-ask (the question queue) is Linux/macOS only
  if ($mine) { Copy-Item $S "$S.bak-$(Get-Date -Format yyyyMMdd-HHmmss)" }
  [IO.File]::WriteAllText($S, ($New | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding $false))
  Write-Host "Wrote $S from the repo's settings."
} else { Write-Host "Kept $S (this machine's own)." }

# Herdr's core starts at sign-in, unelevated in the desktop session. Otherwise another machine's hc can
# start it first over SSH, where an admin is elevated, and the Herdr window is then denied its pipe.
$Core = "$env:LOCALAPPDATA\Programs\herdr-core\herdr-core.exe"
if (Test-Path $Core) {
  $a = New-ScheduledTaskAction -Execute powershell.exe -Argument "-NoProfile -WindowStyle Hidden -Command Start-Process '$Core' serve -WindowStyle Hidden"
  $t = New-ScheduledTaskTrigger -AtLogOn -User "$env:COMPUTERNAME\$env:USERNAME"
  $p = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$env:USERNAME" -LogonType Interactive -RunLevel Limited
  $s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit 0
  Register-ScheduledTask -TaskName "herdr-core at sign-in" -Action $a -Trigger $t -Principal $p -Settings $s -Force | Out-Null
  Write-Host "Herdr's core starts at sign-in (task 'herdr-core at sign-in')."
}
Write-Host "Linked. Next: gh auth login; create ~\.secrets.env if needed; claude plugin install (see settings.json enabledPlugins)."
