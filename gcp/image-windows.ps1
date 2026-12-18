# Warm image for gcx windows profiles (run as admin by `gcx image windows` on plain Windows Server 2022).
# A native/Electron toolchain: VS 2022 Build Tools with the C++ workload, CMake,
# Ninja, Node 24, Git, gh. Toolchains only: no repos, no credentials.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$dl = 'C:\gcx-dl'; New-Item -ItemType Directory -Force $dl | Out-Null
function Get($url, $file) { Invoke-WebRequest -UseBasicParsing $url -OutFile "$dl\$file"; "$dl\$file" }
function Run($exe, $argv) { $p = Start-Process $exe -ArgumentList $argv -Wait -PassThru -NoNewWindow; if ($p.ExitCode -notin 0, 3010) { throw "$exe exited $($p.ExitCode)" } }
function Latest($repo, $pattern) { (Invoke-RestMethod "https://api.github.com/repos/$repo/releases/latest").assets | Where-Object name -Match $pattern | Select-Object -First 1 -ExpandProperty browser_download_url }

# Builds and npm are much faster without the scanner looking at every file they write
try { Add-MpPreference -ExclusionPath 'C:\src', 'C:\Users', "$env:ProgramFiles\nodejs"
  Set-MpPreference -DisableRealtimeMonitoring $true } catch { "Defender: $_" }
New-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name LongPathsEnabled -Value 1 -PropertyType DWORD -Force | Out-Null
'Git'; Run (Get (Latest 'git-for-windows/git' '^Git-.*-64-bit\.exe$') git.exe) '/VERYSILENT /NORESTART /NOCANCEL /SP- /COMPONENTS=gitlfs'
'Node 24'; $v = ((Invoke-RestMethod https://nodejs.org/dist/index.json) | Where-Object { $_.version -like 'v24.*' } | Select-Object -First 1).version
Run msiexec.exe "/i $(Get "https://nodejs.org/dist/$v/node-$v-x64.msi" node.msi) /qn"
'CMake'; Run msiexec.exe "/i $(Get (Latest 'Kitware/CMake' 'windows-x86_64\.msi$') cmake.msi) /qn ADD_CMAKE_TO_PATH=System"
'Ninja'; Expand-Archive (Get (Latest 'ninja-build/ninja' '^ninja-win\.zip$') ninja.zip) 'C:\tools' -Force
'gh'; Run msiexec.exe "/i $(Get (Latest 'cli/cli' 'windows_amd64\.msi$') gh.msi) /qn"
'VS 2022 Build Tools (C++), ~20 min'
Run (Get 'https://aka.ms/vs/17/release/vs_buildtools.exe' vs.exe) '--quiet --wait --norestart --nocache --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'

$path = [Environment]::GetEnvironmentVariable('Path', 'Machine')
if ($path -notlike '*C:\tools*') { [Environment]::SetEnvironmentVariable('Path', "$path;C:\tools", 'Machine') }
[Environment]::SetEnvironmentVariable('CI', '1', 'Machine')
& 'C:\Program Files\Git\cmd\git.exe' config --system --add safe.directory '*'

Remove-Item -Recurse -Force $dl
'IMAGE-OK'
