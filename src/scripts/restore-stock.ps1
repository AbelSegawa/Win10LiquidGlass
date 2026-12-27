[CmdletBinding()]
param(
    [switch]$RestartExplorer
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$backupDir = Join-Path $env:LOCALAPPDATA "Win10LiquidGlass\backups"
$personalizePath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
$dwmPath = "HKCU:\Software\Microsoft\Windows\DWM"
$metricsPath = "HKCU:\Control Panel\Desktop\WindowMetrics"

$latestBackup = Get-ChildItem -Path $backupDir -Filter "backup-*.json" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

if ($null -ne $latestBackup) {
    $data = Get-Content -LiteralPath $latestBackup.FullName -Raw | ConvertFrom-Json
    Set-ItemProperty -Path $personalizePath -Name "EnableTransparency"   -Value ([int]$data.EnableTransparency)   -Type DWord
    Set-ItemProperty -Path $personalizePath -Name "AppsUseLightTheme"    -Value ([int]$data.AppsUseLightTheme)    -Type DWord
    Set-ItemProperty -Path $personalizePath -Name "SystemUsesLightTheme" -Value ([int]$data.SystemUsesLightTheme) -Type DWord
    Set-ItemProperty -Path $personalizePath -Name "ColorPrevalence"      -Value ([int]$data.ColorPrevalence)      -Type DWord
    if (Test-Path $dwmPath) {
        Set-ItemProperty -Path $dwmPath -Name "ColorPrevalence" -Value ([int]$data.DwmColorPrevalence) -Type DWord
        Set-ItemProperty -Path $dwmPath -Name "AccentColor"     -Value ([int]$data.AccentColor)        -Type DWord
    }
    Set-ItemProperty -Path $metricsPath -Name "MinAnimate" -Value ([string]$data.MinAnimate) -Type String

    if (-not [string]::IsNullOrWhiteSpace($data.Wallpaper) -and (Test-Path -LiteralPath $data.Wallpaper)) {
        Add-Type -TypeDefinition @"
using System.Runtime.InteropServices;
public class NativeWallpaperRestore {
    [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
    public static extern bool SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
}
"@
        $null = [NativeWallpaperRestore]::SystemParametersInfo(20, 0, $data.Wallpaper, 3)
    }

    Write-Output "Restored backup: $($latestBackup.Name)"
} else {
    Set-ItemProperty -Path $personalizePath -Name "EnableTransparency"   -Value 1 -Type DWord
    Set-ItemProperty -Path $personalizePath -Name "AppsUseLightTheme"    -Value 1 -Type DWord
    Set-ItemProperty -Path $personalizePath -Name "SystemUsesLightTheme" -Value 0 -Type DWord
    Set-ItemProperty -Path $personalizePath -Name "ColorPrevalence"      -Value 0 -Type DWord
    Set-ItemProperty -Path $metricsPath     -Name "MinAnimate"           -Value "1" -Type String
    Write-Output "No backup found; restored Windows 10 defaults."
}

if ($RestartExplorer) {
    Stop-Process -Name "explorer" -Force -ErrorAction SilentlyContinue
    Start-Process "explorer.exe"
}