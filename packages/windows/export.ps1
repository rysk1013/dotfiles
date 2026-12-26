$ErrorActionPreference = 'Stop'

$listPath = Join-Path $PSScriptRoot 'packages.txt'
$outputPath = Join-Path $PSScriptRoot 'scoopfile.json'
$packages = @(
  Get-Content -LiteralPath $listPath |
    ForEach-Object { $_.Trim() } |
    Where-Object { $_ } |
    Sort-Object -Unique
)
if ($packages.Count -eq 0) { throw 'No package names in packages.txt.' }

# A PowerShell shim can leave LASTEXITCODE from an unrelated command.
$scoop = Get-Command scoop
$output = & $scoop export
if (!$? -or ($scoop.CommandType -eq 'Application' -and $LASTEXITCODE -ne 0)) {
  throw 'scoop export failed.'
}

# Keep timestamps and their original offsets on PowerShell 7.5+.
$jsonOptions = @{}
if ((Get-Command ConvertFrom-Json).Parameters.ContainsKey('DateKind')) {
  $jsonOptions.DateKind = 'String'
}
$data = ConvertFrom-Json -InputObject ($output -join "`n") -NoEnumerate @jsonOptions
if ($data -isnot [pscustomobject]) { throw 'Expected a Scoop export object.' }
foreach ($key in 'buckets', 'apps') {
  if ($data.$key -isnot [array]) { throw "Expected an array for $key." }
  foreach ($item in $data.$key) {
    if ($item.Name -isnot [string] -or [string]::IsNullOrWhiteSpace($item.Name)) {
      throw "Invalid Name in $key."
    }
  }
}

$apps = @($data.apps | Where-Object { $_.Name -in $packages })
if ($apps.Count -eq 0) { throw 'No installed apps match packages.txt.' }
foreach ($package in $packages) {
  if ($package -notin $apps.Name) { Write-Warning "Not installed: $package" }
}

$export = [ordered]@{
  buckets = $data.buckets
  apps = $apps
}
$json = $export | ConvertTo-Json -Depth 100 -WarningAction Stop
$json = ($json -replace '\r?\n', "`r`n") + "`r`n"

# Replace the snapshot only after the complete file has been verified.
$tempPath = Join-Path $PSScriptRoot ([IO.Path]::GetRandomFileName())
try {
  [IO.File]::WriteAllText($tempPath, $json)
  $saved = [IO.File]::ReadAllText($tempPath)
  if ($saved -cne $json) { throw 'Incomplete Scoop export.' }
  $null = ConvertFrom-Json -InputObject $saved @jsonOptions
  [IO.File]::Move($tempPath, $outputPath, $true)
} finally {
  [IO.File]::Delete($tempPath)
}
