<#
.SYNOPSIS
    Run the full test suite and report a release verdict.

.DESCRIPTION
    The 16 test files are run one by one so that a crash in one of them cannot
    swallow the output of the rest, and so that the assertion count printed at
    the end is the sum of what actually executed.  Exit code is 0 only when
    every file exits 0 and reports no `not ok`.

    This is the Windows half of the release gate; the WSL half is
    `zef install .` (see HANDOFF section 10).

.EXAMPLE
    pwsh -File tools/release-check.ps1
    pwsh -File tools/release-check.ps1 -Filter 16-text
#>
param(
    [string]$Filter = '',
    [string]$Raku = 'raku'
)

$root = Split-Path -Parent $PSScriptRoot
Push-Location $root

$files = Get-ChildItem t -Filter *.rakutest | Sort-Object Name |
         Where-Object { $Filter -eq '' -or $_.Name -like "*$Filter*" }

if (-not $files) { Write-Host "no test files matched '$Filter'" -ForegroundColor Red; Pop-Location; exit 1 }

$log = Join-Path ([IO.Path]::GetTempPath()) ("duckdb-test-{0}.log" -f [guid]::NewGuid())
$totalOk = 0
$totalTop = 0
$totalNotOk = 0
$failed = @()
$rows = @()

foreach ($f in $files) {
    & $Raku -Ilib $f.FullName *> $log
    $code = $LASTEXITCODE
    $text = Get-Content $log -Raw
    if (-not $text) { $text = '' }
    $ok    = ([regex]::Matches($text, '(?m)^\s*ok[\s\d]')).Count
    $top   = ([regex]::Matches($text, '(?m)^ok[\s\d]')).Count
    $notOk = ([regex]::Matches($text, '(?m)^\s*not ok')).Count
    $totalOk    += $ok
    $totalTop   += $top
    $totalNotOk += $notOk
    if ($code -ne 0 -or $notOk -gt 0) { $failed += $f.Name }
    $rows += [pscustomobject]@{ Test = $f.Name; Ok = $ok; NotOk = $notOk; Exit = $code }
}

Remove-Item $log -ErrorAction SilentlyContinue

$rows | Format-Table -AutoSize | Out-String | Write-Host

"tests: {0}  ok: {1} (top-level {2})  not ok: {3}" -f $files.Count, $totalOk, $totalTop, $totalNotOk | Write-Host
if ($failed) {
    "FAILED: {0}" -f ($failed -join ', ') | Write-Host -ForegroundColor Red
    Pop-Location
    exit 1
}
Write-Host 'PASS' -ForegroundColor Green
Pop-Location
exit 0
