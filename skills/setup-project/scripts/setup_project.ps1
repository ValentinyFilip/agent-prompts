# Create the missing playbook files of a repository from templates/project. Never overwrites a file.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File setup_project.ps1 -Project <repository root> [-With "REVIEW.md,.editorconfig" | -With all]
# -With: the optional templates to copy. The text in <> must be filled in after the copy.
param([Parameter(Mandatory)][string]$Project, [string]$With = '')
$ErrorActionPreference = 'Stop'
$templates = Join-Path $PSScriptRoot '../../../templates/project'
$Project = (Resolve-Path -LiteralPath $Project).Path
if (-not (Test-Path -LiteralPath (Join-Path $Project '.git'))) { throw "$Project is not the root of a git repository." }

foreach ($dir in '.agent-local', '.steering', '.specs') {
    $path = Join-Path $Project $dir
    if (Test-Path -LiteralPath $path) { "exists:  $dir/" } else { New-Item -ItemType Directory $path | Out-Null; "created: $dir/" }
}

function Add-Missing($rel, $text) {
    $path = Join-Path $Project $rel
    if (Test-Path -LiteralPath $path) { "exists:  $rel"; return }
    [IO.File]::WriteAllText($path, $text)
    "created: $rel"
}
Add-Missing '.agent-local/activeContext.md' "# Active Context`n"
Add-Missing '.agent-local/sessionProgress.md' "# Session Progress`n"
$solution = Get-ChildItem -LiteralPath $Project -Recurse -Depth 3 -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.sln', '.slnx' } | Select-Object -First 1
if ($solution) { Add-Missing '.agent-local/local-tools.md' ([IO.File]::ReadAllText((Join-Path $templates '.agent-local/local-tools.md'))) }
Add-Missing 'CLAUDE.md' ([IO.File]::ReadAllText((Join-Path $templates 'CLAUDE.md')))

& git -C $Project check-ignore -q .agent-local/activeContext.md
if ($LASTEXITCODE -eq 1) {
    $ignore = Join-Path $Project '.gitignore'
    $old = if (Test-Path -LiteralPath $ignore) { [IO.File]::ReadAllText($ignore) } else { '' }
    $nl = if ($old.Contains("`r`n")) { "`r`n" } else { "`n" }
    $gap = if ($old -and -not $old.EndsWith("`n")) { $nl } else { '' }
    [IO.File]::AppendAllText($ignore, "$gap/.agent-local/$nl")
    'added:   /.agent-local/ to .gitignore'
}
$optional = 'scripts/check.ps1', '.claude/skills/verify/SKILL.md', 'REVIEW.md', '.claude/settings.json', '.editorconfig', 'Directory.Build.props'
$selected = if ($With -eq 'all') { $optional } else { @($With -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
$unknown = @($selected | Where-Object { $_ -notin $optional })
if ($unknown.Count) { throw "Unknown template: $($unknown -join ', '). Known: $($optional -join ', ')" }
foreach ($rel in $optional) {
    if ($rel -in $selected) {
        New-Item -ItemType Directory -Force (Split-Path (Join-Path $Project $rel)) | Out-Null
        Add-Missing $rel ([IO.File]::ReadAllText((Join-Path $templates $rel)))
    } elseif (-not (Test-Path -LiteralPath (Join-Path $Project $rel))) { "optional, missing: $rel" }
}
exit 0
