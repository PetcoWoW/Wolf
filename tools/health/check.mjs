// Wolf's health check (Dec 26, 2026, Jay: the ledger was broken for two weeks and nobody knew; the outside timer's
// token expired and the morning's prices were 5 hours old). Every background job Wolf runs on, looked at in one place:
//   prices     the newest prices players can get (the latest release: a held build isn't one)   red over 3 hours
//   timer      the outside timer's last ring (doorbell.yml, rung by a person's token, not the robot's)   red over 1 hour
//   den        the last "Uploaded Wolf's Den" in the robot's runs (hourly)          red over 12 hours, amber over 3
//   steps      the robot's warnings in the last day (a step that keeps failing quietly)   red at 3 runs or more
//   jobs       Wolf's other workflows (companion, news, recipes, sources, release tests): the last run failed    red
//   branches   WolfRobot's branches by their newest commit (feed-history, lab-ledger, ...; tools/health/jobs.json)
//   tokens     the robot's data token (GitHub says its expiry) and the ones Jay dates in tools/health/jobs.json:
//              amber at 14 days left, red at 3
// Prints a table to the run's summary. Exits 1 (a failed run is an email to Jay) when something is red, but only when
// it's news: a check turned red that wasn't last run, or a day has gone by since the last email - not every run while
// it stays broken (HEALTH_STATE: the file the workflow keeps between runs).
// Env: GH_TOKEN (this repo's token: actions read), ROBOT_DATA_TOKEN (Contents read on WolfRobot), GITHUB_REPOSITORY,
// GITHUB_STEP_SUMMARY, GITHUB_RUN_ID. Nothing secret is printed.
import fs from "node:fs";

const HOUR = 3600e3, DAY = 24 * HOUR;
export const LIMITS = { prices: 3 * HOUR, timer: HOUR, denAmber: 3 * HOUR, denRed: 12 * HOUR, steps: 3,
  tokenAmber: 14 * DAY, tokenRed: 3 * DAY, quiet: 20 * HOUR };
const BOT = "github-actions[bot]";

const ago = (ms) => {
  if (ms == null) return "never";
  const m = Math.round(ms / 60e3);
  return m < 90 ? `${m} min ago` : m < 48 * 60 ? `${Math.round(m / 60)} h ago` : `${Math.round(m / 1440)} days ago`;
};
const left = (ms) => (ms < 0 ? `expired ${ago(-ms)}` : `${Math.floor(ms / DAY)} days left`);

// GitHub's token expiry header ("2027-03-26 07:00:00 UTC", or with an offset: "2027-03-26 00:00:00 -0700") -> ISO
export function expiry(h) {
  const m = String(h).trim().match(/^(\d{4}-\d\d-\d\d)[ T](\d\d:\d\d:\d\d)\s*(UTC|Z|[+-]\d\d:?\d\d)?$/);
  if (!m) return Number.isNaN(Date.parse(h)) ? null : new Date(h).toISOString();
  let z = m[3] || "Z";
  if (z === "UTC") z = "Z";
  else if (/^[+-]\d{4}$/.test(z)) z = z.slice(0, 3) + ":" + z.slice(3);
  return new Date(`${m[1]}T${m[2]}${z}`).toISOString();
}

// A warning's message without its numbers, so the same failure in many runs counts as one
export const shape = (m) => String(m || "").replace(/\d+/g, "#").replace(/\s+/g, " ").trim().slice(0, 120);

// facts -> rows: [{ check, state: "green"|"amber"|"red", say }]. Pure, for the tests.
export function evaluate(f, now = Date.now()) {
  const rows = [];
  const add = (check, state, say) => rows.push({ check, state, say });
  const age = (t) => (t ? now - Date.parse(t) : null);

  const p = age(f.robotGood);
  add("prices", p == null || p > LIMITS.prices ? "red" : "green", `the newest prices went out ${ago(p)}`);

  const t = age(f.timerRing);
  add("timer", t == null || t > LIMITS.timer ? "red" : "green",
    t == null || t > LIMITS.timer
      ? `the outside timer last rang ${ago(t)}: GitHub's clock and the fallback clock carry the prices until it's back (check the timer's job history: its token may have expired, or it was turned off)`
      : `the outside timer rang ${ago(t)}`);

  if (f.denOn) {
    const d = age(f.denUploaded);
    add("den", d == null || d > LIMITS.denRed ? "red" : d > LIMITS.denAmber ? "amber" : "green",
      `Wolf's Den last uploaded to CurseForge ${ago(d)}`);
  }

  const bad = Object.entries(f.warnings || {}).filter(([, n]) => n >= LIMITS.steps).sort((a, b) => b[1] - a[1]);
  if (bad.length) for (const [m, n] of bad) add("steps", "red", `${n} robot runs today: ${m}`);
  else add("steps", "green", `no robot step failing again and again (${Object.keys(f.warnings || {}).length} one-off warnings today)`);

  for (const j of f.jobs || []) {
    if (!j.last) continue;
    add(j.name, j.last === "failure" ? "red" : "green", `last run ${j.last} ${ago(age(j.at))}`);
  }

  for (const b of f.branches || []) {
    const a = age(b.at);
    const lim = b.hours * HOUR;
    add(b.name, a == null || a > lim ? "red" : "green", `${b.say}: newest ${ago(a)}`);
  }

  for (const k of f.tokens || []) {
    if (!k.expires) {
      add(k.name, "amber", `no expiry date on file (${k.where}): tell Claude the date the token list shows`);
      continue;
    }
    if (k.expires === "never") { add(k.name, "green", "never expires (Jay, Dec 27, 2026)"); continue; }
    const l = Date.parse(k.expires) - now;
    if (l > 3650 * DAY) { add(k.name, "green", `never expires, GitHub says (${k.where})`); continue; }
    add(k.name, l < LIMITS.tokenRed ? "red" : l < LIMITS.tokenAmber ? "amber" : "green",
      `${left(l)} (${k.where})`);
  }
  return rows;
}

// red now -> email? When a check turned red that wasn't red last time (news), or a day has gone by since the last
// email while it's still red. state: what the last run kept ({ red: [checks], email: time }); returns the new one
export function decide(rows, state, now = Date.now()) {
  const red = [...new Set(rows.filter((r) => r.state === "red").map((r) => r.check))].sort();
  const was = new Set((state && state.red) || []);
  const fresh = red.filter((c) => !was.has(c));
  const due = !state || !state.email || now - state.email >= LIMITS.quiet;
  const email = red.length > 0 && (fresh.length > 0 || due);
  return { email, fresh, next: { red, email: email ? now : (state && state.email) || 0 } };
}

// ------------------------------------------------------------------------------------------------ the facts, live
const REPO = process.env.GITHUB_REPOSITORY || "PetcoWoW/Wolf";
async function gh(path, token = process.env.GH_TOKEN, head = false) {
  const res = await fetch(`https://api.github.com/${path}`, {
    method: head ? "HEAD" : "GET",
    headers: { Authorization: `Bearer ${token}`, Accept: "application/vnd.github+json", "X-GitHub-Api-Version": "2022-11-28" },
  });
  if (head) return res;
  if (!res.ok) throw new Error(`${path}: HTTP ${res.status}`);
  return res.json();
}
const runs = async (wf, q = "") =>
  (await gh(`repos/${REPO}/actions/workflows/${wf}/runs?per_page=100${q}`)).workflow_runs || [];

async function facts() {
  const cfg = JSON.parse(fs.readFileSync(new URL("./jobs.json", import.meta.url)));
  const f = { jobs: [], branches: [], tokens: [], warnings: {} };
  const now = Date.now();

  const robot = await runs("robot.yml");
  // (Dec 27, 2026) by what's out, not by a run that ended well: one that held its prices ends well too
  f.robotGood = (await gh(`repos/${REPO}/releases/latest`)).published_at;

  const rings = await runs("doorbell.yml", "&event=workflow_dispatch");
  f.timerRing = rings.find((r) => (r.triggering_actor?.login || r.actor?.login) !== BOT)?.created_at;

  // the robot's notices and warnings, run by run, the last day
  f.denOn = (process.env.DEN_UPLOAD || "on") !== "off";
  for (const r of robot.filter((r) => now - Date.parse(r.created_at) < DAY && r.status === "completed")) {
    const jobs = (await gh(`repos/${REPO}/actions/runs/${r.id}/jobs`)).jobs || [];
    const seen = new Set();
    for (const j of jobs) {
      for (const a of await gh(`repos/${REPO}/check-runs/${j.id}/annotations?per_page=50`)) {
        if (/Uploaded Wolf's Den/.test(a.message || "")) {
          if (!f.denUploaded || Date.parse(r.created_at) > Date.parse(f.denUploaded)) f.denUploaded = r.created_at;
        }
        if (a.annotation_level === "warning" || a.annotation_level === "failure") {
          const s = shape(a.message);
          if (/^Process completed with exit code/.test(s)) continue;
          if (!seen.has(s)) { seen.add(s); f.warnings[s] = (f.warnings[s] || 0) + 1; }
        }
      }
    }
  }

  for (const j of cfg.workflows) {
    const r = (await runs(j.file)).find((x) => x.status === "completed" && x.conclusion !== "cancelled" && (!j.event || x.event === j.event) && (!j.branch || x.head_branch === j.branch));
    f.jobs.push({ name: j.name, last: r?.conclusion, at: r?.created_at });
  }

  // WolfRobot's branches, by their newest commit (Contents read: the robot's data token)
  for (const b of cfg.branches) {
    try {
      const c = await gh(`repos/${cfg.robotRepo}/commits/${b.branch}`, process.env.ROBOT_DATA_TOKEN);
      f.branches.push({ name: b.name, say: b.say, hours: b.hours, at: c.commit?.committer?.date });
    } catch (e) {
      f.branches.push({ name: b.name, say: `${b.say} (can't read: ${e.message})`, hours: b.hours, at: null });
    }
  }

  // the robot's data token: GitHub says its expiry on every answer it gives that token
  const res = await gh(`repos/${cfg.robotRepo}`, process.env.ROBOT_DATA_TOKEN, true);
  const exp = res.headers.get("github-authentication-token-expiration");
  f.tokens.push({ name: "token: Wolf robot - data", where: "ROBOT_DATA_TOKEN, read from GitHub",
    expires: exp ? expiry(exp) : (res.ok ? "2100-01-01" : null) });
  for (const k of cfg.tokens) f.tokens.push({ name: `token: ${k.name}`, where: k.where, expires: k.expires });

  return f;
}

async function main() {
  const f = await facts();
  const rows = evaluate(f);
  const dot = { green: "🟢", amber: "🟡", red: "🔴" };
  const lines = ["## Wolf's health", "", "| | Check | Now |", "|---|---|---|",
    ...rows.map((r) => `| ${dot[r.state]} | ${r.check} | ${r.say.replace(/\|/g, "/")} |`)];
  const text = lines.join("\n");
  console.log(text);
  if (process.env.GITHUB_STEP_SUMMARY) fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY, text + "\n");
  for (const r of rows) {
    if (r.state === "red") console.log(`::error title=${r.check}::${r.say}`);
    else if (r.state === "amber") console.log(`::warning title=${r.check}::${r.say}`);
  }
  if (process.env.GITHUB_OUTPUT) {
    fs.appendFileSync(process.env.GITHUB_OUTPUT, `timer_late=${rows.some((r) => r.check === "timer" && r.state === "red")}\n`);
  }
  // what the last run kept (the workflow restores it from its cache): which checks were red, when Jay was last told
  const file = process.env.HEALTH_STATE || "/tmp/health-state.json";
  let state = null;
  try { state = JSON.parse(fs.readFileSync(file, "utf8")); } catch { state = null; }
  const d = decide(rows, state);
  fs.writeFileSync(file, JSON.stringify(d.next));
  if (d.email) {
    console.log(`::error::Red: ${d.fresh.length ? d.fresh.join(", ") + " (new)" : "still " + d.next.red.join(", ")}. This run fails on purpose, so GitHub emails Jay`);
    process.exit(1);
  }
  if (d.next.red.length) console.log("still red, already told today: this run stays green (an email at most once a day while it lasts)");
}

if (import.meta.url === `file://${process.argv[1]}`) main().catch((e) => { console.log(`::error::health check: ${e.message}`); process.exit(1); });
