using System;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace XingQiong.Setup
{
    internal sealed class SetupForm : Form
    {
        private readonly InstallOptions _options;
        private Panel _page1;
        private Panel _page2;
        private Panel _page3;
        private Label _heroStep;
        private TextBox _pathBox;
        private GoldCheck _desktopCheck;
        private GoldCheck _launchCheck;
        private GoldCheck _agreeCheck;
        private GoldCheck _finishLaunch;
        private GoldButton _startBtn;
        private GoldButton _cancelBtn;
        private GoldButton _finishBtn;
        private GoldCheck _dummy;
        private Label _errorLabel;
        private GoldProgressBar _progressBar;
        private Label _percentLabel;
        private Label _statusLabel;
        private Label _finishPath;
        private System.Windows.Forms.Timer _toastTimer;
        private Label _toast;
        private int _currentPage = 1;
        private bool _installing;
        private bool _finished;
        private bool _cancelling;
        private CancellationTokenSource _cts;

        public SetupForm(InstallOptions options)
        {
            _options = options;
            Text = "星穹纪事 4.8.0 安装程序";
            StartPosition = FormStartPosition.CenterScreen;
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            MinimizeBox = false;
            ClientSize = new Size(820, 610);
            BackColor = InstallerTheme.Background;
            ForeColor = InstallerTheme.TextMain;
            Font = InstallerTheme.Font(9.5f, FontStyle.Regular);
            AutoScaleMode = AutoScaleMode.None;
            KeyPreview = true;
            try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

            BuildHero();
            BuildPage1();
            BuildPage2();
            BuildPage3();
            ShowPage(1);
            FormClosing += OnFormClosing;
            KeyDown += OnFormKeyDown;
            _toastTimer = new System.Windows.Forms.Timer();
            _toastTimer.Interval = 3200;
            _toastTimer.Tick += delegate { _toastTimer.Stop(); if (_toast != null) _toast.Visible = false; };
        }

        private void BuildHero()
        {
            HeroPanel hero = new HeroPanel();
            hero.SetBounds(0, 0, ClientSize.Width, 160);
            hero.Anchor = AnchorStyles.Top | AnchorStyles.Left | AnchorStyles.Right;
            Controls.Add(hero);

            PictureBox icon = new PictureBox();
            icon.Size = new Size(46, 46);
            icon.Location = new Point(44, 26);
            icon.SizeMode = PictureBoxSizeMode.StretchImage;
            icon.BackColor = Color.Transparent;
            try { icon.Image = Icon.ExtractAssociatedIcon(Application.ExecutablePath).ToBitmap(); } catch { }
            hero.Controls.Add(icon);

            Label brand = NewLabel("星穹纪事", 13.5f, FontStyle.Bold, InstallerTheme.TextMain);
            brand.SetBounds(103, 22, 190, 30);
            hero.Controls.Add(brand);
            Label brandSub = NewLabel("STAR RAIL ARCHIVE", 7.5f, FontStyle.Bold, InstallerTheme.Gold);
            brandSub.SetBounds(105, 51, 240, 18);
            hero.Controls.Add(brandSub);

            Panel versionPill = new Panel();
            versionPill.BackColor = Color.FromArgb(18, 35, 51);
            versionPill.SetBounds(622, 26, 154, 28);
            hero.Controls.Add(versionPill);
            Label version = NewLabel("v4.8.0 · 星轨重现版", 8.5f, FontStyle.Bold, InstallerTheme.Gold);
            version.Dock = DockStyle.Fill;
            version.TextAlign = ContentAlignment.MiddleCenter;
            versionPill.Controls.Add(version);

            Label title = NewLabel("安装星穹纪事", 21.5f, FontStyle.Bold, InstallerTheme.TextMain);
            title.SetBounds(44, 82, 520, 42);
            hero.Controls.Add(title);
            Label subtitle = NewLabel("Godot 4 原生离线版  ·  安装向导", 9.5f, FontStyle.Regular, InstallerTheme.TextSoft);
            subtitle.SetBounds(46, 127, 470, 22);
            hero.Controls.Add(subtitle);

            _heroStep = NewLabel("01 / 03 · 确认安装", 8.5f, FontStyle.Bold, InstallerTheme.TextMuted);
            _heroStep.SetBounds(610, 127, 166, 22);
            _heroStep.TextAlign = ContentAlignment.MiddleRight;
            hero.Controls.Add(_heroStep);
        }

        private void BuildPage1()
        {
            _page1 = NewPage();
            Controls.Add(_page1);

            Label head = NewLabel("把群星的篇章，装进桌面。", 16.5f, FontStyle.Bold, InstallerTheme.TextMain);
            head.SetBounds(50, 6, 720, 34);
            _page1.Controls.Add(head);

        Label sub = NewLabel("安装 4.8.0 离线剧情档案（含扩展篇章）、过场映像与星轨放映厅。\r\n全程离线，无需登录账号。", 9.2f, FontStyle.Regular, InstallerTheme.TextSoft);
            sub.SetBounds(51, 39, 720, 40);
            _page1.Controls.Add(sub);

            CardPanel features = new CardPanel();
            features.SetBounds(50, 84, 720, 76);
            _page1.Controls.Add(features);
        AddFeature(features, 18, "图鉴", "过场映像");
            AddFeature(features, 258, "6 段", "官方字幕 · 26 条");
            AddFeature(features, 498, "118,024 段", "对白 · 完整离线阅读");
            AddDivider(features, 240);
            AddDivider(features, 480);

            Label pathTitle = NewLabel("安装位置", 9.4f, FontStyle.Bold, InstallerTheme.TextSoft);
            pathTitle.SetBounds(52, 172, 140, 22);
            _page1.Controls.Add(pathTitle);
            Label hint = NewLabel("仅为当前用户安装，无需管理员权限", 8.2f, FontStyle.Regular, InstallerTheme.TextMuted);
            hint.SetBounds(450, 174, 320, 20);
            hint.TextAlign = ContentAlignment.MiddleRight;
            _page1.Controls.Add(hint);

            _pathBox = new TextBox();
            _pathBox.Font = InstallerTheme.Font(10.0f, FontStyle.Regular);
            _pathBox.BackColor = Color.FromArgb(11, 19, 30);
            _pathBox.ForeColor = InstallerTheme.TextMain;
            _pathBox.BorderStyle = BorderStyle.FixedSingle;
            _pathBox.SetBounds(52, 196, 588, 32);
            _pathBox.Text = _options.Dir;
            _pathBox.TextChanged += delegate { ValidatePath(); };
            _page1.Controls.Add(_pathBox);

            GoldButton browse = new GoldButton();
            browse.Text = "浏览…";
            browse.CornerRadius = 9f;
            browse.SetBounds(650, 195, 120, 34);
            browse.Click += OnBrowse;
            _page1.Controls.Add(browse);

            _errorLabel = NewLabel("", 8.4f, FontStyle.Regular, InstallerTheme.Danger);
            _errorLabel.SetBounds(53, 231, 716, 19);
            _errorLabel.Visible = false;
            _page1.Controls.Add(_errorLabel);

            _desktopCheck = new GoldCheck();
            _desktopCheck.Text = "创建桌面快捷方式";
            _desktopCheck.Checked = _options.DesktopShortcut;
            _desktopCheck.SetBounds(52, 254, 260, 26);
            _page1.Controls.Add(_desktopCheck);

            _launchCheck = new GoldCheck();
            _launchCheck.Text = "安装完成后启动星穹纪事";
            _launchCheck.Checked = true;
            _launchCheck.SetBounds(330, 254, 330, 26);
            _page1.Controls.Add(_launchCheck);

            CardPanel notice = new CardPanel();
            notice.BackColor = Color.FromArgb(13, 24, 39);
            notice.SetBounds(50, 288, 720, 74);
            _page1.Controls.Add(notice);
            Label noticeHead = NewLabel("版权与使用提醒", 8.7f, FontStyle.Bold, InstallerTheme.Gold);
            noticeHead.SetBounds(16, 10, 200, 19);
            notice.Controls.Add(noticeHead);
            Label noticeText = NewLabel("本程序仅供个人本地离线阅览。游戏剧情、角色与过场影像 / 音频版权归米哈游 / HoYoverse 所有；\r\n请勿公开传播含影像的安装包，或将其用于商业用途。", 8.3f, FontStyle.Regular, InstallerTheme.TextSoft);
            noticeText.SetBounds(16, 31, 690, 36);
            notice.Controls.Add(noticeText);

            _agreeCheck = new GoldCheck();
            _agreeCheck.Text = "我已阅读并同意《使用说明》与《版权声明》";
            _agreeCheck.SetBounds(52, 370, 410, 26);
            _agreeCheck.CheckedChanged += delegate { ValidatePath(); };
            _page1.Controls.Add(_agreeCheck);

            LinkLabel usageLink = NewLink("查看使用说明", 474, 372);
            usageLink.LinkClicked += delegate { ShowNotice("使用说明", "usage.txt"); };
            _page1.Controls.Add(usageLink);
            LinkLabel noticeLink = NewLink("查看版权声明", 604, 372);
            noticeLink.LinkClicked += delegate { ShowNotice("版权与第三方许可", "notices.txt"); };
            _page1.Controls.Add(noticeLink);

            _startBtn = new GoldButton();
            _startBtn.Text = "开始安装";
            _startBtn.Filled = true;
            _startBtn.SetBounds(660, 402, 110, 42);
            _startBtn.Click += OnStartInstall;
            _page1.Controls.Add(_startBtn);

            GoldButton exitBtn = new GoldButton();
            exitBtn.Text = "退出";
            exitBtn.SetBounds(550, 402, 96, 42);
            exitBtn.Click += delegate { Close(); };
            _page1.Controls.Add(exitBtn);

            AddFooter(_page1, "安装向导 · 个人本地离线阅读版");
            ValidatePath();
        }

        private void BuildPage2()
        {
            _page2 = NewPage();
            Controls.Add(_page2);

            Label head = NewLabel("正在把星轨装订成册…", 16.5f, FontStyle.Bold, InstallerTheme.TextMain);
            head.SetBounds(50, 12, 560, 34);
            _page2.Controls.Add(head);
            Label sub = NewLabel("正在释放剧情档案、过场影像与字幕，请稍候。", 9.2f, FontStyle.Regular, InstallerTheme.TextSoft);
            sub.SetBounds(51, 48, 600, 24);
            _page2.Controls.Add(sub);

            _percentLabel = NewLabel("0%", 22f, FontStyle.Bold, InstallerTheme.Gold);
            _percentLabel.SetBounds(658, 4, 112, 46);
            _percentLabel.TextAlign = ContentAlignment.MiddleRight;
            _page2.Controls.Add(_percentLabel);

            _progressBar = new GoldProgressBar();
            _progressBar.SetBounds(50, 94, 720, 14);
            _page2.Controls.Add(_progressBar);

            _statusLabel = NewLabel("正在准备安装文件…", 9.2f, FontStyle.Regular, InstallerTheme.TextSoft);
            _statusLabel.SetBounds(51, 118, 718, 24);
            _page2.Controls.Add(_statusLabel);

            CardPanel tip = new CardPanel();
            tip.SetBounds(50, 156, 720, 188);
            _page2.Controls.Add(tip);
            Label tipHead = NewLabel("安装内容", 9.0f, FontStyle.Bold, InstallerTheme.Gold);
            tipHead.SetBounds(20, 15, 180, 22);
            tip.Controls.Add(tipHead);
                AddTipRow(tip, 48, "XingQiongJiShi.exe  ·  Godot 4.8 原生应用（约 2.0 GiB）");
        AddTipRow(tip, 78, "过场映像与海报  ·  OGV / Vorbis · 离线放映");
            AddTipRow(tip, 108, "6 段官方字幕（26 条时间轴）与完整剧情数据");
            AddTipRow(tip, 138, "桌面 / 开始菜单快捷方式、使用说明与卸载程序");

            Label note = NewLabel("安装完成后会登记到 Windows「设置 → 应用」。\r\n卸载时不会删除你的阅读进度与观影存档。", 8.6f, FontStyle.Regular, InstallerTheme.TextMuted);
            note.SetBounds(52, 356, 716, 36);
            _page2.Controls.Add(note);

            _cancelBtn = new GoldButton();
            _cancelBtn.Text = "取消安装";
            _cancelBtn.SetBounds(660, 402, 110, 42);
            _cancelBtn.Click += OnCancelInstall;
            _page2.Controls.Add(_cancelBtn);
            AddFooter(_page2, "安装向导 · 正在安装");
        }

        private void BuildPage3()
        {
            _page3 = NewPage();
            Controls.Add(_page3);

            SuccessMark mark = new SuccessMark();
            mark.SetBounds(50, 12, 56, 56);
            _page3.Controls.Add(mark);
            Label head = NewLabel("安装完成", 19.5f, FontStyle.Bold, InstallerTheme.TextMain);
            head.SetBounds(122, 12, 520, 38);
            _page3.Controls.Add(head);
            Label sub = NewLabel("星穹纪事 4.8.0 已在这台电脑上就绪。", 9.4f, FontStyle.Regular, InstallerTheme.TextSoft);
            sub.SetBounds(124, 48, 600, 24);
            _page3.Controls.Add(sub);

            CardPanel summary = new CardPanel();
            summary.SetBounds(50, 104, 720, 112);
            _page3.Controls.Add(summary);
            Label where = NewLabel("已安装至", 8.7f, FontStyle.Bold, InstallerTheme.TextMuted);
            where.SetBounds(20, 13, 160, 20);
            summary.Controls.Add(where);
            _finishPath = NewLabel(_options.Dir, 10.7f, FontStyle.Bold, InstallerTheme.TextMain);
            _finishPath.SetBounds(20, 36, 680, 28);
            summary.Controls.Add(_finishPath);
            Label shortcutNote = NewLabel("开始菜单与桌面快捷方式已创建；可随时从「设置 → 应用」卸载。", 8.5f, FontStyle.Regular, InstallerTheme.TextMuted);
            shortcutNote.SetBounds(20, 77, 680, 22);
            summary.Controls.Add(shortcutNote);

            _finishLaunch = new GoldCheck();
            _finishLaunch.Text = "立即启动星穹纪事";
            _finishLaunch.Checked = _launchCheck.Checked;
            _finishLaunch.SetBounds(52, 242, 360, 26);
            _page3.Controls.Add(_finishLaunch);

            Label tip = NewLabel("首次启动将加载内嵌的剧情与过场资源，通常只需几秒。\r\n若显卡驱动不支持 OpenGL 3.3，请先更新显卡驱动后再运行。", 8.7f, FontStyle.Regular, InstallerTheme.TextMuted);
            tip.SetBounds(52, 282, 716, 40);
            _page3.Controls.Add(tip);

            _finishBtn = new GoldButton();
            _finishBtn.Text = "完成";
            _finishBtn.Filled = true;
            _finishBtn.SetBounds(660, 402, 110, 42);
            _finishBtn.Click += OnFinish;
            _page3.Controls.Add(_finishBtn);

            GoldButton open = new GoldButton();
            open.Text = "打开安装目录";
            open.SetBounds(516, 402, 134, 42);
            open.Click += delegate
            {
                try { System.Diagnostics.Process.Start("explorer.exe", "\"" + _options.Dir + "\""); } catch { }
            };
            _page3.Controls.Add(open);
            AddFooter(_page3, "安装向导 · 安装完成");
        }

        private Panel NewPage()
        {
            Panel page = new Panel();
            page.SetBounds(0, 160, 820, 450);
            page.BackColor = InstallerTheme.Background;
            page.Visible = false;
            return page;
        }

        private Label NewLabel(string text, float size, FontStyle style, Color color)
        {
            Label label = new Label();
            label.Text = text;
            label.Font = InstallerTheme.Font(size, style);
            label.ForeColor = color;
            label.BackColor = Color.Transparent;
            label.AutoSize = false;
            label.UseMnemonic = false;
            return label;
        }

        private LinkLabel NewLink(string text, int x, int y)
        {
            LinkLabel link = new LinkLabel();
            link.Text = text;
            link.Font = InstallerTheme.Font(8.7f, FontStyle.Regular);
            link.LinkColor = InstallerTheme.Gold;
            link.ActiveLinkColor = InstallerTheme.GoldHover;
            link.VisitedLinkColor = InstallerTheme.Gold;
            link.LinkBehavior = LinkBehavior.HoverUnderline;
            link.BackColor = Color.Transparent;
            link.AutoSize = false;
            link.SetBounds(x, y, 108, 22);
            link.Cursor = Cursors.Hand;
            return link;
        }

        private void AddFooter(Panel page, string leftText)
        {
            Label footer = NewLabel(leftText, 8.2f, FontStyle.Regular, InstallerTheme.TextMuted);
            footer.SetBounds(52, 414, 450, 22);
            page.Controls.Add(footer);
        }

        private void AddFeature(Panel card, int x, string value, string caption)
        {
            Label v = NewLabel(value, 14.2f, FontStyle.Bold, InstallerTheme.Gold);
            v.SetBounds(x, 10, 215, 30);
            card.Controls.Add(v);
            Label c = NewLabel(caption, 8.4f, FontStyle.Regular, InstallerTheme.TextSoft);
            c.SetBounds(x + 1, 43, 220, 20);
            card.Controls.Add(c);
        }

        private void AddDivider(Panel card, int x)
        {
            Panel p = new Panel();
            p.BackColor = InstallerTheme.Border;
            p.SetBounds(x, 16, 1, 44);
            card.Controls.Add(p);
        }

        private void AddTipRow(Panel card, int y, string text)
        {
            Label dot = NewLabel("◆", 6.0f, FontStyle.Regular, InstallerTheme.Gold);
            dot.SetBounds(20, y + 1, 16, 20);
            card.Controls.Add(dot);
            Label line = NewLabel(text, 9.0f, FontStyle.Regular, InstallerTheme.TextSoft);
            line.SetBounds(40, y, 660, 22);
            card.Controls.Add(line);
        }

        private void ShowPage(int page)
        {
            _currentPage = page;
            _page1.Visible = page == 1;
            _page2.Visible = page == 2;
            _page3.Visible = page == 3;
            if (page == 1)
            {
                _heroStep.Text = "01 / 03 · 确认安装";
                _heroStep.ForeColor = InstallerTheme.Gold;
            }
            else if (page == 2)
            {
                _heroStep.Text = "02 / 03 · 正在安装";
                _heroStep.ForeColor = InstallerTheme.Gold;
            }
            else
            {
                _heroStep.Text = "03 / 03 · 安装完成";
                _heroStep.ForeColor = InstallerTheme.Teal;
            }
            Invalidate(true);
        }

        private void ValidatePath()
        {
            string dir = InstallUtil.NormalizeDir(_pathBox.Text);
            string error = "";
            if (dir == null) error = "请输入有效的安装位置（不能是磁盘根目录）。";
            else if (IsForbiddenDir(dir)) error = "不能直接安装到 Windows 系统目录，请更换位置。";
            _errorLabel.Text = error;
            _errorLabel.Visible = error.Length > 0;
            if (_startBtn != null) _startBtn.Enabled = error.Length == 0 && _agreeCheck.Checked;
        }

        private bool IsForbiddenDir(string dir)
        {
            string[] blocked = new string[] {
                Environment.GetFolderPath(Environment.SpecialFolder.Windows),
                Environment.SystemDirectory
            };
            foreach (string b in blocked)
            {
                if (string.IsNullOrEmpty(b)) continue;
                string n = Path.GetFullPath(b).TrimEnd('\\');
                if (string.Equals(dir, n, StringComparison.OrdinalIgnoreCase) || dir.StartsWith(n + "\\", StringComparison.OrdinalIgnoreCase)) return true;
            }
            return false;
        }

        private void OnBrowse(object sender, EventArgs e)
        {
            using (FolderBrowserDialog dlg = new FolderBrowserDialog())
            {
                dlg.Description = "选择星穹纪事的安装位置";
                dlg.ShowNewFolderButton = true;
                string current = InstallUtil.NormalizeDir(_pathBox.Text);
                dlg.SelectedPath = current != null && Directory.Exists(current) ? current : Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                if (dlg.ShowDialog(this) == DialogResult.OK) _pathBox.Text = dlg.SelectedPath;
            }
        }

        private void ShowNotice(string title, string resource)
        {
            try
            {
                using (NoticeDialog dlg = new NoticeDialog(title, InstallUtil.ReadEmbeddedText(resource)))
                    dlg.ShowDialog(this);
            }
            catch (Exception ex)
            {
                MessageBox.Show(this, "无法打开文档：" + ex.Message, "星穹纪事", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        private void OnStartInstall(object sender, EventArgs e)
        {
            string dir = InstallUtil.NormalizeDir(_pathBox.Text);
            if (dir == null || !_agreeCheck.Checked) { ValidatePath(); return; }
            if (IsForbiddenDir(dir)) { ValidatePath(); return; }
            _options.Dir = dir;
            _options.DesktopShortcut = _desktopCheck.Checked;
            _options.Launch = _launchCheck.Checked;
            StartInstall();
        }

        private void StartInstall()
        {
            _installing = true;
            _cancelling = false;
            _cts = new CancellationTokenSource();
            _progressBar.Value = 0;
            _percentLabel.Text = "0%";
            _statusLabel.Text = "正在准备安装文件…";
            _cancelBtn.Enabled = true;
            _finishLaunch.Checked = _launchCheck.Checked;
            ShowPage(2);
            CancellationToken token = _cts.Token;
            Action<InstallProgressInfo> progress = OnInstallProgress;
            Task.Factory.StartNew(delegate
            {
                try
                {
                    InstallEngine.Install(_options, progress, token);
                    BeginInvoke(new Action(OnInstallSucceeded));
                }
                catch (OperationCanceledException)
                {
                    BeginInvoke(new Action(OnInstallCancelled));
                }
                catch (Exception ex)
                {
                    BeginInvoke(new Action<Exception>(OnInstallFailed), ex);
                }
            });
        }

        private void OnInstallProgress(InstallProgressInfo info)
        {
            if (IsDisposed) return;
            if (InvokeRequired)
            {
                try { BeginInvoke(new Action<InstallProgressInfo>(OnInstallProgress), info); } catch { }
                return;
            }
            if (!_installing) return;
            _progressBar.Value = info.Fraction;
            _percentLabel.Text = ((int)Math.Round(info.Fraction * 100.0)) + "%";
            _statusLabel.Text = info.Status;
        }

        private void OnInstallSucceeded()
        {
            _installing = false;
            _finished = true;
            _progressBar.Value = 1.0;
            _percentLabel.Text = "100%";
            _statusLabel.Text = "星穹纪事已安装完成。";
            _finishPath.Text = _options.Dir;
            _finishLaunch.Checked = _launchCheck.Checked;
            ShowPage(3);
            _finishBtn.Focus();
        }

        private void OnInstallCancelled()
        {
            _installing = false;
            _cancelling = false;
            ShowPage(1);
            ValidatePath();
            MessageBox.Show(this, "安装已取消，未完成的文件已清理。", "星穹纪事", MessageBoxButtons.OK, MessageBoxIcon.Information);
        }

        private void OnInstallFailed(Exception ex)
        {
            _installing = false;
            ShowPage(1);
            ValidatePath();
            string message = "安装未能完成：\r\n\r\n" + ex.Message + "\r\n\r\n请确认安装目录可写、应用未在运行，或更换一个安装位置后重试。";
            MessageBox.Show(this, message, "星穹纪事 安装程序", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }

        private void OnCancelInstall(object sender, EventArgs e)
        {
            if (!_installing || _cts == null) return;
            if (MessageBox.Show(this, "确定要取消安装吗？已释放的未完成文件将被清理。", "星穹纪事", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
            _cancelling = true;
            _cancelBtn.Enabled = false;
            _statusLabel.Text = "正在取消安装…";
            try { _cts.Cancel(); } catch { }
        }

        private void OnFinish(object sender, EventArgs e)
        {
            if (_finishLaunch.Checked)
            {
                try { InstallEngine.LaunchApp(_options.Dir); }
                catch (Exception ex)
                {
                    MessageBox.Show(this, "应用已安装，但未能自动启动：\r\n" + ex.Message + "\r\n\r\n可稍后从桌面或开始菜单启动。", "星穹纪事", MessageBoxButtons.OK, MessageBoxIcon.Information);
                }
            }
            _finished = true;
            Close();
        }

        private void OnFormClosing(object sender, FormClosingEventArgs e)
        {
            if (_installing)
            {
                e.Cancel = true;
                if (!_cancelling)
                {
                    MessageBox.Show(this, "安装正在进行中。\r\n如需退出，请先点击「取消安装」等待清理完成。", "星穹纪事", MessageBoxButtons.OK, MessageBoxIcon.Information);
                }
            }
        }

        private void OnFormKeyDown(object sender, KeyEventArgs e)
        {
            if (e.KeyCode != Keys.Escape) return;
            if (_currentPage == 1) Close();
            else if (_currentPage == 2) OnCancelInstall(_cancelBtn, EventArgs.Empty);
            else if (_currentPage == 3) { _finishLaunch.Checked = false; _finished = true; Close(); }
            e.Handled = true;
        }
    }

    internal static class Program
    {
        [STAThread]
        private static int Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            InstallOptions options = ParseArgs(args);
            if (options.Silent)
            {
                try
                {
                    InstallEngine.Install(options, null, CancellationToken.None);
                    if (options.Launch) InstallEngine.LaunchApp(options.Dir);
                    return 0;
                }
                catch (Exception ex)
                {
                    try { Console.Error.WriteLine(ex.ToString()); } catch { }
                    return 1;
                }
            }
            try
            {
                Application.Run(new SetupForm(options));
                return 0;
            }
            catch (Exception ex)
            {
                MessageBox.Show("安装程序遇到错误：\r\n" + ex.Message, "星穹纪事 安装程序", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return 1;
            }
        }

        private static InstallOptions ParseArgs(string[] args)
        {
            bool silent = HasFlag(args, "--silent");
            InstallOptions o = new InstallOptions();
            o.Silent = silent;
            o.DesktopShortcut = !HasFlag(args, "--no-desktop");
            o.Launch = silent ? HasFlag(args, "--launch") : !HasFlag(args, "--no-launch");
            string dir = GetValue(args, "--dir");
            string normalized = dir != null ? InstallUtil.NormalizeDir(dir) : null;
            o.Dir = normalized != null ? normalized : InstallUtil.DefaultInstallDir();
            return o;
        }

        private static bool HasFlag(string[] args, string name)
        {
            foreach (string a in args) if (string.Equals(a, name, StringComparison.OrdinalIgnoreCase)) return true;
            return false;
        }

        private static string GetValue(string[] args, string name)
        {
            for (int i = 0; i < args.Length; i++)
            {
                if (string.Equals(args[i], name, StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length) return args[i + 1];
                if (args[i].StartsWith(name + "=", StringComparison.OrdinalIgnoreCase)) return args[i].Substring(name.Length + 1);
            }
            return null;
        }
    }
}
