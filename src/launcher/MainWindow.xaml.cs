using System.Diagnostics;
using System.IO;
using System.Windows;
using Microsoft.Win32;

namespace Win10LiquidGlass;

public partial class MainWindow : Window
{
    private string _selectedWallpaper = "";

    public MainWindow()
    {
        InitializeComponent();
    }

    private string BaseDir => AppContext.BaseDirectory;

    private string ResolveAsset(params string[] relativeParts)
    {
        var path = Path.Combine(new[] { BaseDir }.Concat(relativeParts).ToArray());
        if (File.Exists(path)) return path;

        // Fallback when running directly from source build folder
        var repoGuess = Path.GetFullPath(Path.Combine(BaseDir, "..", "..", "..", "..", "..", Path.Combine(relativeParts)));
        return repoGuess;
    }

    private void ApplyLowEnd_Click(object sender, RoutedEventArgs e) => RunPreset("low-end-64bit.json");
    private void ApplyBalanced_Click(object sender, RoutedEventArgs e) => RunPreset("balanced-glass.json");
    private void ApplyTahoe_Click(object sender, RoutedEventArgs e) => RunPreset("macos-tahoe.json");

    private void PickWallpaper_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new OpenFileDialog
        {
            Title = "Choose a wallpaper for glass contrast",
            Filter = "Image Files (*.png;*.jpg;*.jpeg;*.bmp)|*.png;*.jpg;*.jpeg;*.bmp"
        };

        if (dialog.ShowDialog() == true)
        {
            _selectedWallpaper = dialog.FileName;
            WallpaperLabel.Text = Path.GetFileName(_selectedWallpaper);
            AppendLog($"Wallpaper queued: {_selectedWallpaper}");
        }
    }

    private void RunPreset(string presetFileName)
    {
        var script = ResolveAsset("scripts", "apply-profile.ps1");
        if (!File.Exists(script)) script = ResolveAsset("src", "scripts", "apply-profile.ps1");

        var preset = ResolveAsset("presets", presetFileName);
        if (!File.Exists(script) || !File.Exists(preset))
        {
            AppendLog($"Missing script or preset. Script={script} | Preset={preset}");
            return;
        }

        var args = $"-NoProfile -ExecutionPolicy Bypass -File \"{script}\" -PresetPath \"{preset}\"";
        if (!string.IsNullOrWhiteSpace(_selectedWallpaper))
        {
            args += $" -WallpaperPath \"{_selectedWallpaper}\"";
        }
        if (RestartExplorerCheck.IsChecked == true)
        {
            args += " -RestartExplorer";
        }

        ExecutePowerShell(args);
    }

    private void RestoreStock_Click(object sender, RoutedEventArgs e)
    {
        var script = ResolveAsset("scripts", "restore-stock.ps1");
        if (!File.Exists(script)) script = ResolveAsset("src", "scripts", "restore-stock.ps1");

        if (!File.Exists(script))
        {
            AppendLog($"Missing restore script: {script}");
            return;
        }

        var args = $"-NoProfile -ExecutionPolicy Bypass -File \"{script}\"";
        if (RestartExplorerCheck.IsChecked == true)
        {
            args += " -RestartExplorer";
        }

        ExecutePowerShell(args);
    }

    private async void ExecutePowerShell(string arguments)
    {
        try
        {
            AppendLog("Running profile update...");
            var psi = new ProcessStartInfo
            {
                FileName = "powershell.exe",
                Arguments = arguments,
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                CreateNoWindow = true
            };

            using var process = Process.Start(psi);
            if (process is null)
            {
                AppendLog("Failed to launch powershell.exe.");
                return;
            }

            var output = await process.StandardOutput.ReadToEndAsync();
            var error = await process.StandardError.ReadToEndAsync();
            await process.WaitForExitAsync();

            if (!string.IsNullOrWhiteSpace(output)) AppendLog(output.Trim());
            if (!string.IsNullOrWhiteSpace(error)) AppendLog($"ERROR: {error.Trim()}");
        }
        catch (Exception ex)
        {
            AppendLog($"Exception: {ex.Message}");
        }
    }

    private void AppendLog(string message)
    {
        LogBox.AppendText($"{Environment.NewLine}[{DateTime.Now:HH:mm:ss}] {message}");
        LogBox.ScrollToEnd();
    }
}