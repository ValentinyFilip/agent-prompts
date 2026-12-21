# PostToolUse hook (Claude Code): after a grep for a C# symbol, remind the agent of the semantic Rider tools.
# Never blocks: it only adds context (exit 0). Fires when the pattern has a PascalCase name, the search targets C#
# (a .cs filter, or no filter in a repository with a *.sln), and .agent-local/local-tools.md exists (the repository uses
# the semantic MCP tools). At most $maxHints times per session, so it stays a reminder and not noise.
param([string]$Agent = 'claude')
$ErrorActionPreference = 'Stop'
trap { exit 0 }
. (Join-Path $PSScriptRoot 'agent-io.ps1')

$maxHints = 3
if (-not (Test-Path (Join-Path $root '.agent-local/local-tools.md'))) { exit 0 }
$hasSln = [bool](Get-ChildItem $root -Filter *.sln* -File | Select-Object -First 1)

if ($tool -eq 'Grep') {
    $pattern = [string]$ti.pattern
    $filter = "$($ti.type) $($ti.glob) $($ti.path)"
    $csharp = $filter -match '(^|\W)cs(\W|$)|\.cs\b' -or (-not "$($ti.type)$($ti.glob)" -and $hasSln)
} elseif ($tool -in 'Bash', 'PowerShell') {
    $cmd = [string]$ti.command
    if ($cmd -notmatch '^\s*(?:git\s+)?(?:grep|rg|Select-String|sls|findstr)\s+(.*)$') { exit 0 }
    $argv = @([regex]::Matches($Matches[1], '"[^"]*"|''[^'']*''|\S+') | ForEach-Object { $_.Value })
    # The pattern: the value after -Pattern / -e / --regexp, else the first argument that is not a flag.
    $at = [array]::FindIndex([string[]]$argv, [Predicate[string]] { param($a) $a -match '^(-Pattern|-e|--regexp)$' })
    $pattern = if ($at -ge 0 -and $at + 1 -lt $argv.Count) { $argv[$at + 1] } else { $argv | Where-Object { $_ -notmatch '^-' } | Select-Object -First 1 }
    $csharp = $cmd -match '\.cs\b|(-t|--type)[ =]cs\b' -or ($cmd -notmatch '--include|-Include|\*\.\w+|(-t|--type)[ =]' -and $hasSln)
} else { exit 0 }

$symbol = [regex]::Match([string]$pattern, '\b(?:I(?=[A-Z]))?[A-Z][a-z0-9]+(?:[A-Z][a-z0-9]*)+\b').Value
if (-not $csharp -or -not $symbol) { exit 0 }

$countFile = Join-Path ([IO.Path]::GetTempPath()) "v4-search-hint-$($hookInput.session_id).txt"
$count = if (Test-Path $countFile) { [int](Get-Content $countFile -Raw) } else { 0 }
if ($count -ge $maxHints) { exit 0 }
Set-Content $countFile ($count + 1)

$hint = "HINT: you searched the C# symbol '$symbol' with grep. Rider finds symbols exactly: mcp__rider__search_symbol (where is it), " +
    "mcp__rider__find_usages (who uses it), mcp__rider__find_implementations (implementations of an interface). See the investigate skill. " +
    "If Rider is offline or returns nothing, grep is correct: say so in one line."
@{ hookSpecificOutput = @{ hookEventName = 'PostToolUse'; additionalContext = $hint } } | ConvertTo-Json -Compress
exit 0
