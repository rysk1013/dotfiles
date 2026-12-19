$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot '..\migration.py'
& python -B $scriptPath verify @args
exit $LASTEXITCODE
