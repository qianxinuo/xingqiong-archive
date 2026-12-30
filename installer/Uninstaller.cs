using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;
using XingQiong.Setup;

namespace XingQiong.Uninstall
{
    internal sealed class UninstallForm : Form
    {
        public UninstallForm()
        {
            Text = "卸载 星穹纪事";
            StartPosition = FormStartPosition.CenterScreen;
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            MinimizeBox = false;
            ClientSize = new System.Drawing.Size(520, 230);
            BackColor = Color.FromArgb(9, 15, 24);
            ForeColor = Color.FromArgb(235, 240, 246);
            Font = new System.Drawing.Font("Microsoft YaHei UI", 10f);
            try { Icon = System.Drawing.Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

            Label title = new Label();
            title.Text = "卸载星穹纪事";
            title.Font = new System.Drawing.Font("Microsoft YaHei UI", 15f, FontStyle.Bold);
            title.ForeColor = Color.FromArgb(242, 203, 124);
            title.SetBounds(24, 20, 470, 34);
            Controls.Add(title);

            Label text = new Label();
            string dir = UninstallerApp.InstallDir;
            text.Text = "将移除：\r\n" + dir + "\r\n\r\n快捷方式、卸载登记与本地应用文件都会被清理；\r\n你的剧情阅读进度与观影存档会被保留。";
            text.ForeColor = Color.FromArgb(195, 207, 220);
            text.SetBounds(25, 62, 470, 98);
            Controls.Add(text);

            Button yes = new Button();
            yes.Text = "确认卸载";
            yes.SetBounds(280, 177, 104, 34);
            yes.FlatStyle = FlatStyle.Flat;
            yes.FlatAppearance.BorderColor = Color.FromArgb(242, 203, 124);
            yes.BackColor = Color.FromArgb(242, 203, 124);
            yes.ForeColor = Color.FromArgb(20, 25, 32);
            yes.Cursor = Cursors.Hand;
            yes.Click += delegate
            {
                string error;
                if (UninstallerApp.Cleanup(dir, out error))
                {
                    DialogResult = DialogResult.OK;
                    Close();
                }
                else
                {
                    MessageBox.Show(this, error, "卸载 星穹纪事", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                }
            };
            Controls.Add(yes);

            Button no = new Button();
            no.Text = "取消";
            no.SetBounds(394, 177, 100, 34);
            no.FlatStyle = FlatStyle.Flat;
            no.FlatAppearance.BorderColor = Color.FromArgb(58, 78, 102);
            no.BackColor = Color.FromArgb(15, 25, 39);
            no.ForeColor = Color.FromArgb(205, 216, 229);
            no.Cursor = Cursors.Hand;
            no.Click += delegate { DialogResult = DialogResult.Cancel; Close(); };
            Controls.Add(no);
            AcceptButton = yes;
            CancelButton = no;
        }
    }

    internal static class UninstallerApp
    {
        public static string InstallDir
        {
            get
            {
                string dir = AppDomain.CurrentDomain.BaseDirectory.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
                return dir;
            }
        }

        [STAThread]
        private static int Main(string[] args)
        {
            bool silent = false;
            foreach (string a in args) if (string.Equals(a, "--silent", StringComparison.OrdinalIgnoreCase)) silent = true;
            string dir = InstallDir;
            if (silent)
            {
                string error;
                bool ok = Cleanup(dir, out error);
                if (!ok) { try { Console.Error.WriteLine(error); } catch { } return 1; }
                return 0;
            }
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            using (UninstallForm form = new UninstallForm())
            {
                DialogResult result = form.ShowDialog();
                if (result == DialogResult.OK)
                {
                    MessageBox.Show("星穹纪事已从你的电脑中移除。\r\n\r\n你的阅读进度与观影存档仍保存在：\r\n" + Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "XingqiongArchive"),
                        "卸载完成", MessageBoxButtons.OK, MessageBoxIcon.Information);
                }
            }
            return 0;
        }

        public static bool Cleanup(string installDir, out string error)
        {
            error = "";
            string current = Path.GetFullPath(Assembly.GetExecutingAssembly().Location);
            string dir = Path.GetFullPath(installDir).TrimEnd('\\');
            if (!Directory.Exists(dir)) { error = "安装目录不存在：" + dir; return false; }
            string appExe = Path.Combine(dir, InstallUtil.AppExe);
            try
            {
                foreach (string file in Directory.GetFiles(dir, "*", SearchOption.TopDirectoryOnly))
                {
                    if (string.Equals(Path.GetFullPath(file), current, StringComparison.OrdinalIgnoreCase)) continue;
                    Exception lastError = null;
                    for (int attempt = 0; attempt < 60; attempt++)
                    {
                        try
                        {
                            File.Delete(file);
                            lastError = null;
                            break;
                        }
                        catch (Exception ex)
                        {
                            lastError = ex;
                            // 关闭大型可执行文件后，杀毒扫描或 Windows 映像缓存可能短暂占用句柄。
                            Thread.Sleep(180);
                        }
                    }
                    if (lastError != null)
                    {
                        error = "无法删除文件：" + Path.GetFileName(file) + "\r\n可能星穹纪事仍在运行，请先关闭应用后重试。\r\n\r\n" + lastError.Message;
                        return false;
                    }
                }
                foreach (string sub in Directory.GetDirectories(dir, "*", SearchOption.TopDirectoryOnly))
                {
                    Exception lastError = null;
                    for (int attempt = 0; attempt < 30; attempt++)
                    {
                        try
                        {
                            Directory.Delete(sub, true);
                            lastError = null;
                            break;
                        }
                        catch (Exception ex)
                        {
                            lastError = ex;
                            Thread.Sleep(180);
                        }
                    }
                    if (lastError != null)
                    {
                        error = "无法删除目录：" + Path.GetFileName(sub) + "\r\n请关闭占用该目录的程序后重试。\r\n\r\n" + lastError.Message;
                        return false;
                    }
                }
            }
            catch (Exception ex)
            {
                error = "清理安装目录失败：" + ex.Message;
                return false;
            }

            try { InstallUtil.UnregisterInstall(); } catch { }
            try { InstallUtil.RemoveShortcuts(); } catch { }
            ScheduleSelfDelete(current, dir);
            return true;
        }

        private static void ScheduleSelfDelete(string currentExe, string installDir)
        {
            try
            {
                string cmd = "/c ping 127.0.0.1 -n 2 >nul & del /f /q \"" + currentExe + "\" & rmdir /s /q \"" + installDir + "\"";
                ProcessStartInfo psi = new ProcessStartInfo("cmd.exe", cmd);
                psi.UseShellExecute = false;
                psi.CreateNoWindow = true;
                psi.WindowStyle = ProcessWindowStyle.Hidden;
                psi.WorkingDirectory = Path.GetTempPath();
                Process.Start(psi);
            }
            catch { }
        }
    }
}
