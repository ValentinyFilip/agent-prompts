# SessionStart hook: print the steering index and the local memory into the session context.
# Output: steering files (no *.original.md) with description and applies_to,
# full .agent-local/activeContext.md, open items of .agent-local/sessionProgress.md.
$ErrorActionPreference = 'SilentlyContinue'

$root = $env:CLAUDE_PROJECT_DIR
if (-not $root -and [Console]::IsInputRedirected) {
    $hookInput = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $root = $hookInput.cwd
}
if (-not $root) { $root = (Get-Location).Path }

$out = New-Object System.Collections.Generic.List[string]
$steering = Join-Path $root '.steering'
if (Test-Path $steering) {
    $mode = if (Test-Path (Join-Path $steering '.dual-file')) { 'dual-file (read *.md only, never *.original.md)' } else { 'single-file' }
    $out.Add("STEERING INDEX ($mode). Select files with the grill skill before you read them.")
    Get-ChildItem $steering -Recurse -Filter *.md | Where-Object { $_.Name -notlike '*.original.md' } | Sort-Object FullName | ForEach-Object {
        $head = Get-Content $_.FullName -TotalCount 8
        $desc = ($head | Where-Object { $_ -like 'description:*' }) -replace '^description:\s*"?|"$', ''
        $applies = ($head | Where-Object { $_ -like 'applies_to:*' }) -replace '^applies_to:\s*"?|"$', ''
        # Cut at the first .steering segment: $root can be an 8.3 short path while FullName is long.
        $rel = ($_.FullName -replace '^.*?[\\/](\.steering[\\/])', '$1') -replace '\\', '/'
        $out.Add("- $rel | $applies | $desc")
    }
} else {
    $out.Add('STEERING INDEX: .steering/ absent. Ask the user: Spec or Vibe?')
}

$active = Join-Path $root '.agent-local/activeContext.md'
if (Test-Path $active) {
    $out.Add('ACTIVE CONTEXT (.agent-local/activeContext.md):')
    $out.AddRange([string[]](Get-Content $active))
}
$progress = Join-Path $root '.agent-local/sessionProgress.md'
if (Test-Path $progress) {
    $open = @(Get-Content $progress | Where-Object { $_ -match '^\s*- \[ \]' })
    $out.Add("OPEN ITEMS (.agent-local/sessionProgress.md): $($open.Count)")
    if ($open.Count) { $out.AddRange([string[]]$open) }
}

$text = $out -join "`n"
# shortcut: hard cut at 9000 chars (context limit is 10000), upgrade to per-section budgets if it bites.
if ($text.Length -gt 9000) { $text = $text.Substring(0, 9000) + "`n[TRUNCATED: read the files directly]" }
Write-Output $text
exit 0
