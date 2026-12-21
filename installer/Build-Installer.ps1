# Build-Installer.ps1 - builds dist\WinTidy-Setup-v<version>.exe and its .sha256 file with Inno Setup 6.
# Inno Setup: winget install JRSoftware.InnoSetup (already there on the GitHub runners). Usage: .\installer\Build-Installer.ps1
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$m = Select-String -LiteralPath (Join-Path $root 'WinTidy.ps1') -Pattern "^\`$Script:Version = '(\d+\.\d+\.\d+)'" | Select-Object -First 1
if (-not $m) { throw 'Version not found in WinTidy.ps1' }
$ver = $m.Matches[0].Groups[1].Value
$iscc = @("${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$env:ProgramFiles\Inno Setup 6\ISCC.exe", "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $iscc) { throw 'Inno Setup 6 not found (winget install JRSoftware.InnoSetup)' }
& $iscc /Qp "/DAppVersion=$ver" (Join-Path $PSScriptRoot 'WinTidy.iss')
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with exit code $LASTEXITCODE" }
$exe = Join-Path $root "dist\WinTidy-Setup-v$ver.exe"
$hash = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.ToLower()
[IO.File]::WriteAllText("$exe.sha256", "$hash  $(Split-Path $exe -Leaf)`n", (New-Object Text.UTF8Encoding $false))
Write-Host "Built $exe ($([math]::Round((Get-Item -LiteralPath $exe).Length / 1MB, 1)) MB)"
