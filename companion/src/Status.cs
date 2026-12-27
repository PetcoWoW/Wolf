// Wolf prices (1.2): how things stand, in one line and one colour - the same in the tray's menu, its hover, the dot on
// its wolf, and the status window. Green: all good. Gold: something new is in, /reload in game. Red: it needs you.
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;

namespace WolfPrices
{
    enum Level { Good, Reload, Problem, Busy }

    static class Status
    {
        // (1.6) prices this old (Blizzard's time) while the check worked: no newer ones are out - Wolf's price robot is
        // late, nothing on this PC is wrong (Jay, Dec 26: prices 5 hours behind and a red "offline")
        const long LateAfter = 150 * 60;
        public static bool Late(CheckResult r)
        {
            return r != null && r.Ok && r.Ready > 0 && Fmt.Now() - r.Ready > LateAfter;
        }

        // the line (short: the tray's hover takes 63 letters)
        public static Level Of(Found f, CheckResult r, out string line)
        {
            if (f == null) { line = "can't find Wolf: click to fix"; return Level.Problem; }
            if (r == null) { line = "checking..."; return Level.Busy; }
            if (!r.Ok) { line = "couldn't check: tries again in a minute"; return Level.Problem; }
            if (r.Updated != null) { line = "new Wolf is in: /reload in game"; return Level.Reload; }
            if (r.InGame > 0 && r.InGame < r.Ready && !r.Live) { line = "new prices are in: /reload in game"; return Level.Reload; }
            if (r.Pending != null) { line = "all good (new Wolf when the game closes)"; return Level.Good; }
            line = Late(r) ? "prices of " + Fmt.Time(r.Ready) + ": none newer out yet" : "all good: prices of " + Fmt.Time(r.Ready);
            return Level.Good;
        }

        // (1.3) the menu's two lines: your Wolf, your prices - each what it is and, when there's something to do,
        // the one thing
        public static void Lines(Found f, CheckResult r, out string wolf, out Level wl, out string prices, out Level pl)
        {
            if (f == null) { wolf = "Wolf: can't find it (Details to fix)"; wl = Level.Problem; prices = "Prices: -"; pl = Level.Problem; return; }
            var v = AddonUpdate.InstalledWolf(f);
            var m = v == null ? null : System.Text.RegularExpressions.Regex.Match(v, @"^\d+\.(\d+)");
            var name = m != null && m.Success ? "Update " + m.Groups[1].Value : (v ?? "?");
            if (r == null) { wolf = "Wolf: " + name; wl = Level.Busy; prices = "Prices: checking..."; pl = Level.Busy; return; }
            if (r.Pending != null) { wolf = "Wolf: a new one goes in when you close the game"; wl = Level.Good; }
            else if (r.Updated != null) { wolf = "Wolf: " + name + " is in - /reload in game"; wl = Level.Reload; }
            else if (AddonUpdate.Last.Error != null) { wolf = "Wolf: " + name + " (couldn't update, tries again)"; wl = Level.Problem; }
            else { wolf = "Wolf: " + name + ", the newest"; wl = Level.Good; }
            if (!r.Ok) { prices = "Prices: couldn't check - tries again in a minute"; pl = Level.Problem; }
            else if (r.Live) { prices = "Prices: " + Fmt.Time(r.Ready) + (Late(r) ? " - none newer out yet" : ", Wolf loads them by itself"); pl = Level.Good; }
            else if (r.InGame > 0 && r.InGame < r.Ready) { prices = "Prices: " + Fmt.Time(r.Ready) + " are in - /reload in game"; pl = Level.Reload; }
            else if (Late(r)) { prices = "Prices: " + Fmt.Time(r.Ready) + ", in game - none newer out yet"; pl = Level.Good; }
            else { prices = "Prices: " + Fmt.Time(r.Ready) + ", in game"; pl = Level.Good; }
        }

        // an error's first line, short enough for the window
        static string Short(string e)
        {
            var t = (e ?? "").Split('\n')[0].Trim();
            return t.Length > 90 ? t.Substring(0, 87) + "..." : t;
        }

        public static Color ColorOf(Level l)
        {
            return l == Level.Good ? Theme.Good : l == Level.Reload ? Theme.Gold : l == Level.Problem ? Theme.Bad : Theme.Muted;
        }

        // the wolf with a dot of the level's colour in its corner
        static readonly Icon[] icons = new Icon[4];
        public static Icon IconOf(Level l, int size)
        {
            int i = (int)l;
            if (icons[i] != null) return icons[i];
            using (var baseIcon = Theme.AppIcon(size))
            using (var bmp = new Bitmap(size, size))
            {
                using (var g = Graphics.FromImage(bmp))
                {
                    g.SmoothingMode = SmoothingMode.AntiAlias;
                    g.DrawIcon(baseIcon, new Rectangle(0, 0, size, size));
                    if (l != Level.Busy)
                    {
                        float d = size * 0.46f;
                        var r = new RectangleF(size - d - 0.5f, size - d - 0.5f, d, d);
                        using (var edge = new SolidBrush(Color.FromArgb(20, 16, 12))) g.FillEllipse(edge, RectangleF.Inflate(r, 1.2f, 1.2f));
                        using (var b = new SolidBrush(ColorOf(l))) g.FillEllipse(b, r);
                    }
                }
                var h = bmp.GetHicon();
                using (var tmp = Icon.FromHandle(h)) icons[i] = (Icon)tmp.Clone();
                DestroyIcon(h);
            }
            return icons[i];
        }
        [DllImport("user32.dll")] static extern bool DestroyIcon(IntPtr h);

        // the status window's page: the line, three ticks, and one button
        public static Page PageOf(Found f, CheckResult r, long checkedAt, bool busy, Action update, Action pick, Action close)
        {
            string line;
            var lvl = busy ? Level.Busy : Of(f, r, out line);
            var p = new Page { Title = App.Name, Subtitle = "version " + App.Version + " - it checks by itself every 15 minutes" };
            if (busy) p.Body = "Checking for new prices and a new Wolf...";
            else if (f == null) p.Body = "It can't find the Wolf addon. Pick your World of Warcraft folder (the one with _forever_ in it).";
            else if (!r.Ok) p.Body = "It couldn't check just now" + (string.IsNullOrEmpty(r.Error) ? "" : " (" + Short(r.Error) + ")") + ". It tries again in a minute, and as soon as your PC wakes up or comes back online.";
            else if (lvl == Level.Reload) p.Body = "Something new is in your addon. In game, type /reload to load it.";
            else if (Late(r)) p.Body = "It's working, but no newer prices are out yet: Wolf's price robot is running late. They come in by themselves when it catches up.";
            else p.Body = "All good: it's working. Nothing to do.";

            if (f == null)
                p.Rows.Add(new Row { Ok = false, Label = "Wolf addon", Detail = "not found", Link = new Button_ { Text = "Pick folder...", Click = pick } });
            else if (r != null)
            {
                p.Rows.Add(new Row { Ok = r.Ok, Label = "Prices", Detail = r.Ok ? "Blizzard's of " + Fmt.Time(r.Ready) + ", in your addon" : "couldn't check" });
                var wolf = AddonUpdate.InstalledWolf(f);
                if (wolf != null) wolf = System.Text.RegularExpressions.Regex.Replace(wolf, @"^(\d+\.\d+)\..*$", "$1"); // 0.64, not its build stamp
                var err = AddonUpdate.Last.Error;
                p.Rows.Add(new Row
                {
                    Ok = err == null,
                    Label = "Wolf",
                    Detail = r.Pending != null ? "a new one goes in when you close the game"
                        : err != null ? "couldn't update (it tries again)" : "version " + (wolf ?? "?") + ", kept up to date",
                });
                bool seen = r.InGame > 0, current = (r.InGame >= r.Ready || r.Live) && r.Updated == null;
                p.Rows.Add(new Row { Ok = !seen || current, Label = "In game",
                    Detail = !seen ? "log in once and it shows here" : current ? (r.Live ? "new prices load by themselves" : "up to date") : "/reload loads the new ones" });
                p.Rows.Add(new Row { Ok = true, Label = "Folder", Detail = f.Dir, Link = new Button_ { Text = "Change", Click = pick } });
            }
            if (checkedAt > 0 && !busy) p.Footer = "Last checked " + Fmt.Time(checkedAt) + ".";
            p.Buttons.Add(new Button_ { Text = "Close", Click = close });
            p.Buttons.Add(new Button_ { Text = busy ? "Checking..." : "Update now", Primary = true, Enabled = !busy && f != null, Click = update });
            return p;
        }
    }
}
