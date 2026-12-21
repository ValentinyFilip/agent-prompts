# PreToolUse hook: block .steering/.specs writes and package installs without an approval marker.
# The user creates an empty marker file: .agent-local/approve-steering or .agent-local/approve-install.
# CLI: `! touch <marker>` (a ! command fires no hook). Desktop app: own terminal or File Explorer (! does not run there).
# approve-install: one-shot. approve-steering: approves for 30 minutes ($grantMinutes) the written document and each
# .steering/.specs document that the agent listed in its last turn before the user's last message (the approved message).
# A document is <base>.md and <base>.original.md (dual-file pair), so the original, its compressed copy, and validator fixes
# need one marker.
# The hook deletes the marker on use and blocks the agent from creating a marker or the grant file. Block() is in agent-io.ps1.
param([string]$Agent = 'claude')
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'agent-io.ps1')

$grantMinutes = 30
$grantFile = Join-Path $root '.agent-local/approve-steering.granted'

function Get-MarkerHelp($name) {
    $marker = Join-Path $root ".agent-local/$name"
    $how = if ($isAgy) { 'The user creates it in a terminal or File Explorer.' } else { "CLI: ! touch .agent-local/$name. Desktop app: own terminal or File Explorer (! does not run there)." }
    # A git worktree outside the session root still uses the marker in the session root.
    "After the user approves, the user creates the empty file $marker (session root, also for a git worktree). $how Then retry."
}

function Use-Marker($name, $what) {
    $marker = Join-Path $root ".agent-local/$name"
    # return, not exit: the next segments of a shell command still need their checks.
    if (Test-Path $marker) { Remove-Item $marker -Force; return }
    Block "BLOCKED: $what needs approval. Halt and show the user what you want to do. $(Get-MarkerHelp $name)"
}

# One approval covers one document: <base>.md and <base>.original.md have the same key.
function Get-DocKey([string]$p) {
    if (-not [IO.Path]::IsPathRooted($p)) { $p = Join-Path $root $p }
    (([IO.Path]::GetFullPath($p) -replace '\\', '/') -replace '(\.original)?\.md$', '').ToLowerInvariant()
}

# Keys of the .steering/.specs documents in the agent's last turn before the user's last message: the message the user
# approved with the marker. Claude Code only: Antigravity transcripts have another format, so the grant there is one document.
function Get-ListedDocKeys {
    $text = if ($isAgy) { $null } else { Read-Transcript }
    if (-not $text) { return }
    $lines = $text -split "`n"
    $seenUser = $false
    $said = New-Object System.Collections.Generic.List[string]
    for ($i = $lines.Count - 1; $i -ge 0; $i--) {
        $l = $lines[$i]
        if ($l -match '"type":"user"' -and $l -notmatch '"tool_result"' -and $l -notmatch '"isMeta":true') {
            if ($seenUser -and $said.Count) { break }
            $seenUser = $true; continue
        }
        if (-not $seenUser -or $l -notmatch '"type":"assistant"' -or $l -notmatch '"type":"text"') { continue }
        try { ($l | ConvertFrom-Json).message.content | Where-Object { $_.type -eq 'text' } | ForEach-Object { $said.Add($_.text) } } catch { }
    }
    [regex]::Matches(($said -join "`n"), '[^\s`''"<>|*()\[\]]*\.(?:steering|specs)[\\/][^\s`''"<>|*()\[\]]+?\.md(?![\w.])') |
        ForEach-Object { Get-DocKey $_.Value }
}

function Use-SteeringApproval([string]$p, $what) {
    $key = Get-DocKey $p
    $marker = Join-Path $root '.agent-local/approve-steering'
    if (Test-Path $marker) {
        Remove-Item $marker -Force
        $keys = @($key) + @(Get-ListedDocKeys) | Select-Object -Unique
        Set-Content -LiteralPath $grantFile -Value (@([DateTime]::UtcNow.Ticks) + $keys) -Encoding UTF8
        return
    }
    if (Test-Path -LiteralPath $grantFile) {
        # A damaged grant file counts as no grant. An exception here would end the hook with exit 1, which allows the call.
        try {
            $grant = @(Get-Content -LiteralPath $grantFile -Encoding UTF8)
            $age = [TimeSpan]::FromTicks([DateTime]::UtcNow.Ticks - [long]$grant[0])
            $granted = $grant.Count -ge 2 -and (@($grant | Select-Object -Skip 1) -contains $key) -and $age.TotalMinutes -lt $grantMinutes
        } catch { $granted = $false }
        if ($granted) { return }
    }
    Block "BLOCKED: $what needs approval. Halt and show the user what you want to do. One marker covers, for $grantMinutes minutes, this document, its .original.md pair, and each .steering/.specs document path that you list in the message that the user approves. $(Get-MarkerHelp 'approve-steering')"
}

$guardedPath = '(^|[\\/])\.(steering|specs)([\\/]|$)'
$markerPath = '(^|[\\/])\.agent-local[\\/]approve-(steering|install)(\.granted)?$'

# Playbook gate: true if this session already invoked a work playbook (Skill tool or /command).
# grill alone does not count: it ends by invoking vibe or spec.
# Fails open when the transcript is missing. An escaped mention (\"skill\") in text does not match.
function Test-PlaybookStarted {
    $text = Read-Transcript
    if ($null -eq $text) { return $true }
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
    Use-SteeringApproval $path "Write to $path"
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
        if (Test-Guarded $t) { Use-SteeringApproval (Unquote $t) "Shell write to $(Unquote $t)" }
    }
}
exit 0
