if (Get-Command gcc.exe -CommandType Application -ErrorAction SilentlyContinue) {
    $env:CC = 'gcc'
}

if (Get-Command nvim.exe -CommandType Application -ErrorAction SilentlyContinue) {
    Set-Alias -Name vim -Value nvim
}

$starshipCommand = Get-Command starship.exe -CommandType Application -ErrorAction SilentlyContinue
if ($starshipCommand) {
    $starshipInit = (& $starshipCommand.Source init powershell) -join "`n"
    if ($LASTEXITCODE -eq 0 -and $starshipInit) {
        Invoke-Expression $starshipInit
    }
}

$localProfile = Join-Path $PSScriptRoot 'local.ps1'
if (Test-Path -LiteralPath $localProfile -PathType Leaf) {
    . $localProfile
}
