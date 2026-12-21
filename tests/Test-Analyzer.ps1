# Test-Analyzer.ps1 - runs PSScriptAnalyzer with PSScriptAnalyzerSettings.psd1 on all PowerShell files of the project.
# Needs the module (Install-Module PSScriptAnalyzer -Scope CurrentUser). Without it the check is skipped,
# with -Required (GitHub workflow) that is an error. Usage: pwsh ./tests/Test-Analyzer.ps1
param([switch]$Required)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$mod = Get-Module -ListAvailable PSScriptAnalyzer | Sort-Object Version -Descending | Select-Object -First 1
if (-not $mod) {
    if ($Required) { Write-Host 'FAILED PSScriptAnalyzer is not installed' -ForegroundColor Red; exit 1 }
    Write-Host 'SKIPPED PSScriptAnalyzer is not installed (Install-Module PSScriptAnalyzer -Scope CurrentUser)' -ForegroundColor Yellow; exit 0
}
Import-Module $mod.Path
Write-Host "PSScriptAnalyzer $($mod.Version)"

$settings = Import-PowerShellDataFile -LiteralPath (Join-Path $root 'PSScriptAnalyzerSettings.psd1')
# The tests replace cmdlets on purpose, use short helper names (Disk, Item) and set variables that only the tested functions read
$testSettings = @{ Severity = $settings.Severity; Rules = $settings.Rules
    ExcludeRules = @($settings.ExcludeRules) + 'PSAvoidOverwritingBuiltInCmdlets', 'PSAvoidUsingCmdletAliases', 'PSAvoidUsingInvokeExpression', 'PSUseDeclaredVarsMoreThanAssignments' }

$fail = 0
$files = @('WinTidy.ps1', 'WinTidy-App.ps1', 'lang/de.psd1' | ForEach-Object { Get-Item -LiteralPath (Join-Path $root $_) }) + @(Get-ChildItem -LiteralPath $PSScriptRoot, (Join-Path $root 'installer') -Filter '*.ps1')
foreach ($f in $files) {
    $s = if ($f.DirectoryName -eq $PSScriptRoot) { $testSettings } else { $settings }
    $found = @(Invoke-ScriptAnalyzer -Path $f.FullName -Settings $s)
    if (-not $found.Count) { Write-Host "OK     $($f.Name)" -ForegroundColor Green; continue }
    $fail += $found.Count
    foreach ($x in $found) { Write-Host "FAILED $($f.Name) line $($x.Line): $($x.RuleName) - $($x.Message)" -ForegroundColor Red }
}
if ($fail) { Write-Host "$fail finding(s)" -ForegroundColor Red; exit 1 } else { Write-Host 'No findings' -ForegroundColor Green }
