# Test skills/setup-project/scripts/setup_project.ps1 on a throwaway repository. Exits 0 if all checks pass.
$script = Join-Path $PSScriptRoot '../skills/setup-project/scripts/setup_project.ps1'
$repo = Join-Path ([IO.Path]::GetTempPath()) ('setup-project-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory $repo | Out-Null
git -C $repo init -q
[IO.File]::WriteAllText("$repo/.gitignore", 'bin/')
$failed = 0
function Check($label, $ok) { if (-not $ok) { $script:failed++ }; "$(if ($ok) { 'PASS' } else { 'FAIL' }) $label" }
function Setup { powershell -NoProfile -ExecutionPolicy Bypass -File $script -Project $repo | Out-Null; $LASTEXITCODE }

Check 'exit 0' ((Setup) -eq 0)
Check 'folders and files created' (-not ('.agent-local/activeContext.md', '.agent-local/sessionProgress.md', '.steering', '.specs', 'CLAUDE.md' | Where-Object { -not (Test-Path "$repo/$_") }))
Check 'no solution: no local-tools.md' (-not (Test-Path "$repo/.agent-local/local-tools.md"))
Check '.gitignore keeps its line' ((Get-Content "$repo/.gitignore") -join '|' -eq 'bin/|/.agent-local/')
[IO.File]::WriteAllText("$repo/CLAUDE.md", 'mine'); [IO.File]::WriteAllText("$repo/App.slnx", '')
Check 'second run exit 0' ((Setup) -eq 0)
Check 'CLAUDE.md not overwritten' ([IO.File]::ReadAllText("$repo/CLAUDE.md") -eq 'mine')
Check '.gitignore not changed again' (@(Get-Content "$repo/.gitignore").Count -eq 2)
Check 'solution: local-tools.md created' (Test-Path "$repo/.agent-local/local-tools.md")
Check 'optional files only on request' (-not (Test-Path "$repo/.editorconfig"))
[IO.File]::WriteAllText("$repo/REVIEW.md", 'mine')
powershell -NoProfile -ExecutionPolicy Bypass -File $script -Project $repo -With all | Out-Null
Check '-With all: every template copied' ($LASTEXITCODE -eq 0 -and -not ('scripts/check.ps1', '.claude/skills/verify/SKILL.md', '.claude/settings.json', '.editorconfig', 'Directory.Build.props' | Where-Object { -not (Test-Path "$repo/$_") }))
Check '-With all: existing file kept' ([IO.File]::ReadAllText("$repo/REVIEW.md") -eq 'mine')
powershell -NoProfile -ExecutionPolicy Bypass -File $script -Project $repo -With 'nope.txt' 2>&1 | Out-Null
Check 'unknown template: error' ($LASTEXITCODE -ne 0)
Remove-Item $repo -Recurse -Force
exit [int]($failed -gt 0)
