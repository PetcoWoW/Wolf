// Wolf prices: the hour's prices without a /reload (1.7, with Wolf 185). The game reads an add-on's files at login and
// /reload only - but one that loads on demand is read when it's loaded, once a session. So beside Wolf there are 24 of
// those, WolfHour_01 to WolfHour_24, all holding the newest hour (a ~450 KB file the price robot makes); while you play,
// Wolf loads the next one it hasn't yet. The game only sees new folders at its next start; until then nothing changes.
// How many: Wolf's own TOC says ("## X-WolfHours: 24"); a Wolf that doesn't know of them gets none.
using System;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;

namespace WolfPrices
{
    static class Hours
    {
        const string Prefix = "WolfHour_";
        const string HomeUrl = "https://github.com/" + App.Repo + "/releases/download/";

        // (the tests: a folder with hour.json and Hour.lua in place of the robot's; "--check" only)
        public static string TestDir;

        static string AddOns(Found f) { return Path.GetFullPath(Path.Combine(f.Addon, "..")); }
        static string Name(int i) { return Prefix + i.ToString("00"); }
        static string TocOf(Found f, int i) { return Path.Combine(AddOns(f), Name(i), Name(i) + ".toc"); }
        static string FileOf(Found f, int i) { return Path.Combine(AddOns(f), Name(i), "Prices.lua"); }

        public static int Count(Found f)
        {
            int n;
            return f != null && int.TryParse(AddonUpdate.TocField(Path.Combine(f.Addon, "WolfOfBootyBay.toc"), "X-WolfHours"), out n) ? Math.Max(0, Math.Min(48, n)) : 0;
        }

        // when the hour in a file was built (its first line, "-- Wolf hour 1798395454"); 0: none, or not one
        public static long BuiltIn(string file)
        {
            try
            {
                if (!File.Exists(file)) return 0;
                using (var rd = new StreamReader(file, Encoding.UTF8))
                {
                    var m = Regex.Match(rd.ReadLine() ?? "", @"^-- Wolf hour (\d+)$");
                    return m.Success ? long.Parse(m.Groups[1].Value) : 0;
                }
            }
            catch { return 0; }
        }

        static string Toc(string iface, int i)
        {
            return "## Interface: " + iface + "\n## Title: |cfff0b90bWolf|r: the hour's prices (" + i + ")\n" +
                "## Notes: Put here by the Wolf prices companion: the newest auction prices, loaded by Wolf while you play so you don't have to /reload. Leave them on.\n" +
                "## Group: " + Name(1) + "\n## Version: 1\n## Author: PetcoWoW\n## X-License: All Rights Reserved\n## LoadOnDemand: 1\n" +
                "## IconTexture: Interface\\AddOns\\WolfOfBootyBay\\media\\logo\n## Category: Auction/Economy\n\nPrices.lua\n";
        }

        static void Write(string to, string text)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(to));
            var tmp = to + ".new";
            Writable(tmp);
            File.WriteAllText(tmp, text, new UTF8Encoding(false));
            Swap(tmp, to);
        }

        // (a file marked read-only - a folder copied from a backup - kept its old hour for ever: Windows' own test found it)
        static void Writable(string file)
        {
            try
            {
                if (File.Exists(file) && (File.GetAttributes(file) & FileAttributes.ReadOnly) != 0) File.SetAttributes(file, FileAttributes.Normal);
            }
            catch { }
        }

        // whole or not at all; a file the game (or a virus scanner) has open right now: a moment later, three times
        static void Swap(string tmp, string to)
        {
            for (int k = 0; ; k++)
            {
                try
                {
                    Writable(to);
                    if (File.Exists(to)) File.Replace(tmp, to, null);
                    else File.Move(tmp, to);
                    return;
                }
                catch (Exception e)
                {
                    if (k >= 2 || !(e is IOException || e is UnauthorizedAccessException))
                    {
                        try { File.Delete(tmp); } catch { }
                        throw;
                    }
                    System.Threading.Thread.Sleep(300);
                }
            }
        }

        // the folders there, each with the newest hour; how many were written (its trouble never stops the price check)
        public static int Run(Found f, string info, out string error)
        {
            error = null;
            int wrote = 0;
            string got = null;
            try
            {
                int n = Count(f);
                if (n == 0) return 0;
                var iface = AddonUpdate.TocField(Path.Combine(f.Addon, "WolfOfBootyBay.toc"), "Interface");
                if (string.IsNullOrEmpty(iface)) return 0;
                for (int i = 1; i <= n; i++)
                {
                    var toc = Toc(iface, i);
                    if (!File.Exists(TocOf(f, i)) || File.ReadAllText(TocOf(f, i), Encoding.UTF8) != toc) Write(TocOf(f, i), toc);
                    if (!File.Exists(FileOf(f, i))) Write(FileOf(f, i), "WolfHour = nil\n");
                }
                if (TestDir != null) info = File.ReadAllText(Path.Combine(TestDir, "hour.json"));
                long want = Prices.JsonNumber(info, "hourBuilt");
                var sha = (Prices.JsonString(info, "hourSha256") ?? "").ToLowerInvariant();
                var url = Prices.JsonString(info, "hourUrl") ?? "";
                if (want <= 0 || sha.Length != 64 || !url.StartsWith(HomeUrl, StringComparison.Ordinal)) return 0;
                var behind = Enumerable.Range(1, n).Where(i => BuiltIn(FileOf(f, i)) < want).ToList();
                if (behind.Count == 0) return 0;
                got = Path.Combine(Path.GetTempPath(), "WolfPrices-hour-" + Guid.NewGuid().ToString("N") + ".lua");
                if (TestDir != null) File.Copy(Path.Combine(TestDir, "Hour.lua"), got, true);
                else Prices.Download(url, got, 120);
                string have;
                using (var s = File.OpenRead(got))
                using (var h = SHA256.Create())
                    have = BitConverter.ToString(h.ComputeHash(s)).Replace("-", "").ToLowerInvariant();
                if (have != sha || BuiltIn(got) != want) throw new Exception("the hour's prices didn't match their fingerprint (kept the ones there)");
                foreach (var i in behind)
                {
                    try
                    {
                        var tmp = FileOf(f, i) + ".new";
                        Writable(tmp);
                        File.Copy(got, tmp, true);
                        Swap(tmp, FileOf(f, i));
                        wrote++;
                    }
                    catch (Exception e) { error = Name(i) + ": " + e.Message; } // (the others go on; this one at the next check)
                }
                Log.Write("the hour's prices in " + wrote + " of " + n + " folders" + (error != null ? " (" + error + ")" : ""));
            }
            catch (Exception e)
            {
                error = e.Message;
                Log.Write("the hour's prices: " + e.Message);
            }
            finally
            {
                if (got != null) try { File.Delete(got); } catch { }
            }
            return wrote;
        }

        // the game running now knows the folders: it started after they were made (not running: it will)
        public static bool Live(Found f)
        {
            try
            {
                int n = Count(f);
                if (n == 0 || !File.Exists(TocOf(f, n))) return false;
                var started = AddonUpdate.GameStartedAt(f);
                if (!started.HasValue) return true;
                return new DirectoryInfo(Path.GetDirectoryName(TocOf(f, n))).CreationTimeUtc < started.Value;
            }
            catch { return false; }
        }

        // uninstalling: ours only, by name and by what's in them
        public static void Remove(Found f)
        {
            if (f == null) return;
            for (int i = 1; i <= 48; i++)
            {
                try
                {
                    var dir = Path.Combine(AddOns(f), Name(i));
                    if (!Directory.Exists(dir) || !File.Exists(TocOf(f, i))) continue;
                    foreach (var file in Directory.GetFiles(dir)) Writable(file);
                    Directory.Delete(dir, true);
                }
                catch (Exception e) { Log.Write("removing " + Name(i) + ": " + e.Message); }
            }
        }
    }
}
