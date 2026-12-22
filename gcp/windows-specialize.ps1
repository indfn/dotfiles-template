# Runs once per new gcx Windows VM, in sysprep's specialize phase (metadata sysprep-specialize-script-ps1).
# 1. The ssh server (Windows images ship without one).
# 2. A local admin `gcxrun` with a random password that only this VM holds, signed in automatically at boot,
#    so jobs run on a real desktop like a CI runner (sandboxed child processes and windows need one).
googet -noconfirm=true install google-compute-engine-ssh
$chars = [char[]]'abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'
$pw = -join (1..24 | ForEach-Object { $chars | Get-Random }) + '#7a'
# An image baked on a gcx VM already holds gcxrun (with that VM's password): set this VM's password on it then.
net user gcxrun $pw /add /y /passwordchg:no 2>&1 | Out-Null
if ($LASTEXITCODE) { net user gcxrun $pw /active:yes | Out-Null }
net localgroup Administrators gcxrun /add | Out-Null
$k = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
Set-ItemProperty $k AutoAdminLogon '1'
Set-ItemProperty $k DefaultUserName 'gcxrun'
Set-ItemProperty $k DefaultDomainName '.'
Set-ItemProperty $k DefaultPassword $pw
# 3. Nothing over the desktop at sign-in: no Server Manager, no network-discovery sidebar (it covers the right of the
#    screen; apps that check their window is visible fail)
New-Item -Force HKLM:\System\CurrentControlSet\Control\Network\NewNetworkWindowOff | Out-Null
if (-not (Test-Path HKLM:\SOFTWARE\Microsoft\ServerManager)) { New-Item HKLM:\SOFTWARE\Microsoft\ServerManager | Out-Null }
Set-ItemProperty HKLM:\SOFTWARE\Microsoft\ServerManager DoNotOpenServerManagerAtLogon 1
New-Item -ItemType Directory -Force C:\gcx | Out-Null
