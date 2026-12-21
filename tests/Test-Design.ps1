# Test-Design.ps1 - checks the design system: one set of colors for app and report, readable contrasts in light and dark,
# only the sizes of the type scale, no hard-coded colors in the code. Reads the source files only, opens no window.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$app = [IO.File]::ReadAllText((Join-Path $root 'WinTidy-App.ps1')); $engine = [IO.File]::ReadAllText((Join-Path $root 'WinTidy.ps1'))
$script:bad = 0
function Check([string]$Name, [bool]$Ok, [string]$Info = '') { if ($Ok) { Write-Host "OK     $Name" -ForegroundColor Green } else { $script:bad++; Write-Host "FAILED $Name  $Info" -ForegroundColor Red } }
function Get-Luminance([string]$Hex) {
    $h = $Hex.TrimStart('#'); if ($h.Length -eq 8) { $h = $h.Substring(2) }
    $c = 0, 2, 4 | ForEach-Object { $v = [Convert]::ToInt32($h.Substring($_, 2), 16) / 255; if ($v -le 0.04045) { $v / 12.92 } else { [math]::Pow(($v + 0.055) / 1.055, 2.4) } }
    0.2126 * $c[0] + 0.7152 * $c[1] + 0.0722 * $c[2]
}
function Get-Contrast([string]$A, [string]$B) { $x = Get-Luminance $A; $y = Get-Luminance $B; ([math]::Max($x, $y) + 0.05) / ([math]::Min($x, $y) + 0.05) }

$split = $app.IndexOf("</Window>"); $xaml = $app.Substring(0, $split); $code = $app.Substring($split)
$light = @{}; foreach ($m in [regex]::Matches($xaml, '<SolidColorBrush x:Key="(\w+)" Color="(#[0-9A-Fa-f]+)"/>')) { $light[$m.Groups[1].Value] = $m.Groups[2].Value }
$darkText = [regex]::Match($code, '(?s)\$ThemeDark = @\{(.+?)\n\}').Groups[1].Value
$dark = @{}; foreach ($m in [regex]::Matches($darkText, "(\w+) = '(#[0-9A-Fa-f]+)'")) { $dark[$m.Groups[1].Value] = $m.Groups[2].Value }
$hcText = [regex]::Match($code, '(?s)\$map = @\{(.+?)\n    \}').Groups[1].Value
$hc = @([regex]::Matches($hcText, '(\w+) = \$sc::') | ForEach-Object { $_.Groups[1].Value })

Check 'Tokens found' ($light.Count -ge 20) "$($light.Count)"
Check 'Dark theme has every token' (-not (Compare-Object @($light.Keys) @($dark.Keys))) ((Compare-Object @($light.Keys) @($dark.Keys) | ForEach-Object InputObject) -join ', ')
Check 'High contrast has every token' (-not (Compare-Object @($light.Keys) $hc)) ((Compare-Object @($light.Keys) $hc | ForEach-Object InputObject) -join ', ')
$used = @([regex]::Matches($xaml, 'DynamicResource (\w+)') | ForEach-Object { $_.Groups[1].Value }) + @([regex]::Matches($code, "Set-Brush \S+ '\w+' '(\w+)'") | ForEach-Object { $_.Groups[1].Value }) | Sort-Object -Unique
$unknown = @($used | Where-Object { -not $light.ContainsKey($_) }); Check 'Only known tokens are used' (-not $unknown.Count) ($unknown -join ', ')
$unused = @($light.Keys | Where-Object { $app -notmatch "(DynamicResource |')$_\b(?!' = |\s*=\s*['`$])" }); Check 'No unused tokens' (-not $unused.Count) ($unused -join ', ')

# WCAG 2.2 AA: text 4.5:1, borders of controls and graphics 3:1
$text = @(@('Ink', 'Bg'), @('Ink', 'CardBg'), @('Ink', 'Hover'), @('Text', 'Bg'), @('Text', 'CardBg'), @('Text', 'Hover'), @('Text', 'InfoBg'), @('Muted', 'Bg'), @('Muted', 'CardBg'), @('Muted', 'Hover'), @('Muted', 'Track'), @('Link', 'Bg'), @('Link', 'CardBg'), @('Link', 'Hover'),
    @('OnAccent', 'Accent'), @('OnAccent', 'AccentDark'), @('InfoFg', 'InfoBg'), @('Good', 'CardBg'), @('Warn', 'CardBg'), @('Bad', 'CardBg'), @('LowFg', 'LowBg'), @('MidFg', 'MidBg'), @('HighFg', 'HighBg'))
$ui = @(@('BtnLine', 'Bg'), @('BtnLine', 'CardBg'), @('Accent', 'Bg'), @('Accent', 'CardBg'), @('Accent', 'InfoBg'), @('Accent', 'Track'), @('Good', 'Track'), @('Warn', 'Track'), @('Bad', 'Track'), @('Warn', 'MidBg'), @('Good', 'LowBg'))
foreach ($t in @(@{ N = 'light'; C = $light }, @{ N = 'dark'; C = $dark })) {
    $low = @()
    foreach ($p in $text) { $r = Get-Contrast $t.C[$p[0]] $t.C[$p[1]]; if ($r -lt 4.5) { $low += '{0} on {1}: {2:0.00}' -f $p[0], $p[1], $r } }
    foreach ($p in $ui) { $r = Get-Contrast $t.C[$p[0]] $t.C[$p[1]]; if ($r -lt 3) { $low += '{0} on {1}: {2:0.00}' -f $p[0], $p[1], $r } }
    Check "Contrast $($t.N): $($text.Count) text and $($ui.Count) graphic pairs" (-not $low.Count) ($low -join '; ')
}

# Report: same values as the app
$css = [regex]::Match($engine, "(?s)function Get-ReportCss \{.+?\n'@").Value
$blocks = [regex]::Matches($css, ':root\{([^}]+)\}')
Check 'Report has a light and a dark block' ($blocks.Count -eq 2) "$($blocks.Count)"
for ($i = 0; $i -lt 2; $i++) {
    $ref = @($light, $dark)[$i]; $diff = @(); $n = 0
    foreach ($m in [regex]::Matches($blocks[$i].Groups[1].Value, '--(\w+):(#[0-9A-Fa-f]{6})')) { $n++; if ($ref[$m.Groups[1].Value] -ne $m.Groups[2].Value) { $diff += $m.Groups[1].Value } }
    Check "Report colors = app colors ($(@('light', 'dark')[$i]), $n)" ($n -ge 15 -and -not $diff.Count) ($diff -join ', ')
}
$vars = @([regex]::Matches($engine, 'var\(--(\w+)\)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique); $noVar = @($vars | Where-Object { $blocks[0].Groups[1].Value -cnotmatch "--${_}:" })
Check 'Report uses only defined colors' (-not $noVar.Count) ($noVar -join ', ')

# Type scale and corner radii
$scale = '12', '14', '16', '20', '28', '40'
$sizes = @([regex]::Matches($app, 'FontSize(?:="|" Value="| = )(\d+(?:\.\d+)?)') | ForEach-Object { $_.Groups[1].Value }) + @([regex]::Matches($code, "New-(?:Tb|Icon) [^\n]*?'(?:Muted|Text|Ink|Good|Warn|Bad|Link|Accent)' (\d+(?:\.\d+)?)\b") | ForEach-Object { $_.Groups[1].Value }) + @([regex]::Matches($engine, 'font-size:(\d+(?:\.\d+)?)px') | ForEach-Object { $_.Groups[1].Value })
$odd = @($sizes | Where-Object { $_ -notin $scale } | Sort-Object -Unique); Check "Type scale $($scale -join '/') ($($sizes.Count) places)" ($sizes.Count -gt 50 -and -not $odd.Count) ($odd -join ', ')
$radii = @([regex]::Matches($xaml, 'CornerRadius(?:="|" Value=")([\d.]+)') | ForEach-Object { $_.Groups[1].Value }) + @([regex]::Matches($code, 'CornerRadius(?: = | )(\d+)') | ForEach-Object { $_.Groups[1].Value })
$oddR = @($radii | Where-Object { $_ -notin '1.5', '4', '8', '12', '22' } | Sort-Object -Unique); Check 'Corner radii 4/8/12 (22 = round icon, 1.5 = marker)' (-not $oddR.Count) ($oddR -join ', ')

# No colors outside of the tokens (the logo has fixed brand colors)
$body = $xaml.Substring($xaml.IndexOf('</DrawingImage>')); $rest = $code.Replace($darkText, '')
$hard = @([regex]::Matches($body + $rest, '["'']#[0-9A-Fa-f]{6,8}["'']') | ForEach-Object Value); Check 'No hard-coded colors in the app' (-not $hard.Count) ($hard -join ', ')
$logo = '#2563EB', '#FFFFFF', '#BFDBFE'; Check 'Logo colors are the same in app and report' (-not @($logo | Where-Object { [regex]::Match($xaml, '(?s)x:Key="Logo".+?</DrawingImage>').Value -notmatch $_ -or [regex]::Match($engine, 'function Get-LogoSvg.+').Value -notmatch $_ }).Count)

if ($script:bad) { Write-Host "`n$($script:bad) error(s)" -ForegroundColor Red; exit 1 }
Write-Host "`nDesign OK" -ForegroundColor Green
