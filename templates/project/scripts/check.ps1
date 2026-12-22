# All checks that must pass before a change is done. The Stop hook runs it, CI can run it too.
# Fill in the project commands. Exit non-zero if any check fails. Keep the run under about two minutes.
$ErrorActionPreference = 'Continue'
$failed = @()

dotnet build '<path/to/Solution.slnx>' -nologo -v q -clp:ErrorsOnly
if ($LASTEXITCODE -ne 0) { $failed += 'build' }

dotnet test '<path/to/Solution.slnx>' -nologo -v q --no-build
if ($LASTEXITCODE -ne 0) { $failed += 'test' }

if ($failed.Count) { "FAILED: $($failed -join ', ')"; exit 1 }
'All checks passed.'
