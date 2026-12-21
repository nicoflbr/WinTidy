# New-Screenshots.ps1 - renders the pages of the app with made-up demo data as PNG files (README, design review).
# Nothing is measured or changed: the engine is not loaded, the window stays outside the screen, no data of this PC is shown.
# Usage: .\tools\New-Screenshots.ps1 -OutDir docs\images [-Theme Hell|Dunkel] [-Language en|de] [-Page Home,Recs] [-FullPage]
param([string]$OutDir = (Join-Path $PSScriptRoot '..\docs\images'), [string[]]$Theme = @('Hell', 'Dunkel'), [ValidateSet('en', 'de')][string]$Language = 'en',
    [string[]]$Page = @('Home', 'Recs', 'Debloat', 'Policies', 'Excl', 'History', 'Settings', 'Help', 'Busy', 'Result', 'Error'), [int]$Width = 1180, [int]$Height = 780, [double]$Scale = 1.5, [switch]$FullPage, [string]$AppFile = (Join-Path $PSScriptRoot '..\WinTidy-App.ps1'))
$ErrorActionPreference = 'Stop'
$Page = @($Page -split ','); $Theme = @($Theme -split ',')   # powershell -File passes a list as one text
[Threading.Thread]::CurrentThread.CurrentCulture = $(if ($Language -eq 'de') { 'de-DE' } else { 'en-US' })
$app = (Resolve-Path -LiteralPath $AppFile).Path
$ShotDir = [IO.Path]::GetFullPath($(if ([IO.Path]::IsPathRooted($OutDir)) { $OutDir } else { Join-Path (Get-Location).Path $OutDir }))
New-Item -ItemType Directory -Force -Path $ShotDir | Out-Null
$src = [IO.File]::ReadAllText($app)
function Edit-Source([string]$Old, [string]$New) { if ($script:src.IndexOf($Old) -lt 0) { throw "Not found in the app: $Old" }; $script:src = $script:src.Replace($Old, $New) }
$lit = "'" + (Split-Path $app).Replace("'", "''") + "'"
Edit-Source '$PSScriptRoot' $lit
Edit-Source "Global\WinTidyApp" ('Local\WinTidyShots' + $PID)
Edit-Source "Join-Path `$env:APPDATA 'WinTidy\app-einstellungen.json'" "Join-Path `$env:TEMP 'wintidy-shots-no-settings.json'"
Edit-Source "`$Script:Lang = 'en'; `$Script:De = `$null; `$Script:LangMode = 'Auto'" "`$Script:Lang = 'en'; `$Script:De = `$null; `$Script:LangMode = '$Language'"
Edit-Source 'if (-not $IsAdmin -and -not $NoElevate) {' '$IsAdmin = $true; if ($false) {'
Edit-Source '$Win.Add_Loaded({' '$null = ({'
Edit-Source '    if ($State.Busy) { return $false }' '    return $true   # demo: never start the engine'
Edit-Source 'try { [void]$Win.ShowDialog() }' 'try { Invoke-Shots }'

function Get-DemoItem([string]$Label, [double]$MB = 0, [bool]$Selected = $true, [string]$Level = '', [string]$Area = '') { [pscustomobject]@{ Label = $Label; Bytes = $MB * 1MB; Selected = $Selected; Vorauswahl = $Selected; Schluessel = $Label; Stufe = $Level; Bereich = $Area; Wertung = ''; Technik = '' } }
function Get-DemoFinding([string]$Id, [string]$Category, [string]$Risk, [string]$Title, [string]$Text, $Items, [bool]$Fixable = $true) { [pscustomobject]@{ Id = $Id; Kategorie = $Category; Gruppe = $null; Risiko = $Risk; Titel = $Title; Text = $Text; Items = @($Items); Bytes = [double](@($Items) | Measure-Object Bytes -Sum).Sum; Fixbar = $Fixable; Gesperrt = ''; Dauer = ''; Warum = ''; Seite = '' } }
function Get-DemoMetric([string]$Id, [string]$Name, [string]$Before, [string]$After, [string]$Delta, [string]$Rating, [string]$Text) { [pscustomobject]@{ Id = $Id; Kennzahl = $Name; Vorher = 1; Nachher = 1; VorherText = $Before; NachherText = $After; DeltaText = $Delta; Bewertung = $Rating; BewertungText = $Text; Unsicher = $false; Hinweis = '' } }
function Set-DemoData {
    $t0 = [datetime]'2026-10-05T09:10:00'
    $scores = 71, 73, 72, 84, 86, 85, 88, 91
    $State.Version = 'Demo'; $State.EngineOk = $true; $State.ScanTime = Get-Date
    $UI.VersionText.Text = (T 'Version {0}' (Select-String -LiteralPath (Join-Path $AppRoot 'WinTidy.ps1') -Pattern "^\`$Script:Version = '([^']+)'").Matches[0].Groups[1].Value)
    $UI.AboutText.Text = 'WinTidy'
    $State.Snapshot = [pscustomobject]@{ Zeit = $t0.AddDays(56); Admin = $true
        Score = [pscustomobject]@{ Wert = 91; Abzuege = @([pscustomobject]@{ Punkte = 5; Grund = '14 programs start together with Windows'; Id = 'STA'; Fest = $false }, [pscustomobject]@{ Punkte = 4; Grund = 'BIOS is more than three years old'; Id = 'BIO'; Fest = $false }); Ausgeschlossen = @() }
        Boot = [pscustomobject]@{ Mittel5 = 21400 }; Autostart = [pscustomobject]@{ Aktiv = 14 }
        Laufwerke = @([pscustomobject]@{ LW = $env:SystemDrive.Substring(0, 1); FreiGB = 312; FreiProzent = 65; GroesseGB = 476 }) }
    $State.Findings = @(
        (Get-DemoFinding 'CLN-TEMP' 'Speicher' 'Niedrig' 'Old temporary files' 'Left over by programs and installers and not used for more than seven days.' @((Get-DemoItem 'Temporary files of your account' 2310), (Get-DemoItem 'Temporary files of Windows' 940))),
        (Get-DemoFinding 'CLN-WINCLEAN' 'Speicher' 'Niedrig' 'Leftovers of Windows updates' 'Windows keeps old versions of updated components. Its own cleanup removes them.' @(Get-DemoItem 'Windows Update cleanup' 1870)),
        (Get-DemoFinding 'STA-HEAVY' 'Autostart' 'Mittel' 'Programs that slow down the start' 'These programs start with Windows and measurably delay it. You can still open them at any time.' @((Get-DemoItem 'Music player (delays the start by 3.1 s)'), (Get-DemoItem 'Game launcher (delays the start by 2.4 s)'), (Get-DemoItem 'Printer assistant (delays the start by 1.2 s)' 0 $false))),
        (Get-DemoFinding 'SYS-GHOST' 'System' 'Hoch' 'Entries of devices that are no longer connected' 'Old entries of USB sticks and monitors. Select each entry individually.' @((Get-DemoItem 'USB stick 32 GB' 0 $false), (Get-DemoItem 'Old monitor' 0 $false))),
        (Get-DemoFinding 'SEC-CHECKS' 'Sicherheit' 'Info' 'Security' '' @(Get-DemoItem 'The BIOS is from 2022. Check the website of the manufacturer for an update.' 0 $false 'warn') $false),
        (Get-DemoFinding 'HW-COOLING' 'Hardware' 'Info' 'Cooling and drives' '' @((Get-DemoItem 'Processor 46 °C at idle, no throttling in the last 30 days' 0 $false 'ok'), (Get-DemoItem 'SSD: 4 % of its lifetime used, 38 °C' 0 $false 'ok'), (Get-DemoItem 'The monitor runs at 60 Hz but supports 144 Hz' 0 $false 'warn')) $false))
    $metrics = @((Get-DemoMetric 'BootMs' 'Start until the desktop is ready' '34.2 s' '21.4 s' '-12.8 s' 'besser' 'better'), (Get-DemoMetric 'Autostart' 'Startup programs' '23' '14' '-9' 'besser' 'better'), (Get-DemoMetric 'Ram' 'Memory in use at idle' '6.8 GB' '5.9 GB' '-0.9 GB' 'besser' 'better'), (Get-DemoMetric 'Platte' 'Drive activity at idle' '2.1 %' '2.0 %' '-0.1 %' '=' 'about the same'))
    $State.Effect = [pscustomobject]@{ Urteil = 'besser'; BootHinweis = ''; Metriken = $metrics }
    $State.EffectText = 'Yes: 3 of 4 key figures improved.'; $State.EffectCount = 8
    $runs = @([pscustomobject]@{ Zeit = $t0.AddDays(20); Lauf = '20261025-091000'; Umkehrbar = 7; RueckgaengigAm = $null; Zusammenfassung = [pscustomobject]@{ OK = 18; ScoreVorher = 72; ScoreNachher = 84 } })
    $boots = @(0..34 | ForEach-Object { [pscustomobject]@{ Zeit = $t0.AddDays($_ * 1.6); GesamtMs = $(if ($_ * 1.6 -lt 20) { 33000 + 2600 * [math]::Sin($_ * 1.9) } else { 21800 + 1500 * [math]::Sin($_ * 2.3) }); NachDesktopMs = 9000 } })
    $perf = @(0..7 | ForEach-Object { [pscustomobject]@{ Zeit = $t0.AddDays($_ * 8); Werte = [pscustomobject]@{ Autostart = $(if ($_ -lt 3) { 23 } else { 14 }); Ram = @(6.8, 6.9, 6.8, 6.1, 6.0, 6.0, 5.9, 5.9)[$_]; Platte = @(2.1, 2.3, 2.0, 2.2, 1.9, 2.0, 2.1, 2.0)[$_] } } })
    $defs = @(@('BootMs', 'Start until the desktop is ready', 's', 1, $true), @('Autostart', 'Startup programs', '', 0, $false), @('Ram', 'Memory in use at idle', 'GB', 1, $false), @('Platte', 'Drive activity at idle', '%', 1, $false) | ForEach-Object { [pscustomobject]@{ Id = $_[0]; Titel = $_[1]; Einheit = $_[2]; Stellen = $_[3]; Boot = $_[4]; Hinweis = '' } })
    $State.History = [pscustomobject]@{ Defs = $defs; Effekt = $State.Effect; Kopfzeile = $State.EffectText; Laeufe = $runs; Boots = $boots; Perf = $perf; Report = ''; DataDir = ''
        Scores = @(0..7 | ForEach-Object { [pscustomobject]@{ Zeit = $t0.AddDays($_ * 8); Label = 'scan'; Wert = $scores[$_] } }) }
    $State.DebloatScanned = $true; $State.DebloatFindings = @(
        (Get-DemoFinding 'DBL-ADS' 'System' 'Niedrig' 'Ads and suggestions in Windows' 'Turns off tips, app suggestions and advertising in the Start menu, on the lock screen and in the settings.' @((Get-DemoItem 'App suggestions in the Start menu'), (Get-DemoItem 'Tips and ads on the lock screen'), (Get-DemoItem 'Suggested content in the settings'))),
        (Get-DemoFinding 'DBL-APPS-PROMO' 'Programme' 'Mittel' 'Preinstalled advertising apps' 'Apps that were installed without you asking for them. You can get them back from the Store.' @((Get-DemoItem 'Candy game' 0 $false), (Get-DemoItem 'Streaming app' 0 $false))))
    foreach ($f in $State.DebloatFindings) { $f.Seite = 'Debloat' }
    $State.PolicyTime = $t0.AddDays(56); $State.Policy = [pscustomobject]@{ Hinweise = @(); MdmAnzahl = 42
        Befunde = @(
            [pscustomobject]@{ Art = 'Konflikt'; Stufe = 'krit'; Quelle = 'GPO + Intune'; Titel = 'Screen lock: two different values'; Text = 'The GPO sets 15 minutes, Intune sets 5 minutes. Which one wins depends on the order.'; Gpos = @('Client Security'); Details = @('GPO: 900 seconds', 'Intune: 300 seconds') },
            [pscustomobject]@{ Art = 'Doppelt'; Stufe = 'warn'; Quelle = 'GPO'; Titel = 'Drive mapping H: exists twice'; Text = 'Two GPOs map the same drive to the same share.'; Gpos = @('Drives Office', 'Drives All'); Details = @() })
        Zaehler = [pscustomobject]@{ Konflikt = 1; Doppelt = 1; Startzeit = 0; Ladezeit = 0; Bremse = 0; Intune = 1 }
        Gpos = @(1..9 | ForEach-Object { [pscustomobject]@{ Wirksam = $true } })
        Zeiten = [pscustomobject]@{ Quelle = 'Log'; Start = [pscustomobject]@{ Anzahl = 6; MedianSek = 3.4; MaxSek = 6.1 }; Anmeldung = [pscustomobject]@{ Anzahl = 8; MedianSek = 2.2; MaxSek = 4.8 }; Hintergrund = $null; Erweiterungen = @([pscustomobject]@{ Name = 'Drive Maps'; MedianMs = 820; Gpos = @('Drives Office', 'Drives All') }) } }
    $State.Exclusions = @([pscustomobject]@{ Art = 'Objekt'; Regel = 'STA-HEAVY'; Schluessel = 'Cloud storage'; Anzeige = 'Cloud storage'; Titel = 'Programs that slow down the start'; Zeit = $t0.AddDays(30).ToString('s'); Aktuell = $true })
}
function Wait-Ui { $fr = New-Object System.Windows.Threading.DispatcherFrame; [void]$Win.Dispatcher.BeginInvoke([System.Windows.Threading.DispatcherPriority]::ApplicationIdle, [Action] { $fr.Continue = $false }.GetNewClosure()); [System.Windows.Threading.Dispatcher]::PushFrame($fr) }
function Save-Shot([string]$File) {
    $root = $Win.Content; $w = $root.ActualWidth; $h = $root.ActualHeight
    $dv = New-Object System.Windows.Media.DrawingVisual; $dc = $dv.RenderOpen(); $rect = New-Object System.Windows.Rect 0, 0, $w, $h
    $dc.DrawRectangle($Win.Resources['Bg'], $null, $rect); $vb = New-Object System.Windows.Media.VisualBrush $root; $vb.ViewboxUnits = 'Absolute'; $vb.Viewbox = $rect; $dc.DrawRectangle($vb, $null, $rect); $dc.Close()
    $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap ([int]($w * $Scale)), ([int]($h * $Scale)), (96 * $Scale), (96 * $Scale), ([System.Windows.Media.PixelFormats]::Pbgra32); $bmp.Render($dv)
    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $fs = [IO.File]::Create($File); try { $enc.Save($fs) } finally { $fs.Dispose() }
}
function Invoke-Shots {
    $Win.WindowStartupLocation = 'Manual'; $Win.Left = -12000; $Win.Top = 0; $Win.ShowInTaskbar = $false; $Win.ShowActivated = $false
    $Win.WindowStyle = 'None'; $Win.ResizeMode = 'NoResize'; $Win.MaxHeight = 6000; $Win.Width = $Width; $Win.Height = $(if ($FullPage) { 2600 } else { $Height })
    $Win.Show(); Set-DemoData
    Update-Banners; Update-Home; Update-EffectCard; Build-Recs; Build-Debloat; Build-Policies; Update-PolicyNav; Update-Excluded; Update-UpdateUi
    $UI.OptAutoUpdate.IsEnabled = $true; $UI.BtnUpdateCheck.IsEnabled = $true; $UI.UpdateStatus.Text = ''
    foreach ($th in $Theme) {
        $Script:ThemeMode = $th; Apply-Theme; $UI[$(if ($th -eq 'Hell') { 'OptThemeLight' } else { 'OptThemeDark' })].IsChecked = $true
        foreach ($p in $Page) {
            if ($UI["Nav$p"]) { $UI["Nav$p"].Visibility = 'Visible'; foreach ($n in $NavItems) { $UI[$n].IsChecked = ($n -eq "Nav$p") } }
            Show-Page "Page$p"
            if ($p -eq 'History') { $State.Op = $null; $State.Busy = $false; Draw-Perf $State.History; Wait-Ui; Draw-Score $State.History; Draw-Boot $State.History; Show-HistoryList $State.History }
            if ($p -eq 'Busy') { Clear-NavSelection; $UI.BusyTitle.Text = (T 'Checking your PC …'); $UI.BusyStep.Text = 'Startup programs'; $UI.BusyBar.IsIndeterminate = $false; $UI.BusyBar.Value = 42; $UI.BusyCount.Text = ((T 'Step {0} of {1}') -f 16, 38); $UI.BusyElapsed.Text = ((T 'Running for {0}:{1:00} min.') -f 0, 48) }
            if ($p -eq 'Error') { Clear-NavSelection; $UI.ErrTitle.Text = (T 'The check could not be completed'); $UI.ErrText.Text = (T 'Nothing was changed on the PC. You can start the test again later.') }
            if ($p -eq 'Result') {
                Clear-NavSelection; $UI.ResultSub.Text = ((T '{0} applied successfully.') -f (Plural 18 (T 'change') (T 'changes'))); $UI.ResultGrid.Children.Clear(); $UI.ResultDetails.Children.Clear()
                foreach ($x in @(@((T 'Health score'), 72, 84, '', 'higher', 0), @((T 'Startup programs'), 23, 14, '', 'lower', 0), @((T 'Memory in use at idle'), 6.8, 6.1, 'GB', 'lower', 1))) { [void]$UI.ResultGrid.Children.Add((New-ResultTile $x[0] $x[1] $x[2] $x[3] $x[4] $x[5])) }
                Add-ResultGroup (T 'Done') 'Good' 0xE73E @([pscustomobject]@{ Titel = 'Old temporary files'; Objekt = '3.2 GB'; Status = 'OK'; Meldung = '' }, [pscustomobject]@{ Titel = 'Programs that slow down the start'; Objekt = 'Music player'; Status = 'OK'; Meldung = '' })
                Add-ResultGroup (T 'Skipped') 'Muted' 0xE711 @([pscustomobject]@{ Titel = 'Leftovers of Windows updates'; Objekt = 'Windows Update cleanup'; Status = 'Uebersprungen'; Meldung = 'already clean' })
            }
            Wait-Ui; Wait-Ui
            $file = Join-Path $ShotDir ('{0}-{1}{2}.png' -f $p.ToLower(), $(if ($th -eq 'Hell') { 'light' } else { 'dark' }), $(if ($Language -eq 'de') { '-de' } else { '' }))
            Save-Shot $file; Write-Host $file
        }
    }
    $State.ForceClose = $true; $Win.Close()
}
$NoElevate = $true; $Restarted = $false
. ([scriptblock]::Create(($src -replace '(?m)^param\(\[switch\]\$NoElevate, \[switch\]\$Restarted\)\s*$', '')))
