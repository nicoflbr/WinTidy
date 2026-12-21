# Test-LoadOrder.ps1 - static checks of the engine and the app for two mistakes that PowerShell only reports at run time
# (runs without Windows and executes nothing). Usage: pwsh ./tests/Test-LoadOrder.ps1
#  1. Load order: code that runs while the script loads must not call a function defined further down, not even
#     indirectly (1.10.0 to 1.15.0: Test-Config used Test-SafeDeleteRoot before its definition).
#  2. Aliases win over functions: a function named like a built-in alias is never called
#     (up to 1.15.1: the helper R of Invoke-Restore, 'r' is Invoke-History).
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '..'
$fail = 0
function Check([string]$Name, [bool]$Ok, [string]$Info = '') {
    if ($Ok) { Write-Host "OK     $Name" -ForegroundColor Green } else { $script:fail++; Write-Host "FAILED $Name $(if ($Info) { "[$Info]" })" -ForegroundColor Red }
}

function Get-CallAst($Ast) { @($Ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true)) }

# $true if the code runs while the script loads: not in a function, and not in a script block that is only stored
# (rule 'Detect = {...}', event handler). Script blocks passed to a command (ForEach-Object {...}, & {...}) count as executed.
function Test-RunsAtLoad($Node) {
    for ($p = $Node.Parent; $p; $p = $p.Parent) {
        if ($p -is [System.Management.Automation.Language.FunctionDefinitionAst]) { return $false }
        if ($p -is [System.Management.Automation.Language.ScriptBlockExpressionAst] -and $p.Parent -isnot [System.Management.Automation.Language.CommandAst]) { return $false }
    }
    return $true
}

function Find-LoadOrderProblem($Ast) {
    # Top-level functions only: nested ones are part of the function around them
    $defs = @{}; $calls = @{}
    foreach ($s in $Ast.EndBlock.Statements) {
        if ($s -is [System.Management.Automation.Language.FunctionDefinitionAst] -and -not $defs.ContainsKey($s.Name)) { $defs[$s.Name] = $s }
    }
    foreach ($n in @($defs.Keys)) { $calls[$n] = @(Get-CallAst $defs[$n] | ForEach-Object { $_.GetCommandName() } | Where-Object { $_ -and $defs.ContainsKey($_) } | Sort-Object -Unique) }
    $found = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($c in Get-CallAst $Ast) {
        $name = $c.GetCommandName()
        if (-not $name -or -not $defs.ContainsKey($name) -or -not (Test-RunsAtLoad $c)) { continue }
        $seen = @{}; $queue = New-Object System.Collections.Queue; $queue.Enqueue($name)
        while ($queue.Count) {
            $n = $queue.Dequeue()
            if ($seen.ContainsKey($n)) { continue }
            $seen[$n] = $true
            if ($defs[$n].Extent.StartOffset -gt $c.Extent.StartOffset) { [void]$found.Add("line $($c.Extent.StartLineNumber): $name needs $n (defined in line $($defs[$n].Extent.StartLineNumber))") }
            foreach ($k in $calls[$n]) { $queue.Enqueue($k) }
        }
    }
    return @($found)
}

function Find-AliasShadow($Ast) {
    @($Ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true) |
        Where-Object { $BuiltinAliases.ContainsKey($_.Name) } | ForEach-Object { "line $($_.Extent.StartLineNumber): function $($_.Name) is hidden by the alias for $($BuiltinAliases[$_.Name])" })
}

# Aliases of this PowerShell plus those that only exist in Windows PowerShell 5.1 (missing in PowerShell 7 or on Linux)
$BuiltinAliases = @{}
foreach ($a in 'ac', 'asnp', 'cat', 'compare', 'cp', 'cpp', 'curl', 'diff', 'epsn', 'gsnp', 'gsv', 'gwmi', 'ise', 'iwmi', 'kill', 'lp', 'ls', 'man', 'mount', 'mv', 'ps', 'rm', 'rmdir', 'rsnp', 'rujb', 'rwmi', 'sasv', 'sleep', 'sort', 'spsv', 'start', 'sujb', 'swmi', 'tee', 'trcm', 'wget', 'write') { $BuiltinAliases[$a] = 'a Windows PowerShell cmdlet' }
foreach ($a in Get-Alias) { $BuiltinAliases[$a.Name] = $a.Definition }

function ConvertTo-Ast([string]$Code) { [System.Management.Automation.Language.Parser]::ParseInput($Code, [ref]$null, [ref]$null) }

# The checks themselves: they must find the known mistakes and stay silent on correct code
Check 'Finds a direct call before the definition' (@(Find-LoadOrderProblem (ConvertTo-Ast "A`nfunction A { 1 }")).Count -eq 1)
Check 'Finds an indirect call, also inside a pipeline block' (@(Find-LoadOrderProblem (ConvertTo-Ast "function A { 1 | Where-Object { B } }`n`$x = A`nfunction B { 1 }")).Count -eq 1)
Check 'Accepts the right order, stored script blocks and recursion' (@(Find-LoadOrderProblem (ConvertTo-Ast "`$r = @{ Detect = { B } }`nfunction A { A; C }`nfunction C { 1 }`nA`nfunction B { 1 }")).Count -eq 0)
Check 'Finds a nested function that is hidden by an alias' (@(Find-AliasShadow (ConvertTo-Ast 'function A { function R { 1 }; R }')).Count -eq 1)
Check 'Accepts function names that are no alias' (@(Find-AliasShadow (ConvertTo-Ast 'function Add-Result { 1 }')).Count -eq 0)

foreach ($file in 'WinTidy.ps1', 'WinTidy-App.ps1') {
    $err = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path -LiteralPath (Join-Path $root $file)).Path, [ref]$null, [ref]$err)
    Check "${file}: no syntax errors" (-not @($err).Count)
    $p = @(Find-LoadOrderProblem $ast)
    Check "${file}: nothing is called before its definition while loading" ($p.Count -eq 0) ($p -join '; ')
    $p = @(Find-AliasShadow $ast)
    Check "${file}: no function has the name of a built-in alias" ($p.Count -eq 0) ($p -join '; ')
}
if ($fail) { Write-Host "$fail test(s) failed" -ForegroundColor Red; exit 1 } else { Write-Host 'All load order tests passed' -ForegroundColor Green }
