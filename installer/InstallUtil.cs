using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;

namespace XingQiong.Setup
{
    internal static class InstallUtil
    {
        public const string ProductName = "星穹纪事";
        public const string ProductTitle = "星穹纪事 4.8.0";
        public const string ProductVersion = "4.8.0";
        public const string Publisher = "XingQiong Archive";
        public const string AppExe = "XingQiongJiShi.exe";
        public const string UninstallerExe = "Uninstall.exe";
        public const string InstallKey = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\XingQiongJiShi";

        public static string DefaultInstallDir()
        {
            string local = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            return Path.Combine(Path.Combine(local, "Programs"), "星穹纪事");
        }

        public static string NormalizeDir(string input)
        {
            if (string.IsNullOrEmpty(input) || input.Trim().Length == 0) return null;
            string expanded = Environment.ExpandEnvironmentVariables(input.Trim()).Trim('"').Trim();
            if (expanded.IndexOfAny(Path.GetInvalidPathChars()) >= 0) return null;
            try
            {
                string full = Path.GetFullPath(expanded);
                if (full.Length <= 3) return null; // 不允许直接安装到磁盘根目录
                return full.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
            }
            catch
            {
                return null;
            }
        }

        public static string StartMenuFolder()
        {
            // 尊重 APPDATA 环境变量：正常桌面会话中它与已知文件夹一致，
            // 也便于便携/受控环境将开始菜单快捷方式写入指定用户配置目录。
            string appData = Environment.GetEnvironmentVariable("APPDATA");
            if (string.IsNullOrEmpty(appData)) appData = Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);
            return Path.Combine(appData, @"Microsoft\Windows\Start Menu\Programs\星穹纪事");
        }

        public static string DesktopShortcutPath()
        {
            return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), "星穹纪事.lnk");
        }

        public static void CreateShortcut(string lnkPath, string targetPath, string workingDir, string description, string iconPath)
        {
            string parent = Path.GetDirectoryName(lnkPath);
            if (!Directory.Exists(parent)) Directory.CreateDirectory(parent);
            Type shellType = Type.GetTypeFromProgID("WScript.Shell");
            if (shellType == null) throw new InvalidOperationException("系统未注册 WScript.Shell，无法创建快捷方式。");
            object shell = Activator.CreateInstance(shellType);
            object shortcut = null;
            try
            {
                shortcut = shellType.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { lnkPath });
                Type scType = shortcut.GetType();
                scType.InvokeMember("TargetPath", BindingFlags.SetProperty, null, shortcut, new object[] { targetPath });
                scType.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, shortcut, new object[] { workingDir });
                scType.InvokeMember("Description", BindingFlags.SetProperty, null, shortcut, new object[] { description });
                scType.InvokeMember("IconLocation", BindingFlags.SetProperty, null, shortcut, new object[] { iconPath + ",0" });
                scType.InvokeMember("Save", BindingFlags.InvokeMethod, null, shortcut, null);
            }
            finally
            {
                if (shortcut != null) Marshal.FinalReleaseComObject(shortcut);
                if (shell != null) Marshal.FinalReleaseComObject(shell);
            }
        }

        public static void CreateShortcuts(string installDir, bool desktop)
        {
            string appPath = Path.Combine(installDir, AppExe);
            string uninstallPath = Path.Combine(installDir, UninstallerExe);
            string startDir = StartMenuFolder();
            CreateShortcut(Path.Combine(startDir, "星穹纪事.lnk"), appPath, installDir, "星穹纪事 · 星轨重现版", appPath);
            if (File.Exists(uninstallPath))
                CreateShortcut(Path.Combine(startDir, "卸载 星穹纪事.lnk"), uninstallPath, installDir, "卸载 星穹纪事", appPath);
            if (desktop)
                CreateShortcut(DesktopShortcutPath(), appPath, installDir, "星穹纪事 · 星轨重现版", appPath);
        }

        public static void RegisterInstall(string installDir)
        {
            string appPath = Path.Combine(installDir, AppExe);
            string uninstallPath = Path.Combine(installDir, UninstallerExe);
            long bytes = DirectorySize(installDir);
            try
            {
                RegAdd("DisplayName", ProductTitle, "REG_SZ");
                RegAdd("DisplayVersion", ProductVersion, "REG_SZ");
                RegAdd("Publisher", Publisher, "REG_SZ");
                RegAdd("InstallLocation", installDir, "REG_SZ");
                RegAdd("DisplayIcon", appPath + ",0", "REG_SZ");
                RegAdd("UninstallString", "\"" + uninstallPath + "\"", "REG_SZ");
                RegAdd("QuietUninstallString", "\"" + uninstallPath + "\" --silent", "REG_SZ");
                RegAdd("NoModify", "1", "REG_DWORD");
                RegAdd("NoRepair", "1", "REG_DWORD");
                RegAdd("Comments", "个人本地离线剧情档案与过场放映厅；无需联网。", "REG_SZ");
                RegAdd("EstimatedSize", ((int)Math.Max(1, bytes / 1024)).ToString(), "REG_DWORD");
                RegAdd("InstallDate", DateTime.Now.ToString("yyyyMMdd"), "REG_SZ");
            }
            catch
            {
                UnregisterInstall();
                throw;
            }
        }

        public static void UnregisterInstall()
        {
            try { RunReg("delete " + QuoteArg("HKCU\\" + InstallKey) + " /f", true); } catch { }
        }

        private static string QuoteArg(string value)
        {
            return "\"" + value.Replace("\"", "\\\"") + "\"";
        }

        private static void RegAdd(string name, string value, string type)
        {
            string args = "add " + QuoteArg("HKCU\\" + InstallKey) + " /v " + QuoteArg(name) + " /t " + type + " /d " + QuoteArg(value) + " /f";
            RunReg(args, false);
        }

        private static void RunReg(string arguments, bool ignoreFailure)
        {
            string regExe = Path.Combine(Environment.SystemDirectory, "reg.exe");
            ProcessStartInfo psi = new ProcessStartInfo(regExe, arguments);
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            psi.WindowStyle = ProcessWindowStyle.Hidden;
            psi.RedirectStandardOutput = true;
            psi.RedirectStandardError = true;
            using (Process proc = Process.Start(psi))
            {
                if (proc == null)
                {
                    if (!ignoreFailure) throw new InvalidOperationException("无法启动系统注册表工具。");
                    return;
                }
                string stdout = proc.StandardOutput.ReadToEnd();
                string stderr = proc.StandardError.ReadToEnd();
                proc.WaitForExit();
                if (proc.ExitCode != 0 && !ignoreFailure)
                {
                    string detail = string.IsNullOrEmpty(stderr) ? stdout : stderr;
                    throw new InvalidOperationException("无法写入当前用户的卸载信息。" + (detail != null ? detail.Trim() : ""));
                }
            }
        }

        public static void RemoveShortcuts()
        {
            SafeDelete(DesktopShortcutPath());
            try
            {
                string startDir = StartMenuFolder();
                if (Directory.Exists(startDir)) Directory.Delete(startDir, true);
            }
            catch { }
        }

        private static void SafeDelete(string path)
        {
            try { if (File.Exists(path)) File.Delete(path); } catch { }
        }

        public static long DirectorySize(string dir)
        {
            if (!Directory.Exists(dir)) return 0;
            long total = 0;
            try
            {
                foreach (string file in Directory.GetFiles(dir, "*", SearchOption.AllDirectories))
                {
                    try { total += new FileInfo(file).Length; } catch { }
                }
            }
            catch { }
            return total;
        }

        public static string FormatBytes(long bytes)
        {
            double value = bytes;
            if (value >= 1024 * 1024 * 1024) return (value / 1024 / 1024 / 1024).ToString("0.00") + " GiB";
            if (value >= 1024 * 1024) return (value / 1024 / 1024).ToString("0.0") + " MiB";
            if (value >= 1024) return (value / 1024).ToString("0.0") + " KiB";
            return value + " B";
        }

        public static byte[] ReadEmbedded(string name)
        {
            using (Stream stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(name))
            {
                if (stream == null) throw new InvalidOperationException("安装资源缺失：" + name);
                using (MemoryStream ms = new MemoryStream())
                {
                    stream.CopyTo(ms);
                    return ms.ToArray();
                }
            }
        }

        public static string ReadEmbeddedText(string name)
        {
            return Encoding.UTF8.GetString(ReadEmbedded(name));
        }
    }
}
