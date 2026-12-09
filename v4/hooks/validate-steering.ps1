# PostToolUse hook: after a write to .steering/ or .specs/, run the frontmatter validator.
# Send-Feedback (agent-io.ps1) sends the validator errors to the agent.
param([string]$Agent = 'claude')
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'agent-io.ps1')

$path = $ti.file_path
if (-not $path -or $path -notmatch '(^|[\\/])\.(steering|specs)[\\/].*\.md$') { exit 0 }

$validator = @(
    (Join-Path $PSScriptRoot '../skills/steering-write/scripts/validate_frontmatter.py'),      # installed: ~/.claude/hooks
    (Join-Path $PSScriptRoot '../Global/.claude/skills/steering-write/scripts/validate_frontmatter.py')  # repo: v4/hooks
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $validator) { Send-Feedback 'validate-steering: validate_frontmatter.py not found.' }

$python = if (Get-Command python -ErrorAction SilentlyContinue) { 'python' } else { 'py' }
$result = & $python $validator $path 2>&1
if ($LASTEXITCODE -eq 0) { exit 0 }
Send-Feedback (@('FRONTMATTER INVALID. Fix it per the steering-write skill:') + @($result | ForEach-Object { "$_" }))
