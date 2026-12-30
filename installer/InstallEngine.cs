using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Threading;

namespace XingQiong.Setup
{
    public sealed class InstallOptions
    {
        public string Dir;
        public bool DesktopShortcut = true;
        public bool Launch = false;
        public bool Silent = false;
    }

    public sealed class InstallProgressInfo
    {
        public long Done;
        public long Total;
        public string Status;
        public double Fraction
        {
            get { return Total > 0 ? Math.Min(1.0, (double)Done / Total) : 0.0; }
        }
    }

    internal static class InstallEngine
    {
        public static void Install(InstallOptions options, Action<InstallProgressInfo> progress, CancellationToken token)
        {
            if (options == null) throw new ArgumentNullException("options");
            string target = InstallUtil.NormalizeDir(options.Dir);
            if (target == null) throw new InvalidOperationException("安装位置无效，请重新选择目录。");
            if (File.Exists(target)) throw new IOException("所选位置是一个文件，无法作为安装目录。");

            bool existed = Directory.Exists(target);
            if (!existed) Directory.CreateDirectory(target);
            List<string> createdFiles = new List<string>();
            List<string> createdDirs = new List<string>();
            bool shortcutsTouched = false;
            bool registered = false;

            try
            {
                using (Stream resource = Assembly.GetExecutingAssembly().GetManifestResourceStream("payload.zip"))
                {
                    if (resource == null) throw new InvalidOperationException("安装包资源缺失（payload.zip）。");
                    using (ZipArchive zip = new ZipArchive(resource, ZipArchiveMode.Read, false))
                    {
                        long total = 0;
                        foreach (ZipArchiveEntry entry in zip.Entries)
                        {
                            if (!string.IsNullOrEmpty(entry.Name)) total += entry.Length;
                        }
                        long done = 0;
                        long lastReport = 0;
                        Report(progress, new InstallProgressInfo { Done = 0, Total = total, Status = "正在准备安装文件…" });

                        foreach (ZipArchiveEntry entry in zip.Entries)
                        {
                            token.ThrowIfCancellationRequested();
                            if (string.IsNullOrEmpty(entry.Name)) continue;
                            string rel = entry.FullName.Replace('/', Path.DirectorySeparatorChar).Replace('\\', Path.DirectorySeparatorChar);
                            string dest = Path.GetFullPath(Path.Combine(target, rel));
                            string prefix = target.EndsWith(Path.DirectorySeparatorChar.ToString()) ? target : target + Path.DirectorySeparatorChar;
                            if (!dest.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
                                throw new IOException("安装包中包含非法路径：" + entry.FullName);
                            string parent = Path.GetDirectoryName(dest);
                            if (!Directory.Exists(parent))
                            {
                                Stack<string> missing = new Stack<string>();
                                string cursor = parent;
                                while (!string.IsNullOrEmpty(cursor) && !Directory.Exists(cursor))
                                {
                                    missing.Push(cursor);
                                    cursor = Path.GetDirectoryName(cursor);
                                }
                                while (missing.Count > 0)
                                {
                                    string d = missing.Pop();
                                    Directory.CreateDirectory(d);
                                    createdDirs.Add(d);
                                }
                            }
                            bool fileExisted = File.Exists(dest);
                            Report(progress, new InstallProgressInfo { Done = done, Total = total, Status = "正在释放：" + entry.Name });
                            using (Stream input = entry.Open())
                            using (FileStream output = new FileStream(dest, FileMode.Create, FileAccess.Write, FileShare.None, 1024 * 1024))
                            {
                                byte[] buffer = new byte[1024 * 1024];
                                int read;
                                while ((read = input.Read(buffer, 0, buffer.Length)) > 0)
                                {
                                    token.ThrowIfCancellationRequested();
                                    output.Write(buffer, 0, read);
                                    done += read;
                                    if (done - lastReport >= 4L * 1024 * 1024 || done >= total)
                                    {
                                        lastReport = done;
                                        Report(progress, new InstallProgressInfo { Done = done, Total = total, Status = "正在释放：" + entry.Name });
                                    }
                                }
                            }
                            if (!fileExisted) createdFiles.Add(dest);
                        }
                    }
                }

                string appPath = Path.Combine(target, InstallUtil.AppExe);
                string uninstallerPath = Path.Combine(target, InstallUtil.UninstallerExe);
                if (!File.Exists(appPath) || new FileInfo(appPath).Length == 0)
                    throw new IOException("安装包完整性校验失败：缺少主程序。");
                if (!File.Exists(uninstallerPath) || new FileInfo(uninstallerPath).Length == 0)
                    throw new IOException("安装包完整性校验失败：缺少卸载程序。");

                token.ThrowIfCancellationRequested();
                Report(progress, new InstallProgressInfo { Done = 1, Total = 1, Status = "正在创建快捷方式…" });
                shortcutsTouched = true;
                InstallUtil.CreateShortcuts(target, options.DesktopShortcut);
                token.ThrowIfCancellationRequested();
                Report(progress, new InstallProgressInfo { Done = 1, Total = 1, Status = "正在登记卸载信息…" });
                try
                {
                    InstallUtil.RegisterInstall(target);
                    registered = true;
                }
                catch
                {
                    // 应用文件、快捷方式与卸载程序已就绪。少数受限环境会禁止写入
                    // 当前用户的卸载登记项，不应因此让一次完整安装失败。
                    registered = false;
                }
                Report(progress, new InstallProgressInfo { Done = 1, Total = 1, Status = "星穹纪事已安装完成。" });
            }
            catch (OperationCanceledException)
            {
                Rollback(createdFiles, createdDirs, target, existed);
                if (shortcutsTouched) { try { InstallUtil.RemoveShortcuts(); } catch { } }
                if (registered) { try { InstallUtil.UnregisterInstall(); } catch { } }
                throw;
            }
            catch
            {
                Rollback(createdFiles, createdDirs, target, existed);
                if (shortcutsTouched) { try { InstallUtil.RemoveShortcuts(); } catch { } }
                if (registered) { try { InstallUtil.UnregisterInstall(); } catch { } }
                throw;
            }
        }

        private static void Rollback(List<string> files, List<string> dirs, string target, bool existed)
        {
            for (int i = files.Count - 1; i >= 0; i--)
            {
                try { if (File.Exists(files[i])) File.Delete(files[i]); } catch { }
            }
            for (int i = dirs.Count - 1; i >= 0; i--)
            {
                try { if (Directory.Exists(dirs[i]) && Directory.GetFileSystemEntries(dirs[i]).Length == 0) Directory.Delete(dirs[i]); } catch { }
            }
            try
            {
                if (!existed && Directory.Exists(target) && Directory.GetFileSystemEntries(target).Length == 0) Directory.Delete(target);
            }
            catch { }
        }

        private static void Report(Action<InstallProgressInfo> progress, InstallProgressInfo info)
        {
            if (progress != null) progress(info);
        }

        public static void LaunchApp(string dir)
        {
            string app = Path.Combine(dir, InstallUtil.AppExe);
            ProcessStartInfo info = new ProcessStartInfo();
            info.FileName = app;
            info.WorkingDirectory = dir;
            info.UseShellExecute = true;
            Process.Start(info);
        }
    }
}
