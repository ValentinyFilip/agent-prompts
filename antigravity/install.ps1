# Install the playbooks into Google Antigravity, global scope (~/.gemini).
# Shared with Claude Code (copied unchanged): skills/ (without setup and setup-project), chat/helpdesk-reply, hooks/*.ps1.
# Antigravity only (this folder): .gemini/GEMINI.md, .gemini/config/{rules,agents,hooks.json}.
# Usage: pwsh -NoProfile -File antigravity/install.ps1 [-GeminiHome <dir>]
param([string]$GeminiHome = (Join-Path $HOME '.gemini'))
$ErrorActionPreference = 'Stop'

$port = Join-Path $PSScriptRoot '.gemini'
$skills = Join-Path $PSScriptRoot '../skills'
$hooks = Join-Path $PSScriptRoot '../hooks'
$target = Join-Path $GeminiHome 'config'
$hooksJson = Join-Path $target 'hooks.json'
$ours = @((Get-Content "$port/config/hooks.json" -Raw | ConvertFrom-Json).PSObject.Properties.Name)

# Stop if hooks.json has hooks that are not ours: merge it by hand.
if (Test-Path $hooksJson) {
    $foreign = @((Get-Content $hooksJson -Raw | ConvertFrom-Json).PSObject.Properties.Name | Where-Object { $_ -notin $ours })
    if ($foreign.Count) { throw "$hooksJson has other hooks ($($foreign -join ', ')). Merge by hand, then rerun." }
}

$backup = "$GeminiHome-backup-" + (Get-Date -Format 'yyyyMMdd-HHmmss')
New-Item -ItemType Directory $backup | Out-Null
if (Test-Path $target) { Copy-Item $target (Join-Path $backup 'config') -Recurse }
if (Test-Path "$GeminiHome/GEMINI.md") { Copy-Item "$GeminiHome/GEMINI.md" $backup }
"backup: $backup"

New-Item -ItemType Directory -Force "$target/skills", "$target/hooks" | Out-Null
Copy-Item "$port/GEMINI.md" $GeminiHome -Force
Copy-Item "$port/config/rules", "$port/config/agents" $target -Recurse -Force
@(Get-ChildItem $skills -Directory -Exclude setup, setup-project) + @(Get-Item (Join-Path $PSScriptRoot '../chat/helpdesk-reply')) | ForEach-Object { Copy-Item $_.FullName "$target/skills" -Recurse -Force }
Copy-Item "$hooks/*.ps1" "$target/hooks" -Force
# hooks.json names the scripts by absolute path.
$json = (Get-Content "$port/config/hooks.json" -Raw).Replace('{{GEMINI_HOME}}', $GeminiHome.Replace('\', '/'))
[IO.File]::WriteAllText($hooksJson, $json, (New-Object Text.UTF8Encoding $false))

# External skills that the playbooks name: copy from the Claude Code install if Antigravity does not have them.
foreach ($name in 'simple-english', 'controlled-czech', 'ponytail') {
    $dst = Join-Path $target "skills/$name"
    if (Test-Path $dst) { continue }
    $found = Get-ChildItem (Join-Path $HOME '.claude') -Recurse -Filter SKILL.md -ErrorAction SilentlyContinue |
        Where-Object { $_.Directory.Name -eq $name -and $_.FullName -notmatch '[\\/](projects|backup)[\\/]' } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($found) { Copy-Item $found.Directory.FullName $dst -Recurse } else { "WARNING: skill $name not found in ~/.claude. Install it for Antigravity by hand." }
}
'installed. Start a new Antigravity session to load the changes.'
