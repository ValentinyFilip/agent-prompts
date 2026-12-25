# Dry-run the hooks: pipe sample hook JSON to each hook and compare the result with the expected one.
# Results: allow = exit 0, block = exit 2 (ask = exit 0 with permissionDecision "ask", not used by these hooks).
# Usage: pwsh -NoProfile -File tests/hooks-dryrun.ps1 [-Hooks <hooks dir>]
# Needs: Windows PowerShell 5.1 (the hooks run in it), Python 3 (validator), .NET SDK (build hook).
param([string]$Hooks = (Join-Path $PSScriptRoot '../hooks'))
$Hooks = (Resolve-Path $Hooks).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("v4-hook-dryrun-" + [guid]::NewGuid().ToString('N').Substring(0, 8))

# Throwaway project.
New-Item -ItemType Directory "$root/.steering", "$root/.agent-local", "$root/.specs/f", "$root/app" -Force | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'valid/.steering/projects/acme-billing/acme-billing.md') "$root/.steering/tech.md"
Set-Content "$root/.agent-local/activeContext.md" 'Focus: demo task.'
Set-Content "$root/.agent-local/sessionProgress.md" "- [x] done item`n- [ ] open item A"
Set-Content "$root/app/app.csproj" '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Library</OutputType><TargetFramework>net10.0</TargetFramework><Nullable>enable</Nullable></PropertyGroup></Project>'
Set-Content "$root/app/Ok.cs" 'namespace App; public static class Ok { public static int One() => 1; }'

# Windows PowerShell 5.1 pipes ASCII to a native command by default. The hooks read UTF-8.
$OutputEncoding = New-Object Text.UTF8Encoding $false
$script:failed = 0
function P($rel) { (Join-Path $root $rel).Replace('\', '/') }
function Mark($name) { New-Item -ItemType File "$root/.agent-local/$name" -Force | Out-Null }
function Run($hook, $expect, $label, $obj, $projectDir = $root, $agent = 'claude') {
    $env:CLAUDE_PROJECT_DIR = if ($agent -eq 'claude') { $projectDir } else { '' }
    $json = $obj | ConvertTo-Json -Depth 6 -Compress
    $out = @($json | powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Hooks $hook) -Agent $agent 2>&1)
    $code = $LASTEXITCODE
    $got = if ($code -eq 2 -or ($code -eq 0 -and ($out -join '') -match '"decision":"deny"')) { 'block' } elseif ($code -eq 0 -and ($out -join '') -match '"permissionDecision":"ask"') { 'ask' } elseif ($code -eq 0) { 'allow' } else { "exit $code" }
    $ok = $got -eq $expect
    if (-not $ok) { $script:failed++ }
    '{0} {1,-34} {2,-5} (want {3,-5}) {4}' -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $hook, $got, $expect, $label
    $out | Select-Object -First 8 | ForEach-Object { "       $_" }
}
function Shell($expect, $cmd, $tool = 'Bash') { Run 'pre-tool-guard.ps1' $expect "$tool`: $cmd" @{ tool_name = $tool; tool_input = @{ command = $cmd } } }
function FileTool($expect, $label, $tool, $inp) { Run 'pre-tool-guard.ps1' $expect $label @{ tool_name = $tool; tool_input = $inp } }

'## session-start-steering-index'
Run 'session-start-steering-index.ps1' 'allow' 'index + memory printed, systemMessage for the user' @{ cwd = $root }
Run 'session-start-steering-index.ps1' 'allow' 'no .steering: absent notice' @{ cwd = "$root/app" } "$root/app"

'## pre-tool-guard: file tools'
FileTool 'allow' 'Write source file' 'Write' @{ file_path = (P 'app/X.cs') }
FileTool 'block' 'Write .steering without marker' 'Write' @{ file_path = (P '.steering/tech.md') }
FileTool 'block' 'Write .steering without marker (Windows path)' 'Write' @{ file_path = (Join-Path $root '.steering\tech.md') }
Mark 'approve-steering'
FileTool 'allow' 'Write .steering with marker (consumed)' 'Write' @{ file_path = (P '.steering/tech.md') }
"       marker left after use: $(Test-Path "$root/.agent-local/approve-steering")"
FileTool 'allow' 'Write same document again (grant, validator fix)' 'Write' @{ file_path = (P '.steering/tech.md') }
FileTool 'allow' 'Write .original.md pair (grant)' 'Write' @{ file_path = (P '.steering/tech.original.md') }
Shell 'allow' 'echo x > .steering/tech.md   (grant, relative path)'
FileTool 'block' 'Write other document during grant' 'Write' @{ file_path = (P '.steering/other.md') }
FileTool 'block' 'Write grant file' 'Write' @{ file_path = (P '.agent-local/approve-steering.granted') }
Shell 'block' 'touch .agent-local/approve-steering.granted'
Shell 'block' 'echo x > .steering/tech.md && pip install requests   (grant does not skip the next segment)'
Set-Content "$root/.agent-local/approve-steering.granted" @(([DateTime]::UtcNow.AddMinutes(-31)).Ticks, ((Join-Path $root '.steering/tech') -replace '\\', '/').ToLowerInvariant())
FileTool 'block' 'Write same document after grant expired' 'Write' @{ file_path = (P '.steering/tech.md') }
Set-Content "$root/.agent-local/approve-steering.granted" 'damaged'
FileTool 'block' 'Write .steering, damaged grant file' 'Write' @{ file_path = (P '.steering/tech.md') }
Remove-Item "$root/.agent-local/approve-steering.granted"
FileTool 'allow' 'Edit tasks.md tick [ ] -> [x]' 'Edit' @{ file_path = (P '.specs/f/tasks.md'); old_string = '- [ ] 1.1 Add table'; new_string = '- [x] 1.1 Add table' }
FileTool 'block' 'Edit tasks.md beyond a tick' 'Edit' @{ file_path = (P '.specs/f/tasks.md'); old_string = '- [ ] 1.1 Add table'; new_string = '- [x] 1.1 Add tables' }
FileTool 'block' 'Write approval marker' 'Write' @{ file_path = (P '.agent-local/approve-install') }

'## pre-tool-guard: playbook gate'
function Transcript($name, $line) { $p = "$root/t-$name.jsonl"; Set-Content $p $line -Encoding UTF8; $p }
function SkillLine($skill) { '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"' + $skill + '"}}]}}' }
$noSkill = Transcript 'none' (SkillLine 'simple-english')
$grillOnly = Transcript 'grill' (SkillLine 'grill')
$withVibe = Transcript 'vibe' ((SkillLine 'grill') + "`n" + (SkillLine 'vibe'))
$scopedSpec = Transcript 'spec' (SkillLine 'friday:spec')
$mention = Transcript 'mention' '{"type":"user","message":{"content":"text mentions \"skill\":\"vibe\" only"}}'
Run 'pre-tool-guard.ps1' 'block' 'Edit source, no playbook in transcript' @{ tool_name = 'Edit'; transcript_path = $noSkill; tool_input = @{ file_path = (P 'app/Ok.cs') } }
Run 'pre-tool-guard.ps1' 'block' 'Edit source, grill only' @{ tool_name = 'Edit'; transcript_path = $grillOnly; tool_input = @{ file_path = (P 'app/Ok.cs') } }
Run 'pre-tool-guard.ps1' 'block' 'Edit source, escaped mention only' @{ tool_name = 'Edit'; transcript_path = $mention; tool_input = @{ file_path = (P 'app/Ok.cs') } }
Run 'pre-tool-guard.ps1' 'allow' 'Edit source, grill + vibe' @{ tool_name = 'Edit'; transcript_path = $withVibe; tool_input = @{ file_path = (P 'app/Ok.cs') } }
Run 'pre-tool-guard.ps1' 'allow' 'Edit source, scoped spec' @{ tool_name = 'Edit'; transcript_path = $scopedSpec; tool_input = @{ file_path = (P 'app/Ok.cs') } }
$setupProject = Transcript 'setup-project' (SkillLine 'friday:setup-project')
Run 'pre-tool-guard.ps1' 'allow' 'Edit CLAUDE.md, setup-project' @{ tool_name = 'Edit'; transcript_path = $setupProject; tool_input = @{ file_path = (P 'CLAUDE.md') } }
Run 'pre-tool-guard.ps1' 'allow' 'Write ~/.agent-local/tasks.md, no playbook' @{ tool_name = 'Write'; transcript_path = $noSkill; tool_input = @{ file_path = 'C:/Users/u/.agent-local/tasks.md' } }
$typed = Transcript 'typed' '{"type":"user","message":{"content":"<command-name>/friday:vibe</command-name>"}}'
Run 'pre-tool-guard.ps1' 'allow' 'Edit source, user typed /friday:vibe' @{ tool_name = 'Edit'; transcript_path = $typed; tool_input = @{ file_path = (P 'app/Ok.cs') } }
Run 'pre-tool-guard.ps1' 'allow' 'Edit .agent-local, no playbook' @{ tool_name = 'Edit'; transcript_path = $noSkill; tool_input = @{ file_path = (P '.agent-local/activeContext.md') } }

'## pre-tool-guard: playbook gate for shell writes'
function ShellGate($expect, $label, $cmd, $tool = 'Bash', $tp = $noSkill, $cwd = $root) { Run 'pre-tool-guard.ps1' $expect "shell gate: $label" @{ tool_name = $tool; transcript_path = $tp; cwd = $cwd; tool_input = @{ command = $cmd } } }
ShellGate 'block' 'sed -i on a source file' "sed -i 's/One/Two/' app/Ok.cs"
ShellGate 'block' 'sed -i with a glob' "sed -i 's/One/Two/' app/*.cs"
ShellGate 'block' 'heredoc to a source file' "cat > app/X.cs <<'EOF'`nclass X { }`nEOF"
ShellGate 'block' 'cd, then redirect' 'cd app && echo x > X.cs'
ShellGate 'block' 'Git Bash absolute path' ("echo x > '" + ((P 'app/X.cs') -replace '^([A-Za-z]):', '/$1') + "'")
ShellGate 'block' 'Set-Content' 'Set-Content app/X.cs "x"' 'PowerShell'
ShellGate 'block' 'cp into the project' 'cp /tmp/X.cs app/X.cs'
ShellGate 'allow' 'sed -i after vibe' "sed -i 's/One/Two/' app/Ok.cs" 'Bash' $withVibe
ShellGate 'allow' 'sed without -i' "sed -n '1,5p' app/Ok.cs"
ShellGate 'allow' 'read and redirect stderr' 'cat app/Ok.cs 2>&1 | head -5'
ShellGate 'allow' 'log file' 'dotnet build > build.log 2>&1'
ShellGate 'allow' 'file outside the project' 'echo x > /c/other-place/x.json'
ShellGate 'allow' 'path with a variable' 'echo x > "$TEMP/x.json"'
ShellGate 'allow' 'cd to a variable path, then redirect' 'cd "$TEMP" && echo x > x.json'
ShellGate 'allow' 'session cwd outside the project' 'echo x > x.json' 'Bash' $noSkill 'C:/other-place'
ShellGate 'allow' 'cp out of the project' 'cp app/Ok.cs /tmp/Ok.cs'
ShellGate 'allow' '.agent-local file' 'echo x >> .agent-local/activeContext.md'
ShellGate 'allow' 'redirect text only in a heredoc body' "cat <<'EOF'`necho x > app/X.cs`nEOF"
ShellGate 'allow' 'commit message names a file' 'git commit -m "write > app/Ok.cs"'

'## pre-tool-guard: one marker for the documents of the approved message'
# Variant A: one marker approves the documents listed in the agent's last turn before the user's reply.
$listedTurn = '{"type":"assistant","message":{"content":[{"type":"text","text":"Approve? I write `.specs/f/requirements.md` and C:\\x\\.specs\\f\\design.original.md (pair)."}]}}'
$laterTurn = '{"type":"assistant","message":{"content":[{"type":"text","text":"Now I also write .specs/f/tasks.md."}]}}'
$listed = Transcript 'listed' (((SkillLine 'steering-write'), $listedTurn, '{"type":"user","message":{"content":"ok"}}', $laterTurn) -join "`n")
function Listed($expect, $label, $rel) { Run 'pre-tool-guard.ps1' $expect $label @{ tool_name = 'Write'; transcript_path = $listed; tool_input = @{ file_path = (P $rel) } } }
Mark 'approve-steering'
Listed 'allow' 'Write listed document (marker consumed)' '.specs/f/requirements.md'
Listed 'block' 'Write listed Windows path elsewhere: other root, not granted' '.specs/f/design.md'
Listed 'block' 'Write document named only after the user reply' '.specs/f/tasks.md'
Remove-Item "$root/.agent-local/approve-steering.granted"
$listedTurn = '{"type":"assistant","message":{"content":[{"type":"text","text":"Approve? I write `.specs/f/requirements.md` and .specs/f/design.original.md (pair)."}]}}'
$listed = Transcript 'listed2' (((SkillLine 'steering-write'), $listedTurn, '{"type":"user","message":{"content":"ok"}}') -join "`n")
Mark 'approve-steering'
Listed 'allow' 'Write listed document 1 (marker consumed)' '.specs/f/requirements.md'
Listed 'allow' 'Write listed document 2 (.md of a listed .original.md pair)' '.specs/f/design.md'
Remove-Item "$root/.agent-local/approve-steering.granted"

'## pre-tool-guard: shell allow'
Shell 'allow' 'git status'
Shell 'allow' 'git commit -m "remove pip install"'
Shell 'allow' 'grep "npm install" README.md'
Shell 'allow' 'cmd 2>/dev/null'
Shell 'allow' 'cat .steering/tech.md'
Shell 'allow' 'echo "pip install" '
Shell 'allow' 'cat .steering/tech.md 2>/dev/null'
Shell 'allow' 'echo "x > .steering/tech.md"'
Shell 'allow' 'Get-Content .specs/f/tasks.md' 'PowerShell'

'## pre-tool-guard: shell block'
Shell 'block' 'pip install requests'
Shell 'block' 'cd x && npm install'
Shell 'block' 'dotnet add app package Newtonsoft.Json'
Shell 'block' 'yarn add left-pad'
Shell 'block' 'echo x > .steering/tech.md'
Shell 'block' 'Set-Content .specs/a/tasks.md x' 'PowerShell'
Shell 'block' 'New-Item .agent-local/approve-steering' 'PowerShell'
Shell 'block' 'touch .agent-local/approve-install'
Shell 'block' 'ls | tee .specs/f/out.md'
Mark 'approve-install'
Shell 'allow' 'pip install requests   (with marker, consumed)'

'## antigravity (stdin toolCall/transcriptPath/workspacePaths, deny via JSON, feedback via PreInvocation)'
$conv = 'dryrun-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
function Agy($hook, $expect, $label, $name, $toolArgs, $tp = $agyVibe) {
    Run $hook $expect "agy: $label" @{ hookEventName = 'PreToolUse'; conversationId = $conv; workspacePaths = @($root); transcriptPath = $tp; toolCall = @{ name = $name; args = $toolArgs } } $root 'antigravity'
}
$skillPath = '\"C:\\\\Users\\\\u\\\\.gemini\\\\config\\\\skills\\\\vibe\\\\SKILL.md\"'
$agyVibe = Transcript 'agy-vibe' ('{"step_index":5,"source":"MODEL","type":"PLANNER_RESPONSE","tool_calls":[{"name":"view_file","args":{"AbsolutePath":"' + $skillPath + '"}}]}')
$agyViewResult = Transcript 'agy-view-result' '{"step_index":4,"source":"MODEL","type":"VIEW_FILE","status":"DONE","content":"Created At: x\nFile Path: `file:///C:/Users/u/.gemini/config/skills/vibe/SKILL.md`\nTotal Lines: 37"}'
$agyListed = Transcript 'agy-listed' ('{"step_index":1,"source":"SYSTEM","type":"GENERIC","content":"skills: C:\\Users\\u\\.gemini\\config\\skills\\vibe\\SKILL.md"}')
Set-Content "$root/CLAUDE.md" 'Project fact: demo.'
Run 'session-start-steering-index.ps1' 'allow' 'agy: injectSteps with BOOT line + project CLAUDE.md' @{ hookEventName = 'SessionStart'; conversationId = $conv; workspacePaths = @($root) } $root 'antigravity'
$ctx = '{"hookEventName":"SessionStart","workspacePaths":["' + $root.Replace('\', '\\') + '"]}' | powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Hooks 'session-start-steering-index.ps1') -Agent antigravity
$ok = ($ctx -join '') -match 'PROJECT RULES \(CLAUDE.md\):\\nProject fact: demo.'; if (-not $ok) { $script:failed++ }
"$(if ($ok) { 'PASS' } else { 'FAIL' }) agy: project CLAUDE.md injected"
Remove-Item "$root/CLAUDE.md"
Agy 'pre-tool-guard.ps1' 'allow' 'write_file source, vibe SKILL.md read' 'write_file' @{ TargetFile = (P 'app/X.cs') }
Agy 'pre-tool-guard.ps1' 'block' 'write_file source, skill only listed in system prompt' 'write_file' @{ TargetFile = (P 'app/X.cs') } $agyListed
Agy 'pre-tool-guard.ps1' 'allow' 'replace_file_content, only VIEW_FILE result of vibe (Air)' 'replace_file_content' @{ TargetFile = (P 'app/X.cs') } $agyViewResult
# Air (ACP) sends conversations\<id>.db as transcriptPath. The guard must read brain\<id>\...\transcript.jsonl.
New-Item -ItemType Directory -Force "$root/acp/conversations", "$root/acp/brain/$conv/.system_generated/logs" | Out-Null
Set-Content "$root/acp/conversations/$conv.db" 'binary'
Copy-Item $agyViewResult "$root/acp/brain/$conv/.system_generated/logs/transcript.jsonl"
Agy 'pre-tool-guard.ps1' 'allow' 'edit_file, transcriptPath is the ACP .db, vibe read in brain jsonl' 'edit_file' @{ TargetFile = (P 'app/X.cs') } "$root/acp/conversations/$conv.db"
Copy-Item $agyListed "$root/acp/brain/$conv/.system_generated/logs/transcript.jsonl" -Force
Agy 'pre-tool-guard.ps1' 'block' 'edit_file, transcriptPath is the ACP .db, no playbook in brain jsonl' 'edit_file' @{ TargetFile = (P 'app/X.cs') } "$root/acp/conversations/$conv.db"
# A running agent keeps its transcript open for writing. The guard must still read it.
$lock = [IO.File]::Open($agyVibe, 'Open', 'ReadWrite', 'Read')
Agy 'pre-tool-guard.ps1' 'allow' 'write_file source, transcript open for writing' 'write_file' @{ TargetFile = (P 'app/X.cs') }
$lock.Dispose()
$lock = [IO.File]::Open($agyListed, 'Open', 'ReadWrite', 'Read')
Agy 'pre-tool-guard.ps1' 'block' 'write_file source, no playbook, transcript open for writing' 'write_file' @{ TargetFile = (P 'app/X.cs') } $agyListed
$lock.Dispose()
Agy 'pre-tool-guard.ps1' 'block' 'replace_file_content .steering (JSON-encoded path)' 'replace_file_content' @{ TargetFile = '"' + (P '.steering/tech.md') + '"'; TargetContent = 'a'; ReplacementContent = 'b' }
Agy 'pre-tool-guard.ps1' 'block' 'write_file .steering (CLI 1.5 Path key)' 'write_file' @{ Path = '"' + (P '.steering/tech.md') + '"'; Content = 'x' }
Agy 'pre-tool-guard.ps1' 'allow' 'edit_file tasks.md tick (Path/Target/Replacement)' 'edit_file' @{ Path = (P '.specs/f/tasks.md'); Target = '- [ ] 1.1 Add table'; Replacement = '- [x] 1.1 Add table' }
Agy 'pre-tool-guard.ps1' 'block' 'run_command pip install' 'run_command' @{ CommandLine = '"pip install requests"' }
Agy 'pre-tool-guard.ps1' 'allow' 'run_command git status' 'run_command' @{ CommandLine = 'git status' }
Agy 'pre-tool-guard.ps1' 'allow' 'read_file ignored' 'read_file' @{ file_path = (P '.steering/tech.md') }
Set-Content "$root/.steering/bad.md" "---`nid: `"Bad_Id`"`n---"
Run 'validate-steering.ps1' 'allow' 'agy: invalid steering -> feedback file, exit 0' @{ hookEventName = 'PostToolUse'; conversationId = $conv; workspacePaths = @($root); toolCall = @{ name = 'write_file'; args = @{ TargetFile = (P '.steering/bad.md') } } } $root 'antigravity'
$fb = Join-Path ([IO.Path]::GetTempPath()) "v4-hook-feedback-$conv.txt"
"       feedback file written: $(Test-Path $fb)"
Run 'antigravity-feedback.ps1' 'allow' 'agy: PreInvocation injects feedback' @{ hookEventName = 'PreInvocation'; conversationId = $conv } $root 'antigravity'
$ok = -not (Test-Path $fb); if (-not $ok) { $script:failed++ }
"$(if ($ok) { 'PASS' } else { 'FAIL' }) feedback file cleared after injection"

'## db-guard'
function SqlInput($db, $q) { @{ connectionId = "c-$db"; databaseName = $db; queryText = $q } }
function SqlLine($db, $q) { '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"mcp__rider__execute_sql_query","input":' + ((SqlInput $db $q) | ConvertTo-Json -Compress) + '}]}}' }
function Sql($expect, $label, $db, $q, $tp) { Run 'db-guard.ps1' $expect $label @{ tool_name = 'mcp__rider__execute_sql_query'; transcript_path = $tp; tool_input = (SqlInput $db $q) } }
$q = 'SELECT TOP 10 Id FROM Orders'
$sqlNone = Transcript 'sql-none' (SkillLine 'db-query')
$sqlTested = Transcript 'sql-test' (SqlLine 'shop_test' "select top 10 id`n  from orders;")
Sql 'allow' 'test database' 'shop_test' $q $sqlNone
Sql 'block' 'prod database (default pattern), no test run' 'shop_prod' $q $sqlNone
Sql 'allow' 'prod database, same query ran on test (whitespace, case, ;)' 'shop_prod' $q $sqlTested
Sql 'block' 'prod database, a different query ran on test' 'shop_prod' 'SELECT Id FROM Users' $sqlTested
# The hook must read stdin as UTF-8. The letters are char codes, because this file has no BOM.
$czech = "SELECT Id FROM Orders WHERE Name = N'P$([char]0x159)ed$([char]0xE1)vka $([char]0x17E)lu$([char]0x165)'"
$sqlCzech = Transcript 'sql-czech' (SqlLine 'shop_test' $czech)
Sql 'allow' 'prod database, query with Czech letters ran on test' 'shop_prod' $czech $sqlCzech
Sql 'block' 'prod database, the test query differs only in a Czech letter' 'shop_prod' $czech.Replace([char]0x159, 'r') $sqlCzech
Set-Content "$root/.agent-local/db-environments.json" '{"production": ["Shop"]}'
Sql 'block' 'config: Shop is production' 'Shop' $q $sqlNone
Sql 'allow' 'config: ShopTest is not production (whole-name match)' 'ShopTest' $q $sqlNone
Set-Content "$root/.agent-local/db-environments.json" '{bad'
Sql 'block' 'damaged config: block' 'ShopTest' $q $sqlNone
Remove-Item "$root/.agent-local/db-environments.json"
Run 'db-guard.ps1' 'allow' 'SQL tool without query text' @{ tool_name = 'mcp__rider__list_recent_sql_queries'; tool_input = @{ connectionId = 'c-shop_prod' } }

'## search-hint (never blocks, adds context)'
$hintSid = 'hint-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
function Hint($want, $label, $tool, $inp) {
    $env:CLAUDE_PROJECT_DIR = $root
    $json = @{ session_id = $hintSid; tool_name = $tool; tool_input = $inp } | ConvertTo-Json -Depth 6 -Compress
    $out = @($json | powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Hooks 'search-hint.ps1') 2>&1)
    $hinted = ($out -join '') -match 'HINT:'
    $ok = $LASTEXITCODE -eq 0 -and $hinted -eq $want
    if (-not $ok) { $script:failed++ }
    '{0} {1,-34} {2,-5} (want {3,-5}) {4}' -f $(if ($ok) { 'PASS' } else { 'FAIL' }), 'search-hint.ps1', $(if ($hinted) { 'hint' } else { 'none' }), $(if ($want) { 'hint' } else { 'none' }), $label
}
Hint $false 'no .agent-local/local-tools.md: no hint' 'Grep' @{ pattern = 'OrderService'; type = 'cs' }
Set-Content "$root/.agent-local/local-tools.md" '# Local tools'
Set-Content "$root/app.sln" ''
Hint $true 'Grep PascalCase symbol, type cs' 'Grep' @{ pattern = 'class OrderService'; type = 'cs' }
Hint $false 'Grep lowercase text' 'Grep' @{ pattern = 'todo'; type = 'cs' }
Hint $false 'Grep symbol in *.md files' 'Grep' @{ pattern = 'OrderService'; glob = '*.md' }
Hint $true 'Bash grep symbol, --include=*.cs' 'Bash' @{ command = 'grep -rn "IOrderRepository" src --include=*.cs' }
Hint $false 'Bash grep symbol, --include=*.json' 'Bash' @{ command = 'grep -rn "OrderService" . --include=*.json' }
Hint $false 'Bash git status: not a search' 'Bash' @{ command = 'git status' }
Hint $true 'PowerShell Select-String symbol in a repo with *.sln' 'PowerShell' @{ command = 'Select-String -Path src -Pattern OrderService' }
Hint $false 'fourth hint in a session: suppressed' 'Grep' @{ pattern = 'OrderService'; type = 'cs' }
Remove-Item "$root/.agent-local/local-tools.md", "$root/app.sln"

'## validate-steering'
Run 'validate-steering.ps1' 'allow' 'valid steering file' @{ tool_name = 'Write'; tool_input = @{ file_path = (P '.steering/tech.md') } }
Set-Content "$root/.steering/bad.md" "---`nid: `"Bad_Id`"`n---"
Run 'validate-steering.ps1' 'block' 'invalid steering file' @{ tool_name = 'Write'; tool_input = @{ file_path = (P '.steering/bad.md') } }
Run 'validate-steering.ps1' 'allow' 'non-steering file ignored' @{ tool_name = 'Write'; tool_input = @{ file_path = (P 'app/Ok.cs') } }

'## post-edit-build'
Run 'post-edit-build.ps1' 'allow' 'valid .cs builds' @{ tool_name = 'Edit'; tool_input = @{ file_path = (P 'app/Ok.cs') } }
Set-Content "$root/app/Bad.cs" 'namespace App; public static class Bad { public static int Two() => "two"; }'
Run 'post-edit-build.ps1' 'block' 'broken .cs reports errors' @{ tool_name = 'Edit'; tool_input = @{ file_path = (P 'app/Bad.cs') } }
Run 'post-edit-build.ps1' 'allow' 'non-.cs ignored' @{ tool_name = 'Edit'; tool_input = @{ file_path = (P '.steering/tech.md') } }

'## stop-check'
Remove-Item "$root/app/Bad.cs"
Set-Content "$root/.gitignore" "bin/`nobj/"
git -C $root init -q; git -C $root -c core.autocrlf=false add -A; git -C $root -c user.name=dryrun -c user.email=dryrun@example.invalid commit -qm init
$sid = 'dryrun-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
function StopRun($expect, $label, $active = $false) { Run 'stop-check.ps1' $expect $label @{ session_id = $sid; stop_hook_active = $active; cwd = $root } }
StopRun 'allow' 'clean working tree: nothing to check'
Set-Content "$root/app/Bad.cs" 'namespace App; public static class Bad { public static int Two() => "two"; }'
StopRun 'block' 'broken new .cs: build fails, run 1'
StopRun 'block' 'still broken, run 2' $true
StopRun 'block' 'still broken, run 3' $true
StopRun 'allow' 'after 3 failed runs: stop, message to the user' $true
Set-Content "$root/app/Bad.cs" 'namespace App; public static class Bad { public static int Two() => 2; }'
StopRun 'allow' 'fixed change builds'
[IO.File]::WriteAllText("$root/app/Lf.cs", "namespace App;`npublic static class Lf { }`n")
git -C $root -c core.autocrlf=true add app/Lf.cs 2>$null
StopRun 'allow' 'LF file with autocrlf: git warning on stderr does not break the hook'
New-Item -ItemType Directory "$root/scripts" -Force | Out-Null
Set-Content "$root/scripts/check.ps1" '"check failed on purpose"; exit 1'
StopRun 'block' 'scripts/check.ps1 fails'
Set-Content "$root/scripts/check.ps1" 'exit 0'
StopRun 'allow' 'scripts/check.ps1 passes'

'## subfolder session (src/Api): .agent-local/ at the git top'
$sub = "$root/app"
$env:CLAUDE_PROJECT_DIR = $sub
$ctx = @('{}' | powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Hooks 'session-start-steering-index.ps1') 2>&1) -join "`n"
$ok = $ctx -match 'ACTIVE CONTEXT'; if (-not $ok) { $script:failed++ }
"$(if ($ok) { 'PASS' } else { 'FAIL' }) session-start-steering-index.ps1   subfolder: activeContext.md from the git top"
Set-Content "$root/.agent-local/db-environments.json" '{"production": ["Shop"]}'
Run 'db-guard.ps1' 'block' 'subfolder: config at the git top, Shop is production' @{ tool_name = 'mcp__rider__execute_sql_query'; transcript_path = $sqlNone; tool_input = (SqlInput 'Shop' $q) } $sub
Remove-Item "$root/.agent-local/db-environments.json"
Mark 'approve-install'
Run 'pre-tool-guard.ps1' 'allow' 'subfolder: pip install with the marker at the git top' @{ tool_name = 'Bash'; tool_input = @{ command = 'pip install requests' } } $sub

'## stop-check: Definition of Done (transcript)'
$editCode = '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Edit","input":{"file_path":"' + (P 'app/Ok.cs') + '"}}]}}'
$editDoc = '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Write","input":{"file_path":"' + (P 'docs/a.md') + '"}}]}}'
$grillShown = '{"type":"assistant","message":{"content":[{"type":"text","text":"```text\nGRILL\nSteering: skipped\nMode: vibe\n```"}]}}'
$grillTemplate = '{"type":"user","isMeta":true,"message":{"content":[{"type":"text","text":"   GRILL\n   Steering: read <files> | skipped <files>"}]}}'
function DodRun($expect, $label, $tp) { Run 'stop-check.ps1' $expect $label @{ session_id = $sid; stop_hook_active = $false; cwd = $root; transcript_path = $tp } }
DodRun 'block' 'code edit, no GRILL, no ponytail, no .agent-local update' (Transcript 'dod-none' $editCode)
DodRun 'block' 'code edit, only the grill template (user line) + ponytail' (Transcript 'dod-template' ($editCode, $grillTemplate, (SkillLine 'ponytail:ponytail') -join "`n"))
function ShellLine($cmd, $cwd = $root) { (@{ type = 'assistant'; cwd = $cwd; message = @{ content = @(@{ type = 'tool_use'; name = 'Bash'; input = @{ command = $cmd } }) } } | ConvertTo-Json -Depth 6 -Compress) }
DodRun 'block' 'code edit through sed -i only' (Transcript 'dod-sed' (ShellLine "sed -i 's/One/Two/' app/Ok.cs"))
DodRun 'allow' 'shell reads code, writes only docs' (Transcript 'dod-read' ((ShellLine 'cat app/Ok.cs'), (ShellLine 'echo x > docs/a.md') -join "`n"))
DodRun 'allow' 'shell write from a cwd outside the project' (Transcript 'dod-cwd' (ShellLine 'echo x > a.json' 'C:/other-place'))
DodRun 'allow' 'docs edit only: no DoD check' (Transcript 'dod-docs' $editDoc)
$dodOk = Transcript 'dod-ok' ($editCode, $grillShown, (SkillLine 'ponytail:ponytail') -join "`n")
(Get-Item "$root/.agent-local/activeContext.md").LastWriteTimeUtc = [DateTime]::UtcNow.AddMinutes(1)
DodRun 'allow' 'code edit, GRILL shown, ponytail, .agent-local updated' $dodOk
$dodHook = Transcript 'dod-hook' ($editCode, $grillShown, '{"type":"attachment","attachment":{"content":"PONYTAIL MODE ACTIVE"}}' -join "`n")
DodRun 'allow' 'ponytail active through its SessionStart hook' $dodHook
$dodSkill = Transcript 'dod-skill' ($editCode, (SkillLine 'grill'), (SkillLine 'ponytail:ponytail') -join "`n")
DodRun 'allow' 'grill Skill call without a saved GRILL text block' $dodSkill
Run 'stop-check.ps1' 'allow' 'session in a subfolder: .agent-local/ at the repository top' @{ session_id = $sid; stop_hook_active = $false; cwd = "$root/app"; transcript_path = $dodOk } "$root/app"

Remove-Item $root -Recurse -Force
"`nRESULT: $(if ($script:failed) { "$($script:failed) FAILED" } else { 'all passed' })"
exit [int]($script:failed -gt 0)
