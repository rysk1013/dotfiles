$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot '..\migration.py'
& python -B $scriptPath restore @args
exit $LASTEXITCODE
