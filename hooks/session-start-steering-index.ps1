# SessionStart hook: print the steering index and the local memory into the session context.
# Output: steering files (no *.original.md) with description and applies_to,
# full .agent-local/activeContext.md, open items of .agent-local/sessionProgress.md.
param([string]$Agent = 'claude')
$ErrorActionPreference = 'SilentlyContinue'
. (Join-Path $PSScriptRoot 'agent-io.ps1')

$out = New-Object System.Collections.Generic.List[string]
$steering = Join-Path $root '.steering'
if (Test-Path $steering) {
    $mode = if (Test-Path (Join-Path $steering '.dual-file')) { 'dual-file (read *.md only, never *.original.md)' } else { 'single-file' }
    $out.Add("STEERING INDEX ($mode). Select files with the grill skill before you read them.")
    Get-ChildItem $steering -Recurse -Filter *.md | Where-Object { $_.Name -notlike '*.original.md' } | Sort-Object FullName | ForEach-Object {
        $head = Get-Content $_.FullName -TotalCount 8 -Encoding UTF8
        $desc = ($head | Where-Object { $_ -like 'description:*' }) -replace '^description:\s*"?|"$', ''
        $applies = ($head | Where-Object { $_ -like 'applies_to:*' }) -replace '^applies_to:\s*"?|"$', ''
        # Cut at the first .steering segment: $root can be an 8.3 short path while FullName is long.
        $rel = ($_.FullName -replace '^.*?[\\/](\.steering[\\/])', '$1') -replace '\\', '/'
        $out.Add("- $rel | $applies | $desc")
    }
} else {
    $out.Add('STEERING INDEX: .steering/ absent.')
}

# A plugin cannot load CLAUDE.md and rules/. The setup skill copies them to ~/.claude. Tell when a plugin update changed them.
$stale = @()
$userConfig = Join-Path $PSScriptRoot '../user-config'
if (-not $isAgy -and (Test-Path $userConfig)) {
    $claudeHome = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
    $stale = @(@('CLAUDE.md') + @(Get-ChildItem "$userConfig/rules" -Filter *.md | ForEach-Object { "rules/$($_.Name)" }) | Where-Object {
        $installed = Join-Path $claudeHome $_
        -not (Test-Path $installed) -or ((Get-Content $installed -Raw) -replace '\r', '') -ne ((Get-Content "$userConfig/$_" -Raw) -replace '\r', '')
    })
}

$active = Join-Path $agentLocal 'activeContext.md'
if (Test-Path $active) {
    $out.Add('ACTIVE CONTEXT (.agent-local/activeContext.md):')
    $out.AddRange([string[]](Get-Content $active -Encoding UTF8))
}
$progress = Join-Path $agentLocal 'sessionProgress.md'
if (Test-Path $progress) {
    $open = @(Get-Content $progress -Encoding UTF8 | Where-Object { $_ -match '^\s*- \[ \]' })
    $out.Add("OPEN ITEMS (.agent-local/sessionProgress.md): $($open.Count)")
    if ($open.Count) { $out.AddRange([string[]]$open) }
}

# Antigravity reads AGENTS.md or GEMINI.md in the repository, not CLAUDE.md. Give it the project CLAUDE.md if it has no own file.
$projectRules = Join-Path $root 'CLAUDE.md'
if ($isAgy -and (Test-Path $projectRules) -and -not (Test-Path (Join-Path $root 'AGENTS.md')) -and -not (Test-Path (Join-Path $root 'GEMINI.md'))) {
    $out.Insert(0, "PROJECT RULES (CLAUDE.md):`n" + ((Get-Content $projectRules -Encoding UTF8) -join "`n"))
}
$text = $out -join "`n"
# shortcut: hard cut at 9000 chars (context limit is 10000), upgrade to per-section budgets if it bites.
if ($text.Length -gt 9000) { $text = $text.Substring(0, 9000) + "`n[TRUNCATED: read the files directly]" }

# Short summary for the user (systemMessage). The full text goes to Claude only (additionalContext).
$files = @($out | Where-Object { $_ -like '- .steering/*' })
$noDesc = @($files | Where-Object { $_ -match '\|\s*$' }).Count
$names = ($files | ForEach-Object { ($_ -split '\|')[0] -replace '^- \.steering/|\.md\s*$', '' }) -join ', '
$summary = if ($files.Count) { "BOOT: steering $($files.Count) files ($noDesc without description): $names" } else { 'BOOT: .steering/ absent' }
if (Test-Path $active) { $summary += " | activeContext $(@(Get-Content $active).Count) lines" }
if (Test-Path $progress) { $summary += " | open items $($open.Count)" }
if ($stale.Count) { $summary += " | rules differ from the plugin ($($stale -join ', ')): run /playbooks:setup" }
if ($text -like '*`[TRUNCATED*') {
    $summary += ' | index truncated at 9000 chars: run memory-tidy'
    $text += "`nMEMORY TOO LARGE: suggest the memory-tidy skill to the user once in this session."
}

[Console]::OutputEncoding = [Text.Encoding]::UTF8
if ($isAgy) {
    # Antigravity has no user-visible SessionStart message. The agent gets the BOOT line and shows it as its first line.
    $text = "$summary`nShow the BOOT line above to the user as the first line of your first reply.`n$text"
    @{ injectSteps = @(@{ systemMessage = @{ systemMessage = $text } }) } | ConvertTo-Json -Depth 5 -Compress
    exit 0
}
@{ systemMessage = $summary; hookSpecificOutput = @{ hookEventName = 'SessionStart'; additionalContext = $text } } | ConvertTo-Json -Depth 3 -Compress
exit 0
