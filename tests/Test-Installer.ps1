# Test-Installer.ps1 - end-to-end test of the setup program: install, start, self-update, reinstall, uninstall (data kept / deleted).
# It really installs WinTidy on the PC it runs on. Therefore only for throw-away machines (GitHub workflow): needs administrator
# rights and -OnThisPC, and refuses to run if WinTidy is already installed or has data here.
# Usage: .\installer\Build-Installer.ps1; .\tests\Test-Installer.ps1 -OnThisPC
param([switch]$OnThisPC)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$ps = Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
$app = Join-Path $env:ProgramFiles 'WinTidy'
$key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{301CFCAA-CFB7-4A84-8BBC-5C0FB569614F}_is1'
$data = @("$env:ProgramData\WinTidy", "$env:LOCALAPPDATA\WinTidy", "$env:APPDATA\WinTidy")
$links = @((Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'WinTidy.lnk'), (Join-Path ([Environment]::GetFolderPath('CommonDesktopDirectory')) 'WinTidy.lnk'))
$userLink = Join-Path ([Environment]::GetFolderPath('Desktop')) 'WinTidy.lnk'

if (-not $OnThisPC) { Write-Host 'SKIPPED This test installs and removes WinTidy on this PC. Start it with -OnThisPC on a test machine.' -ForegroundColor Yellow; exit 0 }
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { Write-Host 'FAILED needs administrator rights' -ForegroundColor Red; exit 1 }
foreach ($p in @($app, $key) + $data) { if (Test-Path -LiteralPath $p) { Write-Host "FAILED WinTidy is already on this PC: $p" -ForegroundColor Red; exit 1 } }

$fail = 0
function Check([string]$Name, [bool]$Cond, $Detail = '') { if ($Cond) { Write-Host "OK     $Name" -ForegroundColor Green } else { $script:fail++; Write-Host "FAILED $Name  $Detail" -ForegroundColor Red } }
$ver = (Select-String -LiteralPath "$root\WinTidy.ps1" -Pattern "^\`$Script:Version = '([^']+)'" | Select-Object -First 1).Matches[0].Groups[1].Value
$setup = Join-Path $root "dist\WinTidy-Setup-v$ver.exe"
$log = Join-Path $env:TEMP 'wintidy-setup.log'
function Invoke-Setup([string[]]$More) { $p = Start-Process -FilePath $setup -ArgumentList (@('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/LOG=`"$log`"") + $More) -PassThru -Wait; return $p.ExitCode }
function Invoke-Uninstall([string[]]$More) {
    $exe = Join-Path $app 'unins000.exe'
    $p = Start-Process -FilePath $exe -ArgumentList (@('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') + $More) -PassThru -Wait
    for ($i = 0; $i -lt 60 -and ((Test-Path -LiteralPath $exe) -or (Test-Path -LiteralPath $key)); $i++) { Start-Sleep -Milliseconds 500 }   # the uninstaller finishes in a copy of itself
    Start-Sleep -Seconds 1
    return $p.ExitCode
}
function Get-ShownVersion { [string](Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue).DisplayVersion }
function Get-Rel([string]$Dir) { @(Get-ChildItem -LiteralPath $Dir -Recurse -File -Force | ForEach-Object { $_.FullName.Substring($Dir.Length + 1) -replace '\\', '/' } | Sort-Object) }
function Test-SameFile([string]$A, [string]$B) { (Get-FileHash -LiteralPath $A).Hash -eq (Get-FileHash -LiteralPath $B).Hash }

# 0) A folder with another name is refused (the uninstaller must never clean up somebody else's folder)
$wrong = Join-Path $env:TEMP 'wt-other'
$code = Invoke-Setup @("/DIR=`"$wrong`"")
Check 'Setup refuses a folder that is not called WinTidy' ($code -ne 0 -and -not (Test-Path -LiteralPath (Join-Path $wrong 'WinTidy.ps1'))) "exit $code"

# 1) Install
$code = Invoke-Setup @('/TASKS=desktopicon')
Check 'Setup: exit code 0' ($code -eq 0) "exit $code"
$zip = [regex]::Match([IO.File]::ReadAllText("$root\.github\workflows\release.yml"), "\`$files = ([^\r\n]+)").Groups[1].Value
$want = @([regex]::Matches($zip, "'([^']+)'") | ForEach-Object { $_.Groups[1].Value }) + 'lang/de.psd1' | Sort-Object
$have = @(Get-Rel $app | Where-Object { $_ -notmatch '^unins\d+\.(exe|dat|msg)$' -and $_ -ne 'wintidy.ico' })
Check 'Same files as in the release ZIP' ($want.Count -ge 12 -and ($want -join '|') -eq ($have -join '|')) "ZIP: $($want -join ', ') / installed: $($have -join ', ')"
Check 'Files unchanged' (-not @($have | Where-Object { -not (Test-SameFile (Join-Path $app $_) (Join-Path $root $_)) }).Count)
Check 'Installed apps shows the version' ((Get-ShownVersion) -eq $ver) (Get-ShownVersion)
$sh = New-Object -ComObject WScript.Shell
Check 'Start menu and desktop shortcut start the installed app' (-not @($links | Where-Object { -not (Test-Path -LiteralPath $_) -or $sh.CreateShortcut($_).Arguments -notlike "*`"$app\WinTidy-App.ps1`"*" -or -not (Test-Path -LiteralPath $sh.CreateShortcut($_).TargetPath) }).Count)
$write = [Security.AccessControl.FileSystemRights]'WriteData, AppendData, Delete, ChangePermissions, TakeOwnership'
$open = @((Get-Acl -LiteralPath "$app\WinTidy.ps1").GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) | Where-Object { $_.AccessControlType -eq 'Allow' -and $_.IdentityReference.Value -in 'S-1-5-32-545', 'S-1-5-11', 'S-1-1-0', 'S-1-5-4' -and ($_.FileSystemRights -band $write) })
Check 'Normal users cannot change the scripts' (-not $open.Count)

# 2) The installed engine and the installed app start
$out = @(& $ps -NoProfile -ExecutionPolicy Bypass -File "$app\WinTidy.ps1" -Mode Rules -Language en 2>&1 | ForEach-Object { "$_" })
Check 'Command line runs without errors' ($LASTEXITCODE -eq 0 -and ($out -match 'CLN-TEMP') -and -not ($out -match 'CategoryInfo')) (($out | Select-Object -First 5) -join ' / ')
$proc = Start-Process -FilePath $ps -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$app\WinTidy-App.ps1`"", '-NoElevate' -PassThru -WindowStyle Hidden
$title = ''
for ($i = 0; $i -lt 80 -and -not $proc.HasExited; $i++) { Start-Sleep -Milliseconds 500; $proc.Refresh(); $title = [string]$proc.MainWindowTitle; if ($title -like 'WinTidy*') { break } }
Check 'The app opens its window' ($title -like 'WinTidy*') "title '$title', ended: $($proc.HasExited)"
if (-not $proc.HasExited) {
    $code = Invoke-Setup @()
    Check 'Setup does not replace files while the app is open' ($code -ne 0) "exit $code"
    Stop-Process -Id $proc.Id -Force; $proc.WaitForExit()
}

# 3) Self-update of the installed copy with the real latest release from GitHub (pretends to be an old version)
$up = @(& $ps -NoProfile -ExecutionPolicy Bypass -Command ". '$app\WinTidy.ps1' -Language en; `$Script:Version = '1.0.0'; `$c = Invoke-GuiUpdateCheck; 'CHECK=' + `$c.Status + ' ' + `$c.Meldung; if (`$c.Status -eq 'NEU') { `$s = Invoke-GuiUpdateStage; 'STAGE=' + `$s.Status + ' ' + `$s.Meldung; `$a = Invoke-GuiUpdateApply; 'APPLY=' + `$a.Status + ' ' + `$a.Version + ' ' + `$a.Meldung }" 2>&1 | ForEach-Object { "$_" })
if ($up -match '^CHECK=FEHLER') { Write-Host "SKIPPED Self-update: GitHub not reachable or rate limit ($($up -join ' / '))" -ForegroundColor Yellow }
else {
    $now = (Select-String -LiteralPath "$app\WinTidy.ps1" -Pattern "^\`$Script:Version = '([^']+)'" | Select-Object -First 1).Matches[0].Groups[1].Value
    Check 'Self-update of the installed copy with the latest release' (@($up -match '^APPLY=OK').Count -eq 1) ($up -join ' / ')
    Check 'Installed apps shows the version of the update' ((Get-ShownVersion) -eq $now) "$(Get-ShownVersion) / $now"
}

# 4) Install over it: program files are replaced, own configuration stays
[IO.File]::WriteAllText("$app\WinTidy.config.json", '{ "TempAgeDays": 5 }')
[IO.File]::WriteAllText("$app\WinTidy.config.local.json", '{ "WingetExclude": ["Test"] }')
$code = Invoke-Setup @()
Check 'Setup over an existing installation' ($code -eq 0 -and (Test-SameFile "$app\WinTidy.ps1" "$root\WinTidy.ps1") -and (Get-ShownVersion) -eq $ver) "exit $code"
Check 'Own configuration is not overwritten' ([IO.File]::ReadAllText("$app\WinTidy.config.json") -match 'TempAgeDays' -and (Test-Path -LiteralPath "$app\WinTidy.config.local.json"))
Set-ItemProperty -LiteralPath $key -Name DisplayVersion -Value '99.0.0'
$code = Invoke-Setup @()
Check 'An unattended setup does not replace a newer version' ($code -ne 0) "exit $code"

# 5) Uninstall, data kept: program, shortcuts and entry are gone; data, own settings and foreign files stay
foreach ($d in $data) { New-Item -ItemType Directory -Force -Path $d | Out-Null; [IO.File]::WriteAllText((Join-Path $d 'keep.txt'), 'x') }
[IO.File]::WriteAllText("$app\foreign.docx", 'x'); [IO.File]::WriteAllText("$app\Added-By-Update.ps1", '1')
$s = $sh.CreateShortcut($userLink); $s.TargetPath = $ps; $s.Arguments = "-File `"$app\WinTidy-App.ps1`""; $s.Save()
$code = Invoke-Uninstall @()
Check 'Uninstaller: exit code 0, entry removed' ($code -eq 0 -and -not (Test-Path -LiteralPath $key)) "exit $code"
Check 'Only own settings and foreign files are left in the program folder' (((Get-Rel $app) -join '|') -eq 'foreign.docx|WinTidy.config.json|WinTidy.config.local.json') ((Get-Rel $app) -join '|')
Check 'All shortcuts are removed' (-not @($links + $userLink | Where-Object { Test-Path -LiteralPath $_ }).Count)
Check 'Data is kept by default' (-not @($data | Where-Object { -not (Test-Path -LiteralPath (Join-Path $_ 'keep.txt')) }).Count)
Remove-Item -LiteralPath "$app\foreign.docx"

# 6) Install again, uninstall with /DELETEDATA: nothing is left, a junction inside the data is not followed
$outside = Join-Path $env:TEMP 'wt-outside'; New-Item -ItemType Directory -Force -Path $outside | Out-Null; [IO.File]::WriteAllText("$outside\important.txt", 'x')
New-Item -ItemType Junction -Path "$env:LOCALAPPDATA\WinTidy\link" -Target $outside | Out-Null
$code = Invoke-Setup @()
Check 'Reinstall after uninstall' ($code -eq 0 -and (Test-Path -LiteralPath "$app\WinTidy.ps1")) "exit $code"
Check 'No desktop shortcut without the task' (-not (Test-Path -LiteralPath $links[1]))
$code = Invoke-Uninstall @('/DELETEDATA')
Check 'Uninstall with /DELETEDATA leaves nothing behind' ($code -eq 0 -and -not @(@($app, $key) + $data + $links | Where-Object { Test-Path -LiteralPath $_ }).Count) (@(@($app, $key) + $data + $links | Where-Object { Test-Path -LiteralPath $_ }) -join ', ')
Check 'Folders behind links are not touched' (Test-Path -LiteralPath "$outside\important.txt")
Remove-Item -LiteralPath $outside -Recurse -Force

# 7) Fresh installation, uninstall without options: an unchanged configuration is not left behind
$code = Invoke-Setup @()
$code2 = Invoke-Uninstall @()
Check 'Uninstall of an unchanged installation removes the program folder' ($code -eq 0 -and $code2 -eq 0 -and -not (Test-Path -LiteralPath $app)) "exit $code / $code2, left: $(if (Test-Path -LiteralPath $app) { (Get-Rel $app) -join ', ' })"

if ($fail) { Write-Host "$fail test(s) failed" -ForegroundColor Red; if (Test-Path -LiteralPath $log) { Get-Content -LiteralPath $log -Tail 25 }; exit 1 } else { Write-Host 'All installer tests passed' -ForegroundColor Green }
