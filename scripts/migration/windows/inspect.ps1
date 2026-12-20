# Run in the PowerShell host normally used inside WezTerm.
# Read-only inventory. Candidate paths are not deployment instructions.
[CmdletBinding()]
param([string]$AutoHotkeyScript)

$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Run this check on Windows.' }

function Get-SettingsPathInfo {
    param([string]$Source, [string]$Path)
    if (-not $Path) { return }
    try {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        $kind = if ($item.LinkType) { $item.LinkType }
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
        'starship.exe', 'wezterm.exe', 'AutoHotkey.exe', 'AutoHotkey64.exe',
        'AutoHotkeyU64.exe')) {
    $cmd = Get-Command -Name $name -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    [pscustomobject]@{ Name = $name; Path = $cmd.Path }
}

$paths = @(
    Get-SettingsPathInfo 'PowerShell current host' $PROFILE
    Get-SettingsPathInfo 'PowerShell all hosts' $PROFILE.CurrentUserAllHosts
    Get-SettingsPathInfo 'Scoop candidate' (Join-Path $HOME 'scoop\apps\chezmoi\current\chezmoi.exe')
    Get-SettingsPathInfo 'STARSHIP_CONFIG' $env:STARSHIP_CONFIG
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
    if ($AutoHotkeyScript) {
        Get-SettingsPathInfo 'AutoHotkey supplied path' $AutoHotkeyScript
    }
)

$modules = foreach ($dir in ($paths | Where-Object { $_.Source -like 'WezTerm*' -and
        $_.Path -notlike '*.lua' -and $_.Kind -eq 'Directory' })) {
    foreach ($file in @('wezterm.lua', 'keybinds.lua', 'platform.lua')) {
        Get-SettingsPathInfo 'WezTerm candidate' (Join-Path $dir.Path $file)
    }
}

[ordered]@{
    Home = $HOME
    PowerShell = $PSVersionTable.PSVersion.ToString()
    HostName = $Host.Name
    Tools = @($tools)
    Paths = @($paths) + @($modules | Where-Object { $_ })
} | ConvertTo-Json -Depth 5
