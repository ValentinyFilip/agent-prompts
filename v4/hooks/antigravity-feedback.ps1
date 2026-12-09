# Antigravity PreInvocation hook: inject the feedback that PostToolUse hooks wrote (build and validator errors), then clear it.
# Antigravity ignores PostToolUse output, so agent-io.ps1 Send-Feedback writes to a temp file per conversation.
param([string]$Agent = 'antigravity')
$ErrorActionPreference = 'SilentlyContinue'
. (Join-Path $PSScriptRoot 'agent-io.ps1')

$file = Get-FeedbackFile
if (-not (Test-Path -LiteralPath $file)) { exit 0 }
$text = (Get-Content -LiteralPath $file -Encoding UTF8) -join "`n"
Remove-Item -LiteralPath $file -Force
[Console]::OutputEncoding = [Text.Encoding]::UTF8
@{ injectSteps = @(@{ systemMessage = @{ systemMessage = "HOOK FEEDBACK (fix before you continue):`n$text" } }) } | ConvertTo-Json -Depth 5 -Compress
exit 0
