using System;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Security.Principal;
using System.Windows.Forms;

[assembly: AssemblyTitle("Windows GPU Unlock Utility")]
[assembly: AssemblyDescription("Native launcher for the Windows GPU Unlock Management & Deployment Utility")]
[assembly: AssemblyProduct("Windows GPU Unlock Utility")]
[assembly: AssemblyVersion("0.3.2.0")]
[assembly: AssemblyFileVersion("0.3.2.0")]

namespace GpuUnlockLauncher
{
    internal static class Program
    {
        private const int ErrorCancelled = 1223;

        [STAThread]
        private static int Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);

#if USER_MODE_DEFAULT
            bool userMode = true;
#else
            bool userMode = false;
#endif
            foreach (string arg in args)
            {
                if (string.Equals(arg, "--user", StringComparison.OrdinalIgnoreCase) ||
                    string.Equals(arg, "-UserMode", StringComparison.OrdinalIgnoreCase) ||
                    string.Equals(arg, "--no-elevate", StringComparison.OrdinalIgnoreCase))
                {
                    userMode = true;
                }
            }

            string appDir = AppDomain.CurrentDomain.BaseDirectory.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
            string scriptPath = Path.Combine(appDir, "tools", "gpu_unlock_utility", "GpuUnlockUtility.ps1");

            if (!File.Exists(scriptPath))
            {
                MessageBox.Show(
                    "Could not find GpuUnlockUtility.ps1 at:\n" + scriptPath + "\n\nPlease reinstall Windows GPU Unlock Utility.",
                    "Windows GPU Unlock Utility",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error);
                return 1;
            }

            if (!userMode && !IsAdministrator())
            {
                try
                {
                    var elevate = new ProcessStartInfo
                    {
                        FileName = Assembly.GetExecutingAssembly().Location,
                        Arguments = "--elevated",
                        UseShellExecute = true,
                        Verb = "runas",
                        WorkingDirectory = appDir
                    };
                    Process.Start(elevate);
                    return 0;
                }
                catch (Win32Exception ex)
                {
                    if (ex.NativeErrorCode == ErrorCancelled)
                    {
                        DialogResult choice = MessageBox.Show(
                            "Administrator elevation was cancelled.\n\nWould you like to launch in Standard User Mode (read-only diagnostics)?",
                            "Windows GPU Unlock Utility",
                            MessageBoxButtons.YesNo,
                            MessageBoxIcon.Question);

                        if (choice != DialogResult.Yes)
                        {
                            return 0;
                        }
                    }
                    else
                    {
                        MessageBox.Show(
                            "Failed to request Administrator privileges:\n" + ex.Message,
                            "Windows GPU Unlock Utility",
                            MessageBoxButtons.OK,
                            MessageBoxIcon.Error);
                        return 1;
                    }
                }
                catch (Exception ex)
                {
                    MessageBox.Show(
                        "Failed to request Administrator privileges:\n" + ex.Message,
                        "Windows GPU Unlock Utility",
                        MessageBoxButtons.OK,
                        MessageBoxIcon.Error);
                    return 1;
                }
            }

            return LaunchPowerShellGui(appDir, scriptPath);
        }

        private static bool IsAdministrator()
        {
            try
            {
                using (WindowsIdentity identity = WindowsIdentity.GetCurrent())
                {
                    var principal = new WindowsPrincipal(identity);
                    return principal.IsInRole(WindowsBuiltInRole.Administrator);
                }
            }
            catch
            {
                return false;
            }
        }

        private static int LaunchPowerShellGui(string appDir, string scriptPath)
        {
            string powershellExe = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.System),
                "WindowsPowerShell",
                "v1.0",
                "powershell.exe");

            if (!File.Exists(powershellExe))
            {
                powershellExe = "powershell.exe";
            }

            var psi = new ProcessStartInfo
            {
                FileName = powershellExe,
                Arguments = string.Format(
                    "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File \"{0}\"",
                    scriptPath),
                WorkingDirectory = appDir,
                UseShellExecute = false,
                CreateNoWindow = true,
                WindowStyle = ProcessWindowStyle.Hidden
            };

            try
            {
                Process proc = Process.Start(psi);
                if (proc == null)
                {
                    MessageBox.Show(
                        "Failed to start Windows PowerShell.",
                        "Windows GPU Unlock Utility",
                        MessageBoxButtons.OK,
                        MessageBoxIcon.Error);
                    return 1;
                }
                return 0;
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "Unable to launch Windows GPU Unlock Utility:\n" + ex.Message,
                    "Windows GPU Unlock Utility",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error);
                return 1;
            }
        }
    }
}
