# Stop hook: before Claude finishes, check the uncommitted changes. A failure sends Claude back to fix it (exit 2 + stderr).
# Check: scripts/check.ps1 of the repository if it exists, else `dotnet build` of each project with a changed *.cs file.
# Runs only if the working tree changed since the last passed check. Gives up after $maxRuns failed runs in one stop chain,
# because code that keeps failing needs the user (Rule of 3).
# Claude Code also checks the Definition of Done items that no other hook enforces (Get-DodFailures), with the same cap.
param([string]$Agent = 'claude')
# Continue, not Stop: Windows PowerShell 5.1 turns git stderr warnings (CRLF) into terminating errors.
# A hook that fails with exit 1 does not block, so Claude would finish without a check.
$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'agent-io.ps1')

$maxRuns = 3
$status = @(& git -C $root status --porcelain --untracked-files=all 2>$null)
if ($LASTEXITCODE -ne 0 -or -not $status.Count) { exit 0 }
$top = (& git -C $root rev-parse --show-toplevel).Trim()

$tmp = [IO.Path]::GetTempPath()
$rootKey = [BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($root.ToLowerInvariant()))).Replace('-', '').Substring(0, 12)
$passedFile = Join-Path $tmp "v4-stop-check-passed-$rootKey.txt"
$countFile = Join-Path $tmp "v4-stop-check-count-$($hookInput.session_id).txt"

# Definition of Done of a session that edited code (a file tool edit or a shell write outside .agent-local/, .steering/, .specs/, *.md):
# grill, ponytail active, and a .agent-local/ file written in this session.
function Get-DodFailures {
    $text = if ($isAgy) { $null } else { Read-Transcript }
    if ($null -eq $text) { return }
    $edits = @([regex]::Matches($text, '"name":"(?:Write|Edit|MultiEdit|NotebookEdit)","input":\{"(?:file_path|notebook_path)":"((?:[^"\\]|\\.)*)"') |
        ForEach-Object { $_.Groups[1].Value })
    # Shell writes. The regex skips most lines, because ConvertFrom-Json on each line is slow. cwd is in each transcript line.
    $edits += $text -split "`n" | Where-Object { $_ -match '"name":"(Bash|PowerShell)"' -and $_ -match '>|\\u003e|sed |perl |Set-Content|Add-Content|Out-File|-Item|\btee |\bcp |\bmv ' } | ForEach-Object {
        try { $line = $_ | ConvertFrom-Json } catch { return }
        $line.message.content | Where-Object { $_.name -in 'Bash', 'PowerShell' } | ForEach-Object { Get-ShellWriteTargets $_.input.command $line.cwd }
    }
    $edits = $edits | Where-Object { $_ -notmatch '(^|[\\/])\.(agent-local|steering|specs)[\\/]' -and $_ -notlike '*.md' }
    if (-not $edits) { return }
    # The template in grill/SKILL.md has "Steering: read <files>". Skill text arrives in user lines, so check assistant lines only.
    $grill = $text -split "`n" | Where-Object { $_ -match '"type":"assistant"' -and $_ -match 'GRILL(\\r)?\\n\s*Steering:(?! read <files>)' } | Select-Object -First 1
    # A text block next to a tool call is sometimes not saved in the transcript; the grill Skill call always is.
    if (-not $grill -and -not (Test-SkillUsed $text 'grill')) { 'DOD: grill did not run in this session. Invoke grill before you finish.' }
    if (-not ((Test-SkillUsed $text 'ponytail') -or $text -match 'PONYTAIL MODE ACTIVE')) {
        'DOD: ponytail:ponytail did not run. Invoke it and check your change against its ladder.'
    }
    $start = (Get-Item -LiteralPath $transcript).CreationTimeUtc
    $memory = Get-ChildItem $agentLocal -Filter *.md -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTimeUtc -gt $start }
    if (-not $memory) { 'DOD: .agent-local/ not updated in this session. Update activeContext.md and sessionProgress.md in Caveman shorthand.' }
}
$dod = @(Get-DodFailures)

# Fingerprint of the working tree: status + diff. Same fingerprint as the last pass: build or check.ps1 needs no new run.
$state = ($status + @(& git -C $root diff HEAD 2>$null)) -join "`n"
$hash = [BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($state))).Replace('-', '')
$checked = (Test-Path $passedFile) -and (Get-Content $passedFile -Raw).Trim() -eq $hash
if ($checked -and -not $dod.Count) { exit 0 }

$runs = if ($hookInput.stop_hook_active -and (Test-Path $countFile)) { [int](Get-Content $countFile -Raw) } else { 0 }
if ($runs -ge $maxRuns) {
    Remove-Item $countFile -Force
    @{ systemMessage = "stop-check: $maxRuns checks failed in a row. Claude stopped. Run the checks yourself." } | ConvertTo-Json -Compress
    exit 0
}

$failures = New-Object System.Collections.Generic.List[string]
$check = Join-Path $root 'scripts/check.ps1'
if ($checked) {
    # This working tree passed already. Only Definition of Done items failed.
} elseif (Test-Path $check) {
    Push-Location $root
    $log = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $check 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    Pop-Location
    if ($code -ne 0) { $failures.Add("CHECK FAILED: scripts/check.ps1 (exit $code)"); $failures.AddRange([string[]]($log | Select-Object -Last 30)) }
} else {
    # Porcelain line: 2 status chars, a space, the path from the repository top ("old -> new" for a rename).
    $projects = $status | ForEach-Object { ($_.Substring(3) -split ' -> ')[-1].Trim('"') } | Where-Object { $_ -like '*.cs' } |
        ForEach-Object { $p = Join-Path $top $_; if (Test-Path $p) { Get-NearestProject $p } } | Where-Object { $_ } | Sort-Object FullName -Unique
    foreach ($project in $projects) {
        $log = & dotnet build $project.FullName -nologo -v q -clp:ErrorsOnly 2>&1
        if ($LASTEXITCODE -eq 0) { continue }
        $errors = @($log | ForEach-Object { "$_" } | Where-Object { $_ -match ': error ' } | Select-Object -Unique -First 30)
        if (-not $errors.Count) { $errors = @($log | Select-Object -Last 20 | ForEach-Object { "$_" }) }
        $failures.Add("BUILD FAILED: $($project.Name)"); $failures.AddRange([string[]]$errors)
    }
}
if (-not $checked -and -not $failures.Count) { Set-Content $passedFile $hash }
foreach ($d in $dod) { $failures.Add($d) }

if (-not $failures.Count) {
    if (Test-Path $countFile) { Remove-Item $countFile -Force }
    exit 0
}
Set-Content $countFile ($runs + 1)
Send-Feedback ($failures + "Fix these before you finish. Run $($runs + 1) of $maxRuns.")
