# PowerShell profile (Windows PowerShell 5.1 and PowerShell 7), the counterpart of .bashrc's interactive
# part: the starship prompt, zoxide, eza and history suggestions. Linked as both versions' $PROFILE by
# scripts/windows-setup.ps1. Tools come from winget (listed there).
$has = { param($c) [bool](Get-Command $c -ErrorAction SilentlyContinue) }

# History: suggestions from past commands as you type (a list below the line), Tab cycles completions,
# Up/Down search history for what's already typed.
if (Get-Module -ListAvailable PSReadLine) {
  Set-PSReadLineOption -BellStyle None -HistoryNoDuplicates
  try { Set-PSReadLineOption -PredictionSource History -PredictionViewStyle ListView } catch {} # needs PSReadLine 2.2+ (PowerShell 7)
  Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
  Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
  Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
}

if (& $has eza) {
  Remove-Item Alias:ls -Force -ErrorAction SilentlyContinue
  function ls { eza --group-directories-first @args }
  function ll { eza -la --git @args }
  function lt { eza --tree --level=2 @args }
}
if (& $has lazygit) { Set-Alias lg lazygit }
if (& $has zoxide) { zoxide init powershell | Out-String | Invoke-Expression }
if (& $has starship) { starship init powershell | Out-String | Invoke-Expression }
