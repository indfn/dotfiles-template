# Runs once per new gcx Windows VM, in sysprep's specialize phase (metadata sysprep-specialize-script-ps1).
# 1. The ssh server (Windows images ship without one).
# 2. A local admin `gcxrun` with a random password that only this VM holds, signed in automatically at boot,
#    so jobs run on a real desktop like a CI runner (sandboxed child processes and windows need one).
googet -noconfirm=true install google-compute-engine-ssh
$chars = [char[]]'abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'
$pw = -join (1..24 | ForEach-Object { $chars | Get-Random }) + '#7a'
net user gcxrun $pw /add /y /passwordchg:no | Out-Null
net localgroup Administrators gcxrun /add | Out-Null
$k = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
Set-ItemProperty $k AutoAdminLogon '1'
Set-ItemProperty $k DefaultUserName 'gcxrun'
Set-ItemProperty $k DefaultDomainName '.'
Set-ItemProperty $k DefaultPassword $pw
New-Item -ItemType Directory -Force C:\gcx | Out-Null
