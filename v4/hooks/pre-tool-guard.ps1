# PreToolUse hook: block .steering/.specs writes and package installs without a one-shot approval marker.
# The user creates an empty marker file: .agent-local/approve-steering or .agent-local/approve-install.
# CLI: `! touch <marker>` (a ! command fires no hook). Desktop app: own terminal or File Explorer (! does not run there).
# The hook deletes the marker on use and blocks the agent from creating one. Block() is in agent-io.ps1.
param([string]$Agent = 'claude')
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'agent-io.ps1')

function Use-Marker($name, $what) {
    $marker = Join-Path $root ".agent-local/$name"
    if (Test-Path $marker) { Remove-Item $marker -Force; exit 0 }
    $how = if ($isAgy) { 'The user creates it in a terminal or File Explorer.' } else { "CLI: ! touch .agent-local/$name. Desktop app: own terminal or File Explorer (! does not run there)." }
    Block "BLOCKED: $what needs approval. Halt and show the user what you want to do. After the user approves, the user creates the empty file $marker. $how Then retry."
}

$guardedPath = '(^|[\\/])\.(steering|specs)([\\/]|$)'
$markerPath = '(^|[\\/])\.agent-local[\\/]approve-(steering|install)$'

# Playbook gate: true if this session already invoked a work playbook (Skill tool or /command).
# grill alone does not count: it ends by invoking vibe or spec.
# Fails open when the transcript is missing. An escaped mention (\"skill\") in text does not match.
function Test-PlaybookStarted {
    if (-not $transcript -or -not (Test-Path -LiteralPath $transcript)) { return $true }
    # The running agent keeps the transcript open for writing (Antigravity in Air): share ReadWrite, or the open fails.
    try {
        $fs = [IO.File]::Open($transcript, 'Open', 'Read', 'ReadWrite, Delete')
        try { $text = (New-Object IO.StreamReader($fs)).ReadToEnd() } finally { $fs.Dispose() }
    } catch { return $true }
    Test-SkillUsed $text '(vibe|spec|tdd-task|steering-write)'
}

if ($tool -in 'Write', 'Edit', 'MultiEdit', 'NotebookEdit') {
    $path = if ($ti.file_path) { $ti.file_path } else { $ti.notebook_path }
    if ($path -match $markerPath) { Block 'BLOCKED: only the user creates approval markers.' }
    if ($path -notmatch '(^|[\\/])\.agent-local[\\/]' -and -not (Test-PlaybookStarted)) {
        Block 'BLOCKED: no work playbook ran in this session. Invoke grill, show the GRILL block, then invoke vibe or spec. Then retry this edit.'
    }
    if ($path -notmatch $guardedPath) { exit 0 }
    # A tasks checkbox tick ([ ] -> [x]) after a verified sub-task needs no approval.
    if ($tool -eq 'Edit' -and (Split-Path $path -Leaf) -like 'tasks*.md' -and $ti.old_string -ne $ti.new_string -and
        ($ti.old_string -replace '\[ \]', '[x]') -ceq $ti.new_string) { exit 0 }
    Use-Marker 'approve-steering' "Write to $path"
}

if ($tool -notin 'Bash', 'PowerShell') { exit 0 }

# Tokenize: quoted strings stay one token, so text inside quotes never counts as a command or operator.
# shortcut: no escape handling, no subshells, no `bash -c "..."`; a crafted command can evade it.
$tokens = @([regex]::Matches([string]$ti.command, '"[^"]*"|''[^'']*''|&&|\|\||[;|\r\n]|\d?>>?|[^\s"''<>;|&]+') | ForEach-Object { $_.Value })
$segments = New-Object System.Collections.Generic.List[object]
$current = New-Object System.Collections.Generic.List[string]
foreach ($t in $tokens) {
    if ($t -match '^(&&|\|\||[;|\r\n])$') { if ($current.Count) { $segments.Add($current.ToArray()) }; $current.Clear() }
    else { $current.Add($t) }
}
if ($current.Count) { $segments.Add($current.ToArray()) }

function Unquote($t) { if ($t -match '^(["''])(.*)\1$') { $Matches[2] } else { $t } }
function Test-Guarded($t) { $p = Unquote $t; ($p -match $guardedPath) -or ($p -match $markerPath) }

$installer = '^(dotnet\s+add\s+(\S+\s+)?package|npm\s+(install|i|add)|pnpm\s+(add|install|i)|yarn\s+add|pip3?\s+install|python3?\s+-m\s+pip\s+install|py\s+(-3\S*\s+)?-m\s+pip\s+install|uv\s+(add|pip\s+install)|Install-Package|Install-Module)(\s|$)'
$writers = 'Set-Content', 'Add-Content', 'Out-File', 'New-Item', 'Copy-Item', 'Move-Item', 'tee', 'touch', 'cp', 'mv'

foreach ($seg in $segments) {
    # Installer words must be unquoted command words at the start of the segment.
    if ((($seg | Where-Object { $_ -notmatch '^["'']' }) -join ' ') -match $installer) {
        Use-Marker 'approve-install' "Package install ($($seg -join ' '))"
    }
    $targets = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $seg.Count; $i++) {
        if ($seg[$i] -match '^\d?>>?$' -and $i + 1 -lt $seg.Count) { $targets.Add($seg[$i + 1]) }
    }
    if ($seg[0] -in $writers) {
        # Every non-flag argument of a writer counts as a possible target (Set-Content x y: y is content, harmless).
        $seg | Select-Object -Skip 1 | Where-Object { $_ -notmatch '^-' } | ForEach-Object { $targets.Add($_) }
    }
    foreach ($t in $targets) {
        if ((Unquote $t) -match $markerPath) { Block 'BLOCKED: only the user creates or changes approval markers.' }
        if (Test-Guarded $t) { Use-Marker 'approve-steering' "Shell write to $(Unquote $t)" }
    }
}
exit 0
