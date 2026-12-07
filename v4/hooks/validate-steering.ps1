# PostToolUse hook: after a write to .steering/ or .specs/, run the frontmatter validator.
# Exit 2 sends the validator errors to Claude.
$ErrorActionPreference = 'Stop'

$hookInput = [Console]::In.ReadToEnd() | ConvertFrom-Json
$path = $hookInput.tool_input.file_path
if (-not $path -or $path -notmatch '(^|[\\/])\.(steering|specs)[\\/].*\.md$') { exit 0 }

$validator = @(
    (Join-Path $PSScriptRoot '../skills/steering-write/scripts/validate_frontmatter.py'),      # installed: ~/.claude/hooks
    (Join-Path $PSScriptRoot '../Global/.claude/skills/steering-write/scripts/validate_frontmatter.py')  # repo: v4/hooks
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $validator) { [Console]::Error.WriteLine('validate-steering: validate_frontmatter.py not found.'); exit 2 }

$python = if (Get-Command python -ErrorAction SilentlyContinue) { 'python' } else { 'py' }
$result = & $python $validator $path 2>&1
if ($LASTEXITCODE -eq 0) { exit 0 }
[Console]::Error.WriteLine('FRONTMATTER INVALID. Fix it per the steering-write skill:')
$result | ForEach-Object { [Console]::Error.WriteLine("$_") }
exit 2
