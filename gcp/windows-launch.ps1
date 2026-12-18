# Sent by gcx with each Windows job: runs ~\gcx-job.ps1 on gcxrun's signed-in desktop (gcp/windows-specialize.ps1)
# as a scheduled task, streams its output to this ssh session and exits with its exit code.
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force C:\gcx | Out-Null
Remove-Item C:\gcx\rc, C:\gcx\out.log -ErrorAction SilentlyContinue
Move-Item -Force "$HOME\gcx-job.ps1" C:\gcx\job.ps1
Set-Content -Encoding ascii C:\gcx\run.cmd @'
@echo off
powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File C:\gcx\job.ps1 > C:\gcx\out.log 2>&1
(echo %ERRORLEVEL%)> C:\gcx\rc.tmp
move /y C:\gcx\rc.tmp C:\gcx\rc >nul
'@
$t = 0
while (-not (Get-Process explorer -IncludeUserName -ErrorAction SilentlyContinue | Where-Object UserName -like '*\gcxrun')) {
  Start-Sleep 2; $t += 2
  if ($t -ge 300) { 'gcx: gcxrun never signed in (no desktop session)'; exit 97 }
}
$principal = New-ScheduledTaskPrincipal -UserId gcxrun -LogonType Interactive -RunLevel Highest
Register-ScheduledTask -TaskName gcxjob -Force -Principal $principal -Action (New-ScheduledTaskAction -Execute C:\gcx\run.cmd) | Out-Null
Start-ScheduledTask gcxjob
$out = [Console]::OpenStandardOutput(); $buf = New-Object byte[] 65536; $pos = 0
while ($true) {
  $done = Test-Path C:\gcx\rc
  if (Test-Path C:\gcx\out.log) {
    $s = [IO.File]::Open('C:\gcx\out.log', 'Open', 'Read', 'ReadWrite')
    [void]$s.Seek($pos, 'Begin')
    while (($n = $s.Read($buf, 0, $buf.Length)) -gt 0) { $out.Write($buf, 0, $n); $pos += $n }
    $out.Flush(); $s.Close()
  }
  if ($done) { exit [int](Get-Content C:\gcx\rc) }
  Start-Sleep -Milliseconds 500
}
