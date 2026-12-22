# Copy CLAUDE.md and rules/ to ~/.claude: a Claude Code plugin cannot load them. Existing files go to a backup folder.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File user-config/install.ps1 [-ClaudeHome <dir>]
param([string]$ClaudeHome = $(if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }))
$ErrorActionPreference = 'Stop'

$files = @('CLAUDE.md') + @(Get-ChildItem "$PSScriptRoot/rules" -Filter *.md | ForEach-Object { "rules/$($_.Name)" })
$backup = Join-Path $ClaudeHome ('backup-playbooks-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Force "$ClaudeHome/rules", "$backup/rules" | Out-Null
foreach ($f in $files) {
    if (Test-Path "$ClaudeHome/$f") { Copy-Item "$ClaudeHome/$f" "$backup/$f" }
    Copy-Item "$PSScriptRoot/$f" "$ClaudeHome/$f" -Force
    "copied: $f"
}
"backup: $backup"

# Copies from the time before the plugin: a hook would run two times, a skill would appear two times.
$settings = Join-Path $ClaudeHome 'settings.json'
if ((Test-Path $settings) -and (Get-Content $settings -Raw) -match 'hooks/(pre-tool-guard|stop-check)\.ps1') { "WARNING: $settings still registers the old hooks. Remove them, the plugin has its own." }
$old = @('skills', 'agents' | ForEach-Object { Get-ChildItem "$PSScriptRoot/../$_" } | Where-Object { Test-Path "$ClaudeHome/$($_.Parent.Name)$(if (-not $_.PSIsContainer) { $_.Directory.Name })/$($_.Name)" })
if ($old.Count) { "WARNING: $ClaudeHome has old copies of: $($old.Name -join ', '). Remove them, the plugin has its own." }
