[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Executable,

    [ValidateRange(1, 50000)]
    [int]$RandomCases = 5000,

    [ValidateRange(1, 600)]
    [int]$TimeoutSeconds = 60,

    [int]$Seed = 20261208,

    [string]$ProjectRoot,

    [string]$ReportPath,

    [switch]$SkipExpectedErrors
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$exe = (Resolve-Path -LiteralPath $Executable).Path
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw "Executable not found: $Executable" }

$scratch = Join-Path ([System.IO.Path]::GetTempPath()) ("ProEngine-QA-" + [guid]::NewGuid().ToString('N'))
[void][System.IO.Directory]::CreateDirectory($scratch)
$script:results = [System.Collections.Generic.List[object]]::new()
$script:caseCounter = 0
$script:timeoutMs = [Math]::Min([int]($TimeoutSeconds * 1000), [int]::MaxValue)

function Invoke-EngineScript {
    param([string]$Source, [string]$WorkingDirectory)

    if (-not $WorkingDirectory) { $WorkingDirectory = $scratch }

    $scriptPath = Join-Path $scratch ("case-" + [guid]::NewGuid().ToString('N') + '.proengine')
    [System.IO.File]::WriteAllText($scriptPath, $Source, [System.Text.UTF8Encoding]::new($false))
    $start = [System.Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $exe
    $start.WorkingDirectory = $WorkingDirectory
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    [void]$start.ArgumentList.Add($scriptPath)

    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $start
    $timer = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        if (-not $process.Start()) { throw 'Could not start the engine process.' }
        $outTask = $process.StandardOutput.ReadToEndAsync()
        $errTask = $process.StandardError.ReadToEndAsync()
        $finished = $process.WaitForExit($script:timeoutMs)
        if (-not $finished) {
            try { $process.Kill($true) } catch { try { $process.Kill() } catch {} }
            [void]$process.WaitForExit(5000)
            return [pscustomobject]@{ TimedOut = $true; ExitCode = $null; Stdout = ''; Stderr = 'Timed out'; ElapsedMs = $timer.ElapsedMilliseconds }
        }
        return [pscustomobject]@{
            TimedOut = $false
            ExitCode = $process.ExitCode
            Stdout = $outTask.GetAwaiter().GetResult()
            Stderr = $errTask.GetAwaiter().GetResult()
            ElapsedMs = $timer.ElapsedMilliseconds
        }
    }
    finally {
        $process.Dispose()
        Remove-Item -LiteralPath $scriptPath -Force -ErrorAction SilentlyContinue
    }
}

function Add-Result {
    param([string]$Id, [string]$Group, [string]$Status, [string]$Detail)
    $script:results.Add([pscustomobject]@{ Id = $Id; Group = $Group; Status = $Status; Detail = $Detail })
    if ($Status -eq 'PASS') { Write-Host "PASS $Id" }
    else { Write-Host "$Status $Id — $Detail" }
}

function Test-NumericBatch {
    param([object[]]$Cases, [string]$Group)
    if ($Cases.Count -eq 0) { return }

    $lines = foreach ($case in $Cases) { 'print("' + $case.Id + '", (' + $case.Expression + '));' }
    $run = Invoke-EngineScript ($lines -join "`n")
    if ($run.TimedOut) {
        Add-Result -Id "$Group batch" -Group $Group -Status 'TIMEOUT' -Detail "Exceeded $TimeoutSeconds seconds; process was stopped."
        return
    }

    $bad = [System.Collections.Generic.List[object]]::new()
    foreach ($case in $Cases) {
        $pattern = '(?m)^' + [regex]::Escape($case.Id) + '\s+(-?\d+(?:\.\d+)?)\s*$'
        $match = [regex]::Match($run.Stdout, $pattern)
        if ($run.ExitCode -ne 0 -or -not $match.Success) {
            $bad.Add($case)
            continue
        }
        $actual = [double]::Parse($match.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture)
        $tolerance = [Math]::Max(0.000005, [Math]::Abs([double]$case.Expected) * 0.000000000001)
        if ([double]::IsNaN($actual) -or [double]::IsInfinity($actual) -or [Math]::Abs($actual - [double]$case.Expected) -gt $tolerance) {
            $bad.Add($case)
        }
    }

    if ($bad.Count -eq 0) {
        Add-Result -Id "$Group ($($Cases.Count) numeric assertions)" -Group $Group -Status 'PASS' -Detail "$($run.ElapsedMs) ms"
        return
    }
    if ($Cases.Count -eq 1) {
        $case = $Cases[0]
        $pattern = '(?m)^' + [regex]::Escape($case.Id) + '\s+([^\r\n]+)'
        $match = [regex]::Match($run.Stdout, $pattern)
        $got = if ($match.Success) { $match.Groups[1].Value } else { 'no result line' }
        Add-Result -Id $case.Id -Group $Group -Status 'FAIL' -Detail "expected $($case.Expected); got $got; exit $($run.ExitCode). $($run.Stderr.Trim())"
        return
    }

    # Bisect a failed batch to identify the exact failing input without paying
    # for one process startup per input when the engine is behaving correctly.
    $middle = [int][Math]::Floor($Cases.Count / 2)
    Test-NumericBatch -Cases @($Cases[0..($middle - 1)]) -Group $Group
    Test-NumericBatch -Cases @($Cases[$middle..($Cases.Count - 1)]) -Group $Group
}

try {
    Write-Host "Executable: $exe"
    Write-Host "Temporary scripts: $scratch"
    $random = [System.Random]::new($Seed)
    $cases = [System.Collections.Generic.List[object]]::new()
    $fixed = @(
        @('precedence multiplication before addition', '1 + 2 * 3', 7),
        @('parentheses override precedence', '(1 + 2) * 3', 9),
        @('negative arithmetic', '-7 * 6 + 2', -40),
        @('division exact', '144 / 12', 12),
        @('zero multiplication', '0 * -987654', 0),
        @('sqrt perfect square', 'sqrt(81)', 9),
        @('absolute value', 'abs(-123)', 123),
        @('sin zero', 'sin(0)', 0),
        @('cos zero', 'cos(0)', 1),
        @('factorial five', 'factorial(5)', 120),
        @('large integer cancellation', '(9007199254740992 + 1) - 9007199254740992', 1)
    )
    foreach ($item in $fixed) {
        $script:caseCounter++
        $cases.Add([pscustomobject]@{
            Id = ('QA{0:D6}' -f $script:caseCounter)
            Expression = [string]$item[1]
            Expected = [double]$item[2]
        })
    }

    $listLength = 2048
    $listLiteral = '[' + ((1..$listLength) -join ',') + ']'
    $script:caseCounter++
    $cases.Add([pscustomobject]@{
        Id = ('QA{0:D6}' -f $script:caseCounter)
        Expression = "sum($listLiteral)"
        Expected = [double]($listLength * ($listLength + 1) / 2)
    })

    $longStringLength = 65536
    $longString = 'A' * $longStringLength
    $script:caseCounter++
    $cases.Add([pscustomobject]@{
        Id = ('QA{0:D6}' -f $script:caseCounter)
        Expression = 'len("' + $longString + '")'
        Expected = [double]$longStringLength
    })

    $nestingDepth = 64
    $nestedExpression = ('(' * $nestingDepth) + '1' + (')' * $nestingDepth)
    $script:caseCounter++
    $cases.Add([pscustomobject]@{
        Id = ('QA{0:D6}' -f $script:caseCounter)
        Expression = $nestedExpression
        Expected = 1.0
    })

    function New-RandomIntegerExpression {
        param([int]$Depth, [System.Random]$Generator)
        if ($Depth -le 0) {
            $value = $Generator.Next(-9, 10)
            return [pscustomobject]@{ Text = [string]$value; Value = [long]$value }
        }
        $left = New-RandomIntegerExpression -Depth ($Depth - 1) -Generator $Generator
        $right = New-RandomIntegerExpression -Depth ($Depth - 1) -Generator $Generator
        $operator = @('+', '-', '*')[$Generator.Next(0, 3)]
        switch ($operator) {
            '+' { $value = [long]$left.Value + [long]$right.Value }
            '-' { $value = [long]$left.Value - [long]$right.Value }
            '*' { $value = [long]$left.Value * [long]$right.Value }
        }
        return [pscustomobject]@{ Text = "($($left.Text) $operator $($right.Text))"; Value = $value }
    }

    for ($i = 0; $i -lt $RandomCases; $i++) {
        $generated = New-RandomIntegerExpression -Depth 3 -Generator $random
        $script:caseCounter++
        $cases.Add([pscustomobject]@{
            Id = ('QA{0:D6}' -f $script:caseCounter)
            Expression = $generated.Text
            Expected = [double]$generated.Value
        })
    }

    Write-Host "Running $($cases.Count) expected-value arithmetic cases (seed $Seed)."
    Test-NumericBatch -Cases $cases.ToArray() -Group 'Arithmetic'

    if (-not $SkipExpectedErrors) {
        $invalidCases = @(
            [pscustomobject]@{ Name = 'malformed declaration'; Source = 'let = 1;'; ExpectedMessage = $null },
            [pscustomobject]@{ Name = 'incomplete expression'; Source = 'print(1 + );'; ExpectedMessage = $null },
            [pscustomobject]@{ Name = 'unknown identifier'; Source = 'print(qa_name_that_does_not_exist);'; ExpectedMessage = $null },
            [pscustomobject]@{ Name = 'wrong len argument'; Source = 'print(len(3));'; ExpectedMessage = $null },
            [pscustomobject]@{ Name = 'negative factorial'; Source = 'print(factorial(-1));'; ExpectedMessage = $null },
            [pscustomobject]@{ Name = 'pop empty list'; Source = 'let a = []; print(pop(a));'; ExpectedMessage = $null },
            [pscustomobject]@{
                Name = 'excessive nesting is rejected safely'
                Source = 'print(' + (('(' * 256) + '1' + (')' * 256)) + ');'
                ExpectedMessage = 'Parse recursion depth exceeded'
            }
        )
        foreach ($case in $invalidCases) {
            $run = Invoke-EngineScript $case.Source
            if ($run.TimedOut) {
                Add-Result -Id $case.Name -Group 'Invalid input' -Status 'TIMEOUT' -Detail "Exceeded $TimeoutSeconds seconds."
            }
            elseif ($run.ExitCode -eq 1 -and (-not $case.ExpectedMessage -or $run.Stderr.Contains($case.ExpectedMessage))) {
                Add-Result -Id $case.Name -Group 'Invalid input' -Status 'PASS' -Detail 'Rejected with expected script-error exit code.'
            }
            else {
                Add-Result -Id $case.Name -Group 'Invalid input' -Status 'FAIL' -Detail "expected exit 1; got $($run.ExitCode). $($run.Stderr.Trim())"
            }
        }
    }

    if ($ProjectRoot) {
        $projectPath = (Resolve-Path -LiteralPath $ProjectRoot).Path
        $existingSuite = Join-Path $projectPath 'qa_test_suite.pro'
        if (-not (Test-Path -LiteralPath $existingSuite -PathType Leaf)) {
            Add-Result -Id 'qa_test_suite.pro' -Group 'Existing QA suite' -Status 'FAIL' -Detail "Not found under $projectPath"
        }
        else {
            $suiteSource = [System.IO.File]::ReadAllText($existingSuite)
            $run = Invoke-EngineScript -Source $suiteSource -WorkingDirectory $projectPath
            if ($run.TimedOut) {
                Add-Result -Id 'qa_test_suite.pro' -Group 'Existing QA suite' -Status 'TIMEOUT' -Detail "Exceeded $TimeoutSeconds seconds."
            }
            elseif ($run.ExitCode -ne 0) {
                Add-Result -Id 'qa_test_suite.pro' -Group 'Existing QA suite' -Status 'FAIL' -Detail "exit $($run.ExitCode): $($run.Stderr.Trim())"
            }
            elseif ($run.Stdout -match '❌\s*\[FAIL\]' -or $run.Stdout -notmatch 'QA Results:\s*\d+ Passed,\s*0 Failed') {
                Add-Result -Id 'qa_test_suite.pro' -Group 'Existing QA suite' -Status 'FAIL' -Detail 'Assertion failure, missing summary, or suite stopped before reporting. Inspect engine output.'
            }
            else {
                Add-Result -Id 'qa_test_suite.pro' -Group 'Existing QA suite' -Status 'PASS' -Detail 'All reported assertions passed.'
            }
        }
    }

    $passed = @($script:results | Where-Object Status -eq 'PASS').Count
    $failed = @($script:results | Where-Object Status -eq 'FAIL').Count
    $timedOut = @($script:results | Where-Object Status -eq 'TIMEOUT').Count
    Write-Host "`nSummary: $passed passed groups/cases, $failed failed, $timedOut timed out."
    if ($ReportPath) {
        $report = [pscustomobject]@{
            Executable = $exe
            Seed = $Seed
            RandomCases = $RandomCases
            TimestampUtc = [DateTime]::UtcNow.ToString('o')
            Results = $script:results
        } | ConvertTo-Json -Depth 6
        $reportDir = Split-Path -Parent $ReportPath
        if ($reportDir) { [void][System.IO.Directory]::CreateDirectory($reportDir) }
        [System.IO.File]::WriteAllText($ReportPath, $report, [System.Text.UTF8Encoding]::new($false))
        Write-Host "Report: $ReportPath"
    }
    if ($failed -gt 0 -or $timedOut -gt 0) { exit 1 }
    exit 0
}
finally {
    Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction SilentlyContinue
}

