# Test-Checks.ps1 - checks the additions of 1.18 without changing Windows: time limits and the common hint for skipped checks
# (SYS-SKIPPED), winget output, component store state, file system state, hidden storage users, backup hint, Extended Security
# Updates of Windows 10 and the new security points. DISM, winget and chkdsk are never started. Usage: pwsh ./tests/Test-Checks.ps1
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '..'
$TestData = Join-Path ([IO.Path]::GetTempPath()) 'wintidy-checkstest'
Remove-Item $TestData -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $TestData | Out-Null
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'WinTidy.ps1'), [ref]$null, [ref]$null)
$Script:Lang = 'en'; $Script:De = $null
foreach ($f in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Parent -is [System.Management.Automation.Language.NamedBlockAst] -and $n.Parent.Parent -eq $ast }, $false)) { . ([scriptblock]::Create($f.Extent.Text)) }
foreach ($a in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and $n.Parent.Parent -eq $ast -and $n.Left.Extent.Text -match '^\$Script:(DefaultConfig|Friendly|BackupPrograms)$' }, $false)) { . ([scriptblock]::Create($a.Extent.Text)) }
$Script:Rules = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.ConvertExpressionAst] -and $n.Child -is [System.Management.Automation.Language.HashtableAst] -and $n.Extent.Text -match "^\[pscustomobject\]@\{ Id = '[A-Z]+-[A-Z0-9-]+'; Kategorie" }, $true) | ForEach-Object { & ([scriptblock]::Create($_.Extent.Text)) })
$Script:Cfg = @{}; foreach ($k in $Script:DefaultConfig.Keys) { $Script:Cfg[$k] = $Script:DefaultConfig[$k] }
$Script:DataDir = $TestData; $Script:RunsDir = Join-Path $TestData 'runs'; $Script:Cache = @{}; $Script:IsAdmin = $true; $Script:LastContext = $null
$Deep = $false; $Rule = $null
# Own folders instead of those of the PC: the result must not depend on the PC, and on Linux these variables are empty
$env:LOCALAPPDATA = Join-Path $TestData 'Local'; $env:APPDATA = Join-Path $TestData 'Roaming'; $env:USERPROFILE = Join-Path $TestData 'User'; $env:ProgramData = Join-Path $TestData 'ProgramData'
$env:windir = Join-Path $TestData 'Windows'; $env:SystemDrive = 'C:'

$fail = 0
function Check([string]$Name, [bool]$Cond, $Detail = '') { if ($Cond) { Write-Host "OK     $Name" -ForegroundColor Green } else { $script:fail++; Write-Host "FAILED $Name  $Detail" -ForegroundColor Red } }
function Rule([string]$Id) { $Script:Rules | Where-Object Id -eq $Id }
function Run([string]$Id) { , @(& (Rule $Id).Detect | Where-Object { $_ }) }
function New-Res($Code, $Text, $Zeit = $false) { [pscustomobject]@{ Zeitlimit = $Zeit; ExitCode = $Code; Ausgabe = $Text; Fehlerausgabe = '' } }
$Script:Res = New-Res 0 ''; $Script:Arg = ''; $Script:Busy = $false
function Invoke-ProcessLimited([string]$Exe, [string]$Argumente, [int]$TimeoutSec, [System.Text.Encoding]$Kodierung = $null) { $Script:Arg = $Argumente; if ($Script:Res -is [string]) { throw $Script:Res }; $Script:Res }
function Test-ServicingBusy { $Script:Busy }
function Get-WingetPath { 'C:\winget.exe' }
function Get-WtContext { [pscustomobject]@{ AnderesKonto = $false } }

# 1) winget: list, everything up to date, time limit, error
$el = [string][char]0x2026
$liste = @("`r   - `r   \ `rName              ID                    Version  Available", ('-' * 60), "Zoom Workplace    Zoom.Zoom             6.1.0    6.2.0", "Caf$([char]0xE9) Tool         Cafe.Tool             1.0      1.1", "Long name         Some.Very.Long.Id$el    1.0      2.0", '3 upgrades available.') -join "`r`n"
$Script:Res = New-Res 0 $liste
$u = @(Get-WingetUpgrades)
Check 'winget: programs, IDs and versions are read; a shortened ID is left out' ($u.Count -eq 2 -and $u[0].Id -eq 'Zoom.Zoom' -and $u[0].Alt -eq '6.1.0' -and $u[0].Neu -eq '6.2.0' -and $u[1].Id -eq 'Cafe.Tool') (($u | ForEach-Object { "$($_.Id)/$($_.Neu)" }) -join ', ')
$Script:Cfg.WingetExclude = @('Zoom'); $i = Run 'APP-UPDATES'; $Script:Cfg.WingetExclude = @()
Check 'winget: excluded programs are not offered' ($i.Count -eq 1 -and $i[0].Data -eq 'Cafe.Tool')
$Script:Res = New-Res -1978335189 'No applicable upgrade found.'; $Script:Cache = @{}
Check 'winget: "nothing to update" is not an error' ((Run 'APP-UPDATES').Count -eq 0 -and -not (Get-NotChecked 'APP-UPDATES'))
$Script:Res = New-Res $null '' $true; $Script:Cache = @{}; $i = Run 'APP-UPDATES'; $s = Run 'SYS-SKIPPED'
Check 'winget: time limit -> no finding, reason shown' ($i.Count -eq 0 -and $s.Count -eq 1 -and $s[0].Label -match 'not finished after 3 minutes' -and $s[0].Schluessel -eq 'skipped-APP-UPDATES') $s.Label
$Script:Res = New-Res -1978335217 'Failed when opening source(s)'; $Script:Cache = @{}; $null = Run 'APP-UPDATES'; $s = Run 'SYS-SKIPPED'
Check 'winget: error (e.g. no internet) is named with its code' ($s.Count -eq 1 -and $s[0].Label -match '0x8A15000F') $s.Label

# 2) Component store
foreach ($c in @(@('No component store corruption detected.', 'Healthy'), @('The component store is repairable.', 'Repairable'), @('The component store cannot be repaired.', 'NonRepairable'))) {
    $Script:Res = New-Res 0 $c[0]; $Script:Cache = @{}; $h = Get-ComponentStoreHealth
    Check "Component store: $($c[1])" ($h -eq $c[1] -and $Script:Arg -match 'CheckHealth /English') $h
}
$Script:Res = New-Res 0 'No component store corruption detected.'; Check 'Healthy: nothing offered' ((Run 'SYS-INTEGRITY').Count -eq 0)
$Script:Res = New-Res 0 'The component store is repairable.'; Check 'Damaged: DISM and SFC offered' ((Run 'SYS-INTEGRITY').Count -eq 2)
$Script:Busy = $true; $Script:Arg = ''; $Script:Cache = @{}; $i = Run 'SYS-INTEGRITY'; $s = Run 'SYS-SKIPPED'; $Script:Busy = $false
Check 'Windows installs updates: DISM not started, reason shown' ($i.Count -eq 0 -and $Script:Arg -eq '' -and $s[0].Label -match 'installing updates') $s.Label
$Script:Res = 'cannot start'; $Script:Cache = @{}; $null = Run 'SYS-INTEGRITY'; Check 'DISM does not start: reason shown' ((Run 'SYS-SKIPPED')[0].Label -match 'cannot start')
$Script:Cache = @{}; Check 'Nothing skipped: no hint' ((Run 'SYS-SKIPPED').Count -eq 0)
Check 'The common hint is the last check of the normal scan' (@($Script:Rules | Where-Object Standard)[-1].Id -eq 'SYS-SKIPPED')
$Rule = @('APP-UPDATES'); $sel = @(Get-SelectedRules | ForEach-Object Id); $Rule = $null
Check '-Rule APP-UPDATES also shows why it was skipped' ($sel -contains 'SYS-SKIPPED' -and $sel.Count -eq 2) ($sel -join ',')
$Script:Res = New-Res 3010 ''; $m = ''; try { Invoke-DismAction '/x' } catch { $m = $_.Exception.Message }
Check 'DISM action: "restart needed" counts as done, no hidden restart prompt' ($m -eq '' -and $Script:Arg -match '/NoRestart') $m
foreach ($c in @(@((New-Res $null '' $true), 'did not finish'), @((New-Res 1726 ''), '1726'))) { $Script:Res = $c[0]; $m = ''; try { Invoke-DismAction '/x' } catch { $m = $_.Exception.Message }; Check "DISM action fails visibly ($($c[1]))" ($m -match $c[1]) $m }

# 3) File system
function Get-DamagedVolumes { [pscustomobject]@{ LW = 'E'; Zustand = 'SpotFix' } }
$Script:Scans = @(); $Script:ScanRes = 'NoErrorsFound'
function Get-VolumeInfo { @([pscustomobject]@{ LW = 'C'; FS = 'NTFS' }, [pscustomobject]@{ LW = 'E'; FS = 'NTFS' }, [pscustomobject]@{ LW = 'F'; FS = 'exFAT' }) }
function Get-VolumeScanResult([string]$Laufwerk, [int]$TimeoutSec = 1800) { $Script:Scans += $Laufwerk; $Script:ScanRes }
$i = Run 'SYS-FSCHECK'
Check 'File system: marked drive is shown without a scan' ($i.Count -eq 1 -and $i[0].Data.Stufe -eq 'warn' -and $i[0].Label -match 'chkdsk E: /spotfix' -and $Script:Scans.Count -eq 0) $i.Label
$Deep = $true; $Script:Cache = @{}; $i = Run 'SYS-FSCHECK'
Check '-Deep: scans only NTFS drives that are not marked yet' (($Script:Scans -join '') -eq 'C' -and $i.Count -eq 1)
$Script:ScanRes = $null; $Script:Cache = @{}; $null = Run 'SYS-FSCHECK'; $s = Run 'SYS-SKIPPED'; $Deep = $false
Check '-Deep: scan not finished in time -> reason shown' ($s.Count -eq 1 -and $s[0].Label -match '30 minutes') $s.Label

# 4) Hidden storage users (real files in the temp folder)
$alt = @{ L = $env:LOCALAPPDATA; A = $env:APPDATA; U = $env:USERPROFILE }
try {
    $env:LOCALAPPDATA = Join-Path $TestData 'Local'; $env:APPDATA = Join-Path $TestData 'Roaming'; $env:USERPROFILE = Join-Path $TestData 'User'
    foreach ($d in 'Local\npm-cache', 'Local\Docker\wsl\disk', 'Local\pip\Cache', 'Roaming\Apple Computer\MobileSync\Backup') { New-Item -ItemType Directory -Force (Join-Path $TestData $d) | Out-Null }
    [IO.File]::WriteAllBytes((Join-Path $TestData 'Local\npm-cache\a'), (New-Object byte[] 3MB)); [IO.File]::WriteAllBytes((Join-Path $TestData 'Local\pip\Cache\a'), (New-Object byte[] 100KB))
    [IO.File]::WriteAllBytes((Join-Path $TestData 'Local\Docker\wsl\disk\docker_data.vhdx'), (New-Object byte[] 5MB)); [IO.File]::WriteAllBytes((Join-Path $TestData 'Roaming\Apple Computer\MobileSync\Backup\a'), (New-Object byte[] 4MB))
    function Get-DirSize([string]$Path) { [int64]((Get-ChildItem -LiteralPath $Path -Recurse -File -Force | Measure-Object Length -Sum).Sum) }
    function Test-DebloatUserHive { $true }
    # The Linux distributions of this PC come from the registry: only the files of this test count here
    $h = @(Get-HiddenStorage 1MB | Where-Object { $_.Pfad -like "$TestData*" })
    Check 'Hidden storage: Docker, phone backup and npm found (largest first), small cache not' (($h.Name -join ',') -eq 'Docker,iPhone/iPad,npm') ($h.Name -join ',')
    $Script:Cfg.HiddenStorageMinMB = 1; $i = @((Run 'CLN-HIDDENBIG') | Where-Object { $_.Technik -like "$TestData*" })
    Check 'Hidden storage: only shown, names the cleanup command, counts no bytes as freeable' ($i.Count -eq 3 -and -not (Rule 'CLN-HIDDENBIG').Fix -and ($i.Label -join ' ') -match 'npm cache clean --force' -and ($i | Measure-Object Bytes -Sum).Sum -eq 0) ($i.Label -join ' | ')
} finally { $env:LOCALAPPDATA = $alt.L; $env:APPDATA = $alt.A; $env:USERPROFILE = $alt.U }

# 5) Backup
$Script:Apps = @()
function Get-InstalledApps { $Script:Apps }
foreach ($n in 'Macrium Reflect Home', 'Veeam Agent for Microsoft Windows', 'Synology Drive Client', 'Google Drive') { if ($n -notmatch $Script:BackupPrograms) { Check "Backup program recognized: $n" $false } }
Check 'Backup: similar names are not mistaken for backup programs' (-not (@('iCloud Outlook', 'Arquivo Viewer', 'NVIDIA Graphics Driver', 'PC Manager') | Where-Object { $_ -match $Script:BackupPrograms }))
$Script:Zeichen = @(); $echt = ${function:Get-BackupSigns}
function Get-BackupSigns { $Script:Zeichen }
$i = Run 'SEC-BACKUP'; Check 'Backup: none found -> neutral hint, no warning' ($i.Count -eq 1 -and $i[0].Data.Stufe -eq '' -and $i[0].Schluessel -eq 'backup-none')
$Script:Zeichen = @('Macrium Reflect'); $i = Run 'SEC-BACKUP'; Check 'Backup: found -> ok' ($i[0].Data.Stufe -eq 'ok' -and $i[0].Label -match 'Macrium')
${function:Get-BackupSigns} = $echt; $Script:Apps = @([pscustomobject]@{ DisplayName = 'Duplicati 2' })
Check 'Backup: installed program is recognized' (@(Get-BackupSigns) -contains 'Duplicati 2')

# 6) Windows 10 with Extended Security Updates
$Script:Cv = $null
function Get-ItemProperty { param($Path, $LiteralPath, $Name, $ErrorAction) if ("$Path" -match 'Windows NT\\CurrentVersion$') { $Script:Cv } else { $null } }
function Get-CimInstance { }
foreach ($c in @(@('19045', 6456, $false, '2025-10-14'), @('19045', 6466, $false, '2025-10-14'), @('19045', 6575, $true, '2027-10-12'), @('26200', 9000, $false, '2027-10-12'))) {
    $Script:Cv = [pscustomobject]@{ CurrentBuild = $c[0]; EditionID = 'Core'; DisplayVersion = '22H2'; UBR = $c[1] }; $Script:Cache = @{}
    $wi = Get-WindowsSupportInfo
    Check "Support end: $($c[0]).$($c[1]) -> $($c[3])" ($wi.Esu -eq $c[2] -and $wi.Ende.ToString('yyyy-MM-dd') -eq $c[3]) "$($wi.Esu) $($wi.Ende)"
}
# Both stay replaced: the next section must not depend on the PC the test runs on

# 7) New security points: only shown if really switched off
function Get-WindowsSupportInfo { [pscustomobject]@{ Build = '26200'; Version = 'W11'; Ende = $null; Esu = $false; TageSeitUpdate = 1; WuDeaktiviert = $false } }
function Get-OtherSecurityProducts([string]$Class) { @('X') }
$Script:Pw = $false; $Script:Smb = $false; $Script:Re = $true; $Script:Sw = [pscustomobject]@{ SmartScreenAus = $false; TreiberSperrlisteAus = $false }
function Test-PlainAutoLogonPassword { $Script:Pw }
function Test-Smb1Active { $Script:Smb }
function Get-RecoveryEnvironmentState { $Script:Re }
function Get-ProtectionSwitches { $Script:Sw }
$neu = 'autologon-password', 'smb1-active', 'winre-off', 'smartscreen-off', 'driver-blocklist-off'
$alle = { @((Run 'SEC-CHECKS') + (Run 'SEC-HEALTH') + (Run 'SYS-TWEAKS') | Where-Object { $neu -contains $_.Schluessel }) }
Check 'Security: nothing switched off -> no new points' ((& $alle).Count -eq 0)
$Script:Re = $null; Check 'Security: recovery environment unknown -> no point' ((& $alle).Count -eq 0)
$Script:Pw = $true; $Script:Smb = $true; $Script:Re = $false; $Script:Sw = [pscustomobject]@{ SmartScreenAus = $true; TreiberSperrlisteAus = $true }
$i = @(& $alle); Check 'Security: all five points as warnings' ($i.Count -eq 5 -and @($i | Where-Object { $_.Data.Stufe -ne 'warn' }).Count -eq 0) ($i.Schluessel -join ',')

# 8) Free space trend, score and removed rules
$t0 = (Get-Date).AddDays(-30)
function Pt($Tag, $Gb) { [pscustomobject]@{ Zeit = $t0.AddDays($Tag); FreiGB = $Gb } }
$tr = Get-FreeSpaceTrend @((Pt 0 90), (Pt 7 76), (Pt 14 62), (Pt 21 48), (Pt 28 34))
Check 'Free space: steady loss of 2 GB per day -> full in 17 days' ($tr.GBProTag -eq 2 -and $tr.TageBisVoll -eq 17) "$($tr.GBProTag) $($tr.TageBisVoll)"
Check 'Free space: one big installation is no trend' ($null -eq (Get-FreeSpaceTrend @((Pt 0 200), (Pt 7 200), (Pt 14 80), (Pt 21 80), (Pt 28 80), (Pt 30 80))))
Check 'Free space: one big installation with small losses around it is no trend' ($null -eq (Get-FreeSpaceTrend @((Pt 0 200), (Pt 7 199.8), (Pt 14 199.6), (Pt 21 80), (Pt 28 79.8), (Pt 30 79.6))))
Check 'Free space: too few or too close measurements -> no statement' ($null -eq (Get-FreeSpaceTrend @((Pt 0 90), (Pt 20 10))) -and $null -eq (Get-FreeSpaceTrend @((Pt 0 90), (Pt 1 80), (Pt 2 70), (Pt 3 60), (Pt 4 50))))
$Script:Exclusions = @()
function New-Snap($Autostart, $Fehler, $Harmlos) { [pscustomobject]@{ Laufwerke = @(); Boot = [pscustomobject]@{ Mittel5 = $null }; Autostart = [pscustomobject]@{ Aktiv = @($Autostart).Count; Verwaist = 0; Liste = @($Autostart | ForEach-Object { [pscustomobject]@{ Name = $_; Ziel = ''; Aktiv = $true; Zustand = 'ok'; Art = 'Registry'; Ort = 'HKCU Run' } }) }; Ereignisse = [pscustomobject]@{ FehlerSystem7T = $Fehler; FehlerAnwendung7T = 0; Harmlos7T = $Harmlos }; Treiber = [pscustomobject]@{ Duplikate = 0; Geistergeraete = 300 }; Speicher = [pscustomobject]@{ PapierkorbBytes = 0 }; Sicherheit = [pscustomobject]@{ SecureBoot = $true; DefenderEchtzeit = $true; AusfuehrungsrichtlinieCU = 'RemoteSigned' } } }
$viele = @(1..11 | ForEach-Object { "Program $_" })
Check 'Score: old device entries and harmless Windows events cost nothing' ((Get-HealthScore (New-Snap @() 60 55)).Wert -eq 100)
Check 'Score: real errors still count' ((Get-HealthScore (New-Snap @() 60 0)).Wert -eq 97)
Check 'Score: 11 startup programs cost points, protected ones do not count' ((Get-HealthScore (New-Snap $viele 0 0)).Wert -eq 95 -and (Get-HealthScore (New-Snap (@($viele | Select-Object -First 9) + 'SecurityHealth' + 'OneDrive') 0 0)).Wert -eq 100)
Check 'Pure registry cleaning without benefit is gone' (-not (Rule 'STA-APPROVED-ORPHAN') -and -not (Rule 'CLN-WINSXS-INFO'))

# Orphaned entries: 'fehlt' only if the file clearly does not exist (startup entries are removed and services disabled because of it)
$echt = (Get-Command Test-DriveExists).ScriptBlock
function Test-DriveExists { $true }
Check 'Target: a missing file is missing' ((Get-TargetState 'C:\wintidy-does-not-exist\app.exe') -eq 'fehlt')
foreach ($p in 'C:\Tool\app.exe" -x', 'C:\Tool\a|b.exe', 'C:\Tool\a*.exe', "C:\Tool\a$([char]7).exe") { Check "Target: a path that cannot be checked is not missing ($($p -replace '[^ -~]', '.'))" ((Get-TargetState $p) -eq 'unbekannt') (Get-TargetState $p) }
Check 'Target: network paths are never missing' ((Get-TargetState '\\nas\tools\app.exe') -eq 'unbekannt')
if ($PSVersionTable.PSEdition -eq 'Desktop' -or $IsWindows) {
    $dir = Join-Path $TestData 'Tool [1]'; New-Item -ItemType Directory -Force $dir | Out-Null; [IO.File]::WriteAllText((Join-Path $dir 'svc.exe'), 'x')
    Check 'Target: an existing file is found, also without .exe and with brackets' ((Get-TargetState (Join-Path $dir 'svc.exe')) -eq 'ok' -and (Get-TargetState (Join-Path $dir 'svc')) -eq 'ok')
}
${function:Test-DriveExists} = $echt
Check 'Command: without quotes and extension the end of the path is unclear -> no statement' ($null -eq (Resolve-CommandTarget 'C:\Program Files\Tool\svc -run') -and (Get-TargetState (Resolve-CommandTarget 'C:\Program Files\Tool\svc -run')) -eq 'unbekannt')
Check 'Command: quoted, unquoted with extension and interpreter as before' ((Resolve-CommandTarget '"C:\Program Files\Tool\a.exe" -x') -eq 'C:\Program Files\Tool\a.exe' -and (Resolve-CommandTarget 'C:\Program Files\Tool\a.exe -x') -eq 'C:\Program Files\Tool\a.exe' -and (Resolve-CommandTarget 'wscript.exe "C:\Tool\a.vbs"') -eq 'C:\Tool\a.vbs')

# Empty answers are remembered as well
$Script:Calls = 0
function Get-WinEvent { $Script:Calls++; throw 'no events' }
$Script:Cache = @{}; $null = Get-BootEvents; $null = Get-BootEvents; $null = Get-BootOffenders; $null = Get-BootOffenders
Check 'Empty answers are queried only once' ($Script:Calls -eq 2) $Script:Calls
Remove-Item function:Get-WinEvent
$Script:Cache = @{}

Remove-Item $TestData -Recurse -Force -ErrorAction SilentlyContinue
if ($fail) { Write-Host "$fail test(s) failed" -ForegroundColor Red; exit 1 } else { Write-Host 'All check tests passed' -ForegroundColor Green }
