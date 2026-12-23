#Requires -Version 7.2
# Run in the PowerShell host normally used inside WezTerm.
# Read-only inventory. Candidate paths are not deployment instructions.
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Run this check on Windows.' }

function Get-SettingsPathInfo {
    param([string]$Source, [string]$Path)
    if (-not $Path) { return }
    try {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        $kind = if ($item.LinkType) { $item.LinkType }
                elseif ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { 'ReparsePoint' }
                elseif ($item.PSIsContainer) { 'Directory' }
                else { 'File' }
        [pscustomobject]@{
            Source = $Source
            Path = $item.FullName
            Kind = $kind
            Target = $item.Target
        }
    } catch [System.Management.Automation.ItemNotFoundException] {
        [pscustomobject]@{ Source = $Source; Path = $Path; Kind = 'Absent' }
    }
}

$tools = foreach ($name in @('chezmoi.exe', 'git.exe', 'python.exe', 'pwsh.exe',
        'starship.exe', 'wezterm.exe', 'nvim.exe', 'yazi.exe')) {
    $cmd = Get-Command -Name $name -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    [pscustomobject]@{ Name = $name; Path = $cmd.Path }
}

$repo = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..'))
$paths = @(
    Get-SettingsPathInfo 'PowerShell current host' $PROFILE
    Get-SettingsPathInfo 'PowerShell all hosts' $PROFILE.CurrentUserAllHosts
    Get-SettingsPathInfo 'Scoop candidate' (Join-Path $HOME 'scoop\apps\chezmoi\current\chezmoi.exe')
    Get-SettingsPathInfo 'STARSHIP_CONFIG' $env:STARSHIP_CONFIG
    Get-SettingsPathInfo 'Neovim old link' (Join-Path $repo 'windows/nvim')
    Get-SettingsPathInfo 'Yazi old link' (Join-Path $repo 'windows/yazi')
    Get-SettingsPathInfo 'YAZI_CONFIG_HOME' $env:YAZI_CONFIG_HOME
    if ($env:APPDATA) {
        Get-SettingsPathInfo 'Yazi candidate' (Join-Path $env:APPDATA 'yazi/config')
    }
    $appName = if ($env:NVIM_APPNAME) { $env:NVIM_APPNAME } else { 'nvim' }
    $configRoot = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { $env:LOCALAPPDATA }
    if ($configRoot) {
        Get-SettingsPathInfo 'Neovim candidate' (Join-Path $configRoot $appName)
    }
    Get-SettingsPathInfo 'WEZTERM_CONFIG_FILE' $env:WEZTERM_CONFIG_FILE
    Get-SettingsPathInfo 'WezTerm candidate' (Join-Path $HOME '.wezterm.lua')
    foreach ($root in (@((Join-Path $HOME '.config'), $env:XDG_CONFIG_HOME) |
            Where-Object { $_ } | Select-Object -Unique)) {
        Get-SettingsPathInfo 'Starship candidate' (Join-Path $root 'starship.toml')
        Get-SettingsPathInfo 'WezTerm candidate' (Join-Path $root 'wezterm')
    }
    if ($env:WEZTERM_CONFIG_FILE) {
        Get-SettingsPathInfo 'WezTerm parent' (Split-Path -Parent $env:WEZTERM_CONFIG_FILE)
    }
)

$windowsDir = Join-Path $repo 'windows'
$legacy = Join-Path $windowsDir 'wezterm'
$modules = foreach ($dir in ($paths | Where-Object { $_.Source -in 'WezTerm candidate', 'WezTerm parent' -and
        $_.Path -notlike '*.lua' } | Sort-Object Path -Unique)) {
    $moduleRoot = $dir.Path
    if ($dir.Kind -eq 'SymbolicLink') {
        # Inspect only the verified legacy directory, never an arbitrary link.
        $item = Get-Item -LiteralPath $dir.Path -Force
        $target = $item.ResolveLinkTarget($false)
        if (!$target -or $target.FullName -ne $legacy) { continue }
        $parent = Get-Item -LiteralPath $windowsDir -Force
        if (($parent.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            ($target.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            ![IO.Directory]::Exists($legacy)) { continue }
        $moduleRoot = $legacy
    } elseif ($dir.Kind -ne 'Directory') { continue }
    foreach ($file in @('wezterm.lua', 'keybinds.lua', 'platform.lua')) {
        Get-SettingsPathInfo 'WezTerm module' (Join-Path $moduleRoot $file)
    }
}

[ordered]@{
    Home = $HOME
    PowerShell = $PSVersionTable.PSVersion.ToString()
    HostName = $Host.Name
    Tools = @($tools)
    Paths = @($paths) + @($modules | Where-Object { $_ })
} | ConvertTo-Json -Depth 5
