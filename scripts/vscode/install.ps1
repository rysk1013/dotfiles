[CmdletBinding()]
param(
  [ValidateSet('stable', 'insiders')]
  [string]$Edition,
  [ValidateSet('base', 'html_css_js', 'php_laravel', 'all')]
  [string]$Category,
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
if (!$Edition -or !$Category) {
  Write-Output 'Usage: ./install.ps1 stable|insiders base|html_css_js|php_laravel|all [-Force]'
  if ($PSBoundParameters.Count) { exit 2 }
  exit 0
}

$name = 'code'
$app = 'Microsoft VS Code'
if ($Edition -eq 'insiders') {
  $name = 'code-insiders'
  $app = 'Microsoft VS Code Insiders'
}

$lists = @($Category)
if ($Category -eq 'all') { $lists = @('base', 'html_css_js', 'php_laravel') }
if ($Edition -eq 'insiders' -and $lists -contains 'base') { $lists += 'insiders' }

$cli = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue |
  Select-Object -First 1 -ExpandProperty Source
if (!$cli) {
  foreach ($dir in "$env:LOCALAPPDATA\Programs", $env:ProgramFiles) {
    $candidate = Join-Path $dir "$app\bin\$name.cmd"
    if (Test-Path -LiteralPath $candidate -PathType Leaf) {
      $cli = $candidate
      break
    }
  }
}
if (!$cli) { throw "$name not found" }

$ids = foreach ($list in $lists) {
  foreach ($line in Get-Content -LiteralPath (Join-Path $PSScriptRoot "extensions/$list.txt")) {
    $id = $line.Trim()
    if (!$id -or $id.StartsWith('#')) { continue }
    if ($id -notmatch '^[a-zA-Z0-9_-]+\.[a-zA-Z0-9_-]+$') {
      throw "Invalid extension ID in $list.txt: $id"
    }
    $id
  }
}

$options = @()
if ($Force) { $options += '--force' }
$failed = @()
foreach ($id in $ids) {
  & $cli --install-extension $id @options
  if ($LASTEXITCODE -ne 0) { $failed += $id }
}
if ($failed.Count) {
  throw "Failed: $($failed -join ', ')"
}
