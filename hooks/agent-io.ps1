# Shared hook input and output for Claude Code and Google Antigravity. Dot-source it after `param([string]$Agent = 'claude')`.
# Claude Code: stdin {tool_name, tool_input, transcript_path, cwd}. Block or feedback = exit 2 + stderr.
# Antigravity: stdin {toolCall{name,args}, transcriptPath, workspacePaths, conversationId}. Block = exit 0 + {"decision":"deny","reason"}.
#   PostToolUse output cannot reach the agent, so feedback goes to a temp file. antigravity-feedback.ps1 (PreInvocation) injects it.
# Sets: $hookInput, $tool (Claude Code tool name), $ti (file_path, command, old_string, new_string), $root, $agentLocal, $transcript.

$isAgy = $Agent -eq 'antigravity'
# stdin is UTF-8. [Console]::In decodes it with the OEM code page, which breaks letters such as r with caron.
$hookInput = if ([Console]::IsInputRedirected) { (New-Object IO.StreamReader([Console]::OpenStandardInput(), [Text.Encoding]::UTF8)).ReadToEnd() | ConvertFrom-Json } else { [pscustomobject]@{} }
if (-not $hookInput) { $hookInput = [pscustomobject]@{} }

# Antigravity args can be JSON-encoded strings ("\"C:\\x\""). Decode them.
function Get-ArgValue($argsObj, [string[]]$names) {
    foreach ($n in $names) {
        $v = $argsObj.$n
        if ($null -eq $v -or $v -eq '') { continue }
        if ($v -is [string] -and $v.Length -ge 2 -and $v.StartsWith('"') -and $v.EndsWith('"')) { try { $v = $v | ConvertFrom-Json } catch { } }
        return $v
    }
}

if ($isAgy) {
    # Old (CLI 1.0) and current tool names. run_command maps to Bash: the guard tokenizes both shells the same way.
    $toolMap = @{ write_file = 'Write'; write_to_file = 'Write'; edit_file = 'Edit'; replace_file_content = 'Edit'; multi_replace_file_content = 'MultiEdit'; run_command = 'Bash' }
    $a = $hookInput.toolCall.args
    $tool = $toolMap[[string]$hookInput.toolCall.name]
    $ti = [pscustomobject]@{
        # CLI 1.5: Path, Target, Replacement. CLI 1.0: TargetFile, TargetContent, ReplacementContent.
        file_path  = Get-ArgValue $a 'Path', 'TargetFile', 'file_path', 'filePath', 'AbsolutePath'
        command    = Get-ArgValue $a 'CommandLine', 'command'
        old_string = Get-ArgValue $a 'Target', 'TargetContent', 'old_string'
        new_string = Get-ArgValue $a 'Replacement', 'ReplacementContent', 'new_string'
    }
    $transcript = $hookInput.transcriptPath
    # Air (ACP) sends the conversation database (conversations\<id>.db). The text transcript is in brain\<id>\.system_generated\logs.
    if ($transcript -and $transcript -notlike '*.jsonl' -and $hookInput.conversationId) {
        $transcript = Join-Path (Split-Path (Split-Path $transcript)) "brain\$($hookInput.conversationId)\.system_generated\logs\transcript.jsonl"
    }
    $root = @($hookInput.workspacePaths)[0]
    if (-not $root) { $root = $hookInput.cwd }
} else {
    $tool = $hookInput.tool_name
    $ti = $hookInput.tool_input
    $transcript = $hookInput.transcript_path
    $root = $env:CLAUDE_PROJECT_DIR
    if (-not $root) { $root = $hookInput.cwd }
}
if (-not $root) { $root = (Get-Location).Path }

# .agent-local/ of the session root. A session that starts in a subfolder (src/Api) uses the one at the git top.
$agentLocal = Join-Path $root '.agent-local'
if (-not (Test-Path -LiteralPath $agentLocal)) {
    # try: with $ErrorActionPreference = 'Stop', Windows PowerShell 5.1 turns git stderr (not a repository) into an error.
    try { $gitTop = & git -C $root rev-parse --show-toplevel 2>$null } catch { $gitTop = $null }
    if ($gitTop -and (Test-Path -LiteralPath (Join-Path $gitTop.Trim() '.agent-local'))) { $agentLocal = Join-Path $gitTop.Trim() '.agent-local' }
}

# PreToolUse: stop the tool call with a message for the agent.
function Block($msg) {
    if ($isAgy) { @{ decision = 'deny'; reason = $msg } | ConvertTo-Json -Compress; exit 0 }
    [Console]::Error.WriteLine($msg); exit 2
}

# PostToolUse: send a message (build or validator errors) to the agent.
function Send-Feedback([string[]]$lines) {
    if ($isAgy) {
        Add-Content -LiteralPath (Get-FeedbackFile) -Value $lines -Encoding UTF8
        exit 0
    }
    $lines | ForEach-Object { [Console]::Error.WriteLine($_) }
    exit 2
}

# Nearest *.csproj at or above the folder of $path, or $null.
function Get-NearestProject([string]$path) {
    $dir = Split-Path ([IO.Path]::GetFullPath($path)) -Parent
    while ($dir) {
        $project = Get-ChildItem $dir -Filter *.csproj -File | Select-Object -First 1
        if ($project) { return $project }
        $parent = Split-Path $dir -Parent
        if ($parent -eq $dir) { return $null }
        $dir = $parent
    }
}

# Split a shell command into segments (arrays of tokens). Quoted strings stay one token, so text inside quotes never counts
# as a command or operator.
# shortcut: no escape handling, no subshells, no `bash -c "..."`; a crafted command can evade it.
function Split-ShellCommand([string]$cmd) {
    $segments = New-Object System.Collections.Generic.List[object]
    $current = New-Object System.Collections.Generic.List[string]
    foreach ($m in [regex]::Matches($cmd, '"[^"]*"|''[^'']*''|&&|\|\||[;|\r\n]|\d?>>?|[^\s"''<>;|&]+')) {
        if ($m.Value -match '^(&&|\|\||[;|\r\n])$') { if ($current.Count) { $segments.Add($current.ToArray()) }; $current.Clear() }
        else { $current.Add($m.Value) }
    }
    if ($current.Count) { $segments.Add($current.ToArray()) }
    return , $segments
}

function Unquote($t) { if ($t -match '^(["''])(.*)\1$') { $Matches[2] } else { $t } }

# Full path of a shell path argument, or $null if it cannot be known (variable, ~) or is a POSIX path such as /tmp.
function Resolve-ShellPath([string]$p, $base) {
    if (-not $p -or $p -match '[$`%]|^~') { return $null }
    $p = $p -replace '^/([A-Za-z])(/|$)', '$1:/'
    if ($p.StartsWith('/')) { return $null }
    # Windows PowerShell 5.1 throws on wildcards in a path.
    $p = $p -replace '[*?]', '_'
    try {
        if (-not [IO.Path]::IsPathRooted($p)) { if (-not $base) { return $null }; $p = Join-Path $base $p }
        [IO.Path]::GetFullPath($p)
    } catch { $null }
}

# Source and config files of the project that a shell command writes: redirects, writer commands, and sed -i / perl -i.
# Heredoc and here-string bodies are data, not commands.
# shortcut: a write inside a script (python - <<EOF, [IO.File]::WriteAllText) or through xargs is not seen, parse it if it bites.
$writers = 'Set-Content', 'Add-Content', 'Out-File', 'New-Item', 'Copy-Item', 'Move-Item', 'tee', 'touch', 'cp', 'mv'
function Get-ShellWriteTargets([string]$cmd, [string]$cwd) {
    $cmd = [regex]::Replace($cmd, '(?s)<<-?\s*(["'']?)(\w+)\1([^\n]*)\n.*?(?:(?<=\n)\s*\2(?=\s|$)|$)', '$3')
    $cmd = [regex]::Replace($cmd, '(?s)@(["''])\r?\n.*?\r?\n\1@', 'text')
    $source = '\.(cs|csproj|razor|cshtml|props|targets|slnx?|tsx?|jsx?|css|scss|html|sql|json|ya?ml|xml|config|ps1|psm1|sh|py|md)$'
    $top = [IO.Path]::GetFullPath($root).TrimEnd('\') + '\'
    $base = if ($cwd) { $cwd } else { $root }
    foreach ($seg in (Split-ShellCommand $cmd)) {
        $words = @($seg | Select-Object -Skip 1 | Where-Object { $_ -notmatch '^-' })
        if ($seg[0] -in 'cd', 'pushd', 'Set-Location') { $base = if ($words.Count) { Resolve-ShellPath (Unquote $words[-1]) $base }; continue }
        $targets = @(for ($i = 0; $i + 1 -lt $seg.Count; $i++) { if ($seg[$i] -match '^\d?>>?$') { $seg[$i + 1] } })
        if ($seg[0] -in 'cp', 'mv', 'Copy-Item', 'Move-Item') { $targets += $words | Select-Object -Last 1 }
        elseif ($seg[0] -in $writers) { $targets += $words }
        elseif ($seg[0] -in 'sed', 'perl' -and ($seg -match '^(-[nErszp0-9]*i|--in-place)')) { $targets += $words }
        foreach ($t in $targets) {
            $full = Resolve-ShellPath (Unquote $t) $base
            if ($full -match $source -and $full.StartsWith($top, [StringComparison]::OrdinalIgnoreCase)) { $full }
        }
    }
}

# Full transcript text, or $null if it is missing or cannot be read.
# The running agent keeps the transcript open for writing (Antigravity in Air): share ReadWrite, or the open fails.
function Read-Transcript {
    if (-not $transcript -or -not (Test-Path -LiteralPath $transcript)) { return $null }
    try {
        $fs = [IO.File]::Open($transcript, 'Open', 'Read', 'ReadWrite, Delete')
        try { return (New-Object IO.StreamReader($fs)).ReadToEnd() } finally { $fs.Dispose() }
    } catch { return $null }
}

function Get-FeedbackFile { Join-Path ([IO.Path]::GetTempPath()) "v4-hook-feedback-$($hookInput.conversationId).txt" }

# Antigravity: a transcript line that reads a SKILL.md with a file tool, or the user's /<skill> command.
# The VIEW_FILE result line is written at once. The tool_calls line can come later (Air/ACP writes it out of order).
function Test-SkillUsed([string]$text, [string]$namesRegex) {
    if ($isAgy) {
        return ($text -match "`"type`":`"VIEW_FILE`"[^\r\n]*?File Path: ``?file:///[^``\r\n]*?skills[\\/]+$namesRegex[\\/]+SKILL\.md") -or
               ($text -match "`"name`":`"(view_file|read_file)`",`"args`":\{[^}]*skills[\\/]+$namesRegex[\\/]+SKILL\.md") -or
               ($text -match "`"source`":`"USER[A-Z_]*`"[^\r\n]*?`"content`":`"\s*/$namesRegex\b") -or
               ([string]$hookInput.lastUserInput -match "^\s*/$namesRegex\b")
    }
    ($text -match "`"skill`"\s*:\s*`"(?:[^`"]*[:/])?$namesRegex`"") -or ($text -match "<command-name>/(?:[\w-]+:)?$namesRegex</command-name>")
}
