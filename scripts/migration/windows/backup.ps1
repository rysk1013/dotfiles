$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot '..\migration.py'
& python -B $scriptPath backup @args
exit $LASTEXITCODE
