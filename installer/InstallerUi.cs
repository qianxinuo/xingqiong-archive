using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Windows.Forms;

namespace XingQiong.Setup
{
    internal static class InstallerTheme
    {
        public static readonly Color Background = Color.FromArgb(8, 14, 22);
        public static readonly Color HeroTop = Color.FromArgb(12, 22, 36);
        public static readonly Color HeroBottom = Color.FromArgb(9, 16, 27);
        public static readonly Color Card = Color.FromArgb(16, 26, 41);
        public static readonly Color CardLight = Color.FromArgb(20, 32, 49);
        public static readonly Color Border = Color.FromArgb(36, 52, 73);
        public static readonly Color Gold = Color.FromArgb(242, 203, 124);
        public static readonly Color GoldHover = Color.FromArgb(255, 218, 146);
        public static readonly Color GoldDeep = Color.FromArgb(195, 148, 72);
        public static readonly Color TextMain = Color.FromArgb(239, 243, 248);
        public static readonly Color TextSoft = Color.FromArgb(188, 200, 214);
        public static readonly Color TextMuted = Color.FromArgb(126, 143, 162);
        public static readonly Color Teal = Color.FromArgb(85, 200, 169);
        public static readonly Color Danger = Color.FromArgb(192, 92, 92);

        public static Font Font(float size, FontStyle style)
        {
            try { return new Font("Microsoft YaHei UI", size, style, GraphicsUnit.Point); }
            catch
            {
                try { return new Font("Microsoft YaHei", size, style, GraphicsUnit.Point); }
                catch { return new Font("Segoe UI", size, style, GraphicsUnit.Point); }
            }
        }

        public static GraphicsPath RoundRect(RectangleF rect, float radius)
        {
            float r = Math.Min(radius, Math.Min(rect.Width, rect.Height) / 2f);
            GraphicsPath path = new GraphicsPath();
            if (r <= 0.1f)
            {
                path.AddRectangle(rect);
                return path;
            }
            float d = r * 2f;
            path.AddArc(rect.X, rect.Y, d, d, 180, 90);
            path.AddArc(rect.Right - d, rect.Y, d, d, 270, 90);
            path.AddArc(rect.Right - d, rect.Bottom - d, d, d, 0, 90);
            path.AddArc(rect.X, rect.Bottom - d, d, d, 90, 90);
            path.CloseFigure();
            return path;
        }
    }

    internal sealed class GoldButton : Button
    {
        public bool Filled;
        public float CornerRadius = -1f;
        private bool _hover;
        private bool _down;

        public GoldButton()
        {
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
            FlatStyle = FlatStyle.Flat;
            FlatAppearance.BorderSize = 0;
            BackColor = Color.Transparent;
            Font = InstallerTheme.Font(10.0f, FontStyle.Bold);
            Cursor = Cursors.Hand;
            UseMnemonic = false;
        }

        protected override void OnMouseEnter(EventArgs e) { _hover = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { _hover = false; _down = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnMouseDown(MouseEventArgs mevent) { _down = true; Invalidate(); base.OnMouseDown(mevent); }
        protected override void OnMouseUp(MouseEventArgs mevent) { _down = false; Invalidate(); base.OnMouseUp(mevent); }
        protected override void OnEnabledChanged(EventArgs e) { Invalidate(); base.OnEnabledChanged(e); }
        protected override void OnGotFocus(EventArgs e) { Invalidate(); base.OnGotFocus(e); }
        protected override void OnLostFocus(EventArgs e) { Invalidate(); base.OnLostFocus(e); }

        protected override void OnPaint(PaintEventArgs pevent)
        {
            Graphics g = pevent.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.Clear(Parent != null ? Parent.BackColor : InstallerTheme.Background);
            RectangleF r = new RectangleF(1.2f, 1.2f, Width - 3.4f, Height - 3.4f);
            float radius = CornerRadius >= 0 ? CornerRadius : r.Height / 2f;
            using (GraphicsPath path = InstallerTheme.RoundRect(r, radius))
            {
                Color fill, border, text;
                if (!Enabled)
                {
                    fill = Filled ? Color.FromArgb(49, 57, 65) : Color.FromArgb(17, 25, 36);
                    border = Color.FromArgb(43, 55, 70);
                    text = Color.FromArgb(102, 114, 128);
                }
                else if (Filled)
                {
                    fill = _down ? InstallerTheme.GoldDeep : (_hover ? InstallerTheme.GoldHover : InstallerTheme.Gold);
                    border = fill;
                    text = Color.FromArgb(21, 25, 31);
                }
                else
                {
                    fill = _down ? Color.FromArgb(13, 22, 34) : (_hover ? Color.FromArgb(22, 36, 54) : Color.FromArgb(14, 24, 37));
                    border = _hover ? InstallerTheme.GoldDeep : InstallerTheme.Border;
                    text = _hover ? InstallerTheme.TextMain : InstallerTheme.TextSoft;
                }
                using (SolidBrush brush = new SolidBrush(fill)) g.FillPath(brush, path);
                if (Filled && Enabled)
                {
                    using (Pen glow = new Pen(Color.FromArgb(70, 255, 226, 170), 1.0f)) g.DrawPath(glow, path);
                }
                else
                {
                    using (Pen pen = new Pen(border, 1.0f)) g.DrawPath(pen, path);
                }
                TextRenderer.DrawText(g, Text, Font, new Rectangle(0, 0, Width, Height), text,
                    TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPadding);
                if (Focused && ShowFocusCues)
                {
                    RectangleF focus = new RectangleF(r.X + 5, r.Y + 5, r.Width - 10, r.Height - 10);
                    using (GraphicsPath fp = InstallerTheme.RoundRect(focus, Math.Max(2f, radius - 4f)))
                    using (Pen fpPen = new Pen(Color.FromArgb(130, 255, 235, 190), 1f)) { fpPen.DashStyle = DashStyle.Dot; g.DrawPath(fpPen, fp); }
                }
            }
        }
    }

    internal sealed class GoldCheck : CheckBox
    {
        private bool _hover;
        public Color BoxAccent = InstallerTheme.Gold;

        public GoldCheck()
        {
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
            AutoSize = false;
            Height = 26;
            BackColor = Color.Transparent;
            Font = InstallerTheme.Font(9.5f, FontStyle.Regular);
            Cursor = Cursors.Hand;
            UseMnemonic = false;
        }

        protected override void OnMouseEnter(EventArgs e) { _hover = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { _hover = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnCheckedChanged(EventArgs e) { Invalidate(); base.OnCheckedChanged(e); }
        protected override void OnEnabledChanged(EventArgs e) { Invalidate(); base.OnEnabledChanged(e); }
        protected override void OnGotFocus(EventArgs e) { Invalidate(); base.OnGotFocus(e); }
        protected override void OnLostFocus(EventArgs e) { Invalidate(); base.OnLostFocus(e); }

        protected override void OnPaint(PaintEventArgs pevent)
        {
            Graphics g = pevent.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.Clear(Parent != null ? Parent.BackColor : InstallerTheme.Background);
            int boxSize = 18;
            int x = 1;
            int y = (Height - boxSize) / 2;
            RectangleF box = new RectangleF(x, y, boxSize, boxSize);
            using (GraphicsPath path = InstallerTheme.RoundRect(box, 5f))
            {
                Color bg = Checked ? (_hover && Enabled ? ControlPaint.Light(BoxAccent) : BoxAccent) : Color.FromArgb(12, 21, 33);
                Color border = Checked ? BoxAccent : (_hover && Enabled ? InstallerTheme.GoldDeep : Color.FromArgb(62, 82, 106));
                if (!Enabled) { bg = Checked ? Color.FromArgb(78, 86, 96) : Color.FromArgb(15, 22, 31); border = Color.FromArgb(43, 55, 70); }
                using (SolidBrush b = new SolidBrush(bg)) g.FillPath(b, path);
                using (Pen p = new Pen(border, 1.2f)) g.DrawPath(p, path);
            }
            if (Checked)
            {
                using (Pen tick = new Pen(Enabled ? Color.FromArgb(22, 27, 34) : Color.FromArgb(150, 155, 160), 2.3f))
                {
                    tick.StartCap = LineCap.Round;
                    tick.EndCap = LineCap.Round;
                    tick.LineJoin = LineJoin.Round;
                    g.DrawLines(tick, new PointF[] {
                        new PointF(x + 4.2f, y + 9.3f),
                        new PointF(x + 7.9f, y + 12.8f),
                        new PointF(x + 14.0f, y + 5.5f)
                    });
                }
            }
            Color text = Enabled ? InstallerTheme.TextSoft : InstallerTheme.TextMuted;
            if (_hover && Enabled) text = InstallerTheme.TextMain;
            Rectangle textRect = new Rectangle(x + boxSize + 9, 0, Width - (x + boxSize + 9), Height);
            TextRenderer.DrawText(g, Text, Font, textRect, text,
                TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPadding);
            if (Focused && ShowFocusCues)
            {
                Rectangle fr = new Rectangle(textRect.X, (Height - Font.Height) / 2 - 2, Math.Min(textRect.Width, TextRenderer.MeasureText(Text, Font).Width), Font.Height + 4);
                ControlPaint.DrawFocusRectangle(g, fr, text, Parent != null ? Parent.BackColor : InstallerTheme.Background);
            }
        }
    }

    internal sealed class GoldProgressBar : Control
    {
        private double _value;
        public double Value
        {
            get { return _value; }
            set { _value = Math.Max(0.0, Math.Min(1.0, value)); Invalidate(); }
        }

        public GoldProgressBar()
        {
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
            Height = 14;
            TabStop = false;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.Clear(Parent != null ? Parent.BackColor : InstallerTheme.Card);
            RectangleF track = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            float radius = track.Height / 2f;
            using (GraphicsPath tp = InstallerTheme.RoundRect(track, radius))
            {
                using (SolidBrush b = new SolidBrush(Color.FromArgb(24, 38, 56))) g.FillPath(b, tp);
                using (Pen p = new Pen(Color.FromArgb(43, 61, 83), 1f)) g.DrawPath(p, tp);
                if (_value > 0.001)
                {
                    float w = (float)((Width - 1.5f) * _value);
                    w = Math.Max(w, Height);
                    RectangleF fill = new RectangleF(0.5f, 0.5f, Math.Min(Width - 1.5f, w), Height - 1.5f);
                    using (GraphicsPath fp = InstallerTheme.RoundRect(fill, radius))
                    using (LinearGradientBrush lb = new LinearGradientBrush(new RectangleF(0, 0, Width, Height + 1), Color.FromArgb(218, 168, 88), Color.FromArgb(255, 222, 154), LinearGradientMode.Horizontal))
                    {
                        g.FillPath(lb, fp);
                    }
                }
            }
        }
    }

    internal sealed class SuccessMark : Control
    {
        public SuccessMark()
        {
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
            BackColor = Color.Transparent;
            TabStop = false;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.Clear(Parent != null ? Parent.BackColor : InstallerTheme.Background);
            RectangleF circle = new RectangleF(2, 2, Width - 4, Height - 4);
            using (LinearGradientBrush b = new LinearGradientBrush(circle, Color.FromArgb(73, 191, 162), Color.FromArgb(39, 112, 100), 45f))
                g.FillEllipse(b, circle);
            using (Pen p = new Pen(Color.FromArgb(145, 240, 215), 1.3f)) g.DrawEllipse(p, circle);
            using (Pen tick = new Pen(Color.FromArgb(246, 255, 251), 4.0f))
            {
                tick.StartCap = LineCap.Round;
                tick.EndCap = LineCap.Round;
                tick.LineJoin = LineJoin.Round;
                g.DrawLines(tick, new PointF[] {
                    new PointF(Width * 0.27f, Height * 0.52f),
                    new PointF(Width * 0.44f, Height * 0.68f),
                    new PointF(Width * 0.74f, Height * 0.35f)
                });
            }
        }
    }

    internal sealed class HeroPanel : Panel
    {
        public HeroPanel()
        {
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
            BackColor = InstallerTheme.HeroTop;
        }

        protected override void OnPaintBackground(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            using (LinearGradientBrush bg = new LinearGradientBrush(new Rectangle(0, 0, Width + 1, Height + 1), InstallerTheme.HeroTop, InstallerTheme.HeroBottom, 12f))
                g.FillRectangle(bg, ClientRectangle);
            Random rnd = new Random(48026);
            for (int i = 0; i < 72; i++)
            {
                int x = rnd.Next(0, Width + 1);
                int y = rnd.Next(0, Height + 1);
                int alpha = rnd.Next(14, 76);
                float size = rnd.Next(1, 3) == 1 ? 1.2f : 2.1f;
                using (SolidBrush sb = new SolidBrush(Color.FromArgb(alpha, 222, 235, 250))) g.FillEllipse(sb, x, y, size, size);
            }
            // 星轨与行星
            using (Pen orbit = new Pen(Color.FromArgb(36, 208, 183, 132), 1.2f)) g.DrawEllipse(orbit, Width - 268, -82, 234, 180);
            using (Pen orbit2 = new Pen(Color.FromArgb(24, 152, 200, 225), 1.1f)) g.DrawEllipse(orbit2, Width - 328, -28, 350, 225);
            using (Pen orbit3 = new Pen(Color.FromArgb(20, 230, 212, 180), 1.0f)) g.DrawEllipse(orbit3, Width - 208, -118, 150, 128);
            RectangleF planet = new RectangleF(Width - 166, 30, 78, 78);
            using (GraphicsPath cp = new GraphicsPath())
            {
                cp.AddEllipse(planet);
                using (PathGradientBrush pb = new PathGradientBrush(cp))
                {
                    pb.CenterColor = Color.FromArgb(255, 225, 166);
                    pb.SurroundColors = new Color[] { Color.FromArgb(15, 35, 52) };
                    g.FillPath(pb, cp);
                }
            }
            using (Pen ring = new Pen(Color.FromArgb(178, 240, 207, 143), 1.4f))
                g.DrawArc(ring, Width - 222, 52, 188, 36, 0, 360);
            using (Pen ringFront = new Pen(Color.FromArgb(115, 255, 229, 176), 1.7f))
                g.DrawArc(ringFront, Width - 222, 52, 188, 36, 12, 168);
            // 行星上的四芒星
            float cx = planet.X + planet.Width / 2f;
            float cy = planet.Y + planet.Height / 2f;
            PointF[] star = new PointF[] {
                new PointF(cx, cy - 13), new PointF(cx + 3.6f, cy - 3.6f), new PointF(cx + 13, cy),
                new PointF(cx + 3.6f, cy + 3.6f), new PointF(cx, cy + 13), new PointF(cx - 3.6f, cy + 3.6f),
                new PointF(cx - 13, cy), new PointF(cx - 3.6f, cy - 3.6f)
            };
            using (SolidBrush sb = new SolidBrush(Color.FromArgb(255, 248, 224))) g.FillPolygon(sb, star);
            using (Pen line = new Pen(Color.FromArgb(42, 50, 74, 98), 1f)) g.DrawLine(line, 0, Height - 1, Width, Height - 1);
        }
    }

    internal sealed class CardPanel : Panel
    {
        public CardPanel()
        {
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
            BackColor = InstallerTheme.Card;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            using (Pen pen = new Pen(InstallerTheme.Border, 1f))
                e.Graphics.DrawRectangle(pen, 0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
        }
    }

    internal sealed class NoticeDialog : Form
    {
        public NoticeDialog(string title, string text)
        {
            Text = title;
            StartPosition = FormStartPosition.CenterParent;
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            MinimizeBox = false;
            ShowInTaskbar = false;
            ClientSize = new Size(760, 560);
            BackColor = InstallerTheme.Background;
            ForeColor = InstallerTheme.TextMain;
            Font = InstallerTheme.Font(9.5f, FontStyle.Regular);
            Padding = new Padding(20);

            Label head = new Label();
            head.Text = title;
            head.Font = InstallerTheme.Font(15f, FontStyle.Bold);
            head.ForeColor = InstallerTheme.TextMain;
            head.AutoSize = false;
            head.SetBounds(22, 16, 716, 34);
            Controls.Add(head);

            TextBox box = new TextBox();
            box.Multiline = true;
            box.ReadOnly = true;
            box.ScrollBars = ScrollBars.Vertical;
            box.BorderStyle = BorderStyle.FixedSingle;
            box.BackColor = Color.FromArgb(12, 21, 33);
            box.ForeColor = InstallerTheme.TextSoft;
            box.Font = InstallerTheme.Font(9.5f, FontStyle.Regular);
            box.Text = text.Replace("\n", "\r\n");
            box.SetBounds(22, 60, 716, 430);
            box.TabStop = false;
            Controls.Add(box);

            GoldButton close = new GoldButton();
            close.Text = "关闭";
            close.Filled = true;
            close.SetBounds(626, 506, 112, 38);
            close.Click += delegate { Close(); };
            Controls.Add(close);
        }
    }
}
