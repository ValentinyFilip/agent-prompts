# PostToolUse hook: after a *.cs edit, build the nearest project and report errors only.
# Send-Feedback (agent-io.ps1) sends the errors to the agent. A clean build prints nothing.
param([string]$Agent = 'claude')
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'agent-io.ps1')

$path = $ti.file_path
if (-not $path -or $path -notlike '*.cs') { exit 0 }

$dir = Split-Path ([IO.Path]::GetFullPath($path)) -Parent
$project = $null
while ($dir) {
    $project = Get-ChildItem $dir -Filter *.csproj -File | Select-Object -First 1
    if ($project) { break }
    $parent = Split-Path $dir -Parent
    if ($parent -eq $dir) { break }
    $dir = $parent
}
if (-not $project) { exit 0 }

$log = & dotnet build $project.FullName -nologo -v q -clp:ErrorsOnly 2>&1
if ($LASTEXITCODE -eq 0) { exit 0 }
$errors = @($log | ForEach-Object { "$_" } | Where-Object { $_ -match ': error ' } | Select-Object -Unique -First 30)
if (-not $errors.Count) { $errors = @($log | Select-Object -Last 20) }
Send-Feedback (@("BUILD FAILED: $($project.Name)") + $errors)
