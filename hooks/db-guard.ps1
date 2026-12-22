# PreToolUse hook (Claude Code): block a SQL query on a production database that did not run on a test database first.
# Production: a pattern from .agent-local/db-environments.json ({"production": ["hewa_prod", "FamaPlus", "<connectionId>"]})
# matches the whole connection id or database name (regex, case ignored). Without the file: a name or id that contains prod or live.
# Test run: the same query text (whitespace, case, and a trailing ; ignored) in an earlier SQL tool call of this session
# on a connection that is not production. The user's approval of production stays a db-query rule: a hook cannot see it.
param([string]$Agent = 'claude')
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'agent-io.ps1')

function Get-Query($i) { foreach ($n in 'queryText', 'query', 'sql') { if ($i.$n) { return [string]$i.$n } } }
function Format-Query([string]$q) { ($q -replace '\s+', ' ').Trim().TrimEnd(';').Trim().ToLowerInvariant() }

$query = Get-Query $ti
if (-not $query) { exit 0 }

$config = Join-Path $agentLocal 'db-environments.json'
$patterns = @('.*(prod|live).*')
if (Test-Path -LiteralPath $config) {
    # A damaged config must not allow production queries: block until the user fixes it.
    try { $patterns = @((Get-Content -LiteralPath $config -Raw -Encoding UTF8 | ConvertFrom-Json).production | Where-Object { $_ }) }
    catch { Block "BLOCKED: $config is not valid JSON. Ask the user to fix it. Format: {`"production`": [`"<database or connection id regex>`"]}" }
}
function Test-Production($i) {
    foreach ($p in $patterns) {
        if ("$($i.connectionId)" -match "^(?:$p)$" -or "$($i.databaseName)" -match "^(?:$p)$") { return $true }
    }
    $false
}

if (-not (Test-Production $ti)) { exit 0 }

$target = "$($ti.databaseName) ($($ti.connectionId))"
$text = Read-Transcript
$want = Format-Query $query
# shortcut: a test run counts even if it returned an error; check the tool result if agents start to skip test fixes.
$tested = $text -and ($text -split "`n" | Where-Object { $_ -match '"type":"assistant"' -and $_ -match 'sql' } | ForEach-Object {
    try { ($_ | ConvertFrom-Json).message.content } catch { }
} | Where-Object { $_.type -eq 'tool_use' -and $_.name -match 'sql' -and (Get-Query $_.input) } | Where-Object {
    -not (Test-Production $_.input) -and (Format-Query (Get-Query $_.input)) -eq $want
} | Select-Object -First 1)
if ($tested) { exit 0 }
Block "BLOCKED: $target is a production database and this query did not run on a test database in this session. Follow the db-query skill: run the same query on test first, then ask the user to approve production."
