# Settings for PSScriptAnalyzer: tests/Test-Analyzer.ps1 (GitHub workflow "Tests") and the PowerShell extension of VS Code.
# Every finding of severity Error or Warning fails the workflow. Rules that do not fit this project are excluded with a reason.
@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        'PSAvoidUsingEmptyCatchBlock'                  # deliberate: a data source that fails is skipped, the scan goes on
        'PSAvoidUsingWriteHost'                        # command line program with colored output
        'PSReviewUnusedParameter'                      # wrong alarms: script parameters used in functions, fixed signatures of event handlers and Fix blocks
        'PSUseApprovedVerbs'                           # internal functions, no module that exports commands
        'PSUseShouldProcessForStateChangingFunctions'  # WinTidy has its own preview and confirmation
        'PSUseSingularNouns'                           # internal functions, no module that exports commands
    )
    Rules        = @{
        PSUseCompatibleSyntax = @{ Enable = $true; TargetVersions = @('5.1', '7.0') }
    }
}
