[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$PresetPath,

    [string]$WallpaperPath = "",

    [switch]$RestartExplorer,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $PresetPath)) {
    throw "Preset file not found: $PresetPath"
}

$preset = Get-Content -LiteralPath $PresetPath -Raw | ConvertFrom-Json
$backupDir = Join-Path $env:LOCALAPPDATA "Win10LiquidGlass\backups"
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backupFile = Join-Path $backupDir "backup-$timestamp.json"

$personalizePath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
$dwmPath = "HKCU:\Software\Microsoft\Windows\DWM"
$metricsPath = "HKCU:\Control Panel\Desktop\WindowMetrics"
$desktopPath = "HKCU:\Control Panel\Desktop"

function Get-RegValueOrDefault($Path, $Name, $Default) {
    $prop = Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
    if ($null -ne $prop -and $null -ne $prop.$Name) { return $prop.$Name }
    return $Default
}

$snapshot = @{
    CreatedAt             = (Get-Date).ToString("o")
    PresetApplied         = $preset.id
    EnableTransparency    = Get-RegValueOrDefault $personalizePath "EnableTransparency" 1
    AppsUseLightTheme     = Get-RegValueOrDefault $personalizePath "AppsUseLightTheme" 1
    SystemUsesLightTheme  = Get-RegValueOrDefault $personalizePath "SystemUsesLightTheme" 0
    ColorPrevalence       = Get-RegValueOrDefault $personalizePath "ColorPrevalence" 0
    DwmColorPrevalence    = Get-RegValueOrDefault $dwmPath "ColorPrevalence" 0
    AccentColor           = Get-RegValueOrDefault $dwmPath "AccentColor" 16745482
    MinAnimate            = Get-RegValueOrDefault $metricsPath "MinAnimate" "1"
    Wallpaper             = Get-RegValueOrDefault $desktopPath "WallPaper" ""
}

if ($DryRun) {
    Write-Output "[DryRun] Preset: $($preset.displayName)"
    Write-Output "[DryRun] Backup would be written to: $backupFile"
    Write-Output "[DryRun] Transparency=$($preset.enableTransparency), LightApps=$($preset.appsUseLightTheme), MinAnimate=$(if ($preset.disableWindowAnimations) {'0'} else {'1'})"
    exit 0
}

$snapshot | ConvertTo-Json | Set-Content -LiteralPath $backupFile -Encoding UTF8

# Apply Personalize settings
Set-ItemProperty -Path $personalizePath -Name "EnableTransparency"   -Value ([int][bool]$preset.enableTransparency)   -Type DWord
Set-ItemProperty -Path $personalizePath -Name "AppsUseLightTheme"    -Value ([int][bool]$preset.appsUseLightTheme)    -Type DWord
Set-ItemProperty -Path $personalizePath -Name "SystemUsesLightTheme" -Value ([int][bool]$preset.systemUsesLightTheme) -Type DWord
Set-ItemProperty -Path $personalizePath -Name "ColorPrevalence"      -Value ([int][bool]$preset.colorPrevalence)      -Type DWord

# Apply DWM accent settings
if (-not (Test-Path $dwmPath)) { New-Item -Path $dwmPath -Force | Out-Null }
Set-ItemProperty -Path $dwmPath -Name "ColorPrevalence" -Value ([int][bool]$preset.showAccentOnTitleBars) -Type DWord
if ($null -ne $preset.accentColorDword) {
    Set-ItemProperty -Path $dwmPath -Name "AccentColor" -Value ([int]$preset.accentColorDword) -Type DWord
}

# Apply animation setting
$targetMinAnimate = if ($preset.disableWindowAnimations) { "0" } else { "1" }
Set-ItemProperty -Path $metricsPath -Name "MinAnimate" -Value $targetMinAnimate -Type String

# Optional wallpaper application via Win32 SystemParametersInfo
if (-not [string]::IsNullOrWhiteSpace($WallpaperPath) -and (Test-Path -LiteralPath $WallpaperPath)) {
    $resolvedWallpaper = (Resolve-Path -LiteralPath $WallpaperPath).Path
    Add-Type -TypeDefinition @"
using System.Runtime.InteropServices;
public class NativeWallpaper {
    [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
    public static extern bool SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
}
"@
    $null = [NativeWallpaper]::SystemParametersInfo(20, 0, $resolvedWallpaper, 3)
}

if ($RestartExplorer) {
    Stop-Process -Name "explorer" -Force -ErrorAction SilentlyContinue
    Start-Process "explorer.exe"
}

Write-Output "Applied '$($preset.displayName)'. Backup saved: $backupFile"