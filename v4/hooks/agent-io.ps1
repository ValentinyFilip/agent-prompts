# Shared hook input and output for Claude Code and Google Antigravity. Dot-source it after `param([string]$Agent = 'claude')`.
# Claude Code: stdin {tool_name, tool_input, transcript_path, cwd}. Block or feedback = exit 2 + stderr.
# Antigravity: stdin {toolCall{name,args}, transcriptPath, workspacePaths, conversationId}. Block = exit 0 + {"decision":"deny","reason"}.
#   PostToolUse output cannot reach the agent, so feedback goes to a temp file. antigravity-feedback.ps1 (PreInvocation) injects it.
# Sets: $hookInput, $tool (Claude Code tool name), $ti (file_path, command, old_string, new_string), $root, $agentLocal, $transcript.

$isAgy = $Agent -eq 'antigravity'
$hookInput = if ([Console]::IsInputRedirected) { [Console]::In.ReadToEnd() | ConvertFrom-Json } else { [pscustomobject]@{} }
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
    ($text -match "`"skill`"\s*:\s*`"(?:[^`"]*[:/])?$namesRegex`"") -or ($text -match "<command-name>/$namesRegex</command-name>")
}
