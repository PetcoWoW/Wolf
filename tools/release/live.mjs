// Which Wolf players get (Dec 27, 2026, Jay: "yes" to automatic release tests and an undo button). Until now every commit
// on main went out with the next prices, tested or not. Now this repo's "live" branch holds one file, live.json: the
// newest commit that passed the tests (tests.yml). The price robot builds that one; the doorbell compares with it.
//   node tools/release/live.mjs get                 the commit players get
//   node tools/release/live.mjs pass <commit>       it passed the tests: it's the one now
//   node tools/release/live.mjs undo [version]      back to the version before (or the one named)
// After an undo, main still holds the bad version: nothing of that version or older goes live again; the fix is the
// next whole number, as every Wolf is.
//   node tools/release/live.mjs cf                  is this version due on CurseForge? (due=1)
//   node tools/release/live.mjs cf-sent <version>   it went there
// (Dec 27, 2026, Jay: "CurseForge should be an hour out from the Companion") a new version goes to the Companion's
// players at once and to CurseForge an hour later by itself: an undo inside that hour never reaches CurseForge.
// live.json: { commit, version, at, since (when this version first went live), undone, cf (the newest version on
// CurseForge), past: [{ commit, version, at }] }
// Env: GH_TOKEN (contents write for pass and undo), GITHUB_REPOSITORY, DRY=1 (says it, changes nothing).
import fs from "node:fs";

export const KEEP = 15;
export const CF_WAIT = 60 * 60e3;
const num = (v) => Number(String(v || "").replace(/^v/, "").split(".")[1] || 0); // "0.183" -> 183
const at = (now) => new Date(now).toISOString();
const entry = (s) => ({ commit: s.commit, version: s.version, at: s.at });

// a tested commit -> { state, say, moved }
export function pass(state, commit, version, now = Date.now()) {
  if (!state) return { state: { commit, version, at: at(now), since: at(now), undone: null, cf: null, past: [] }, moved: true, say: `Wolf ${version} is the first one here` };
  if (state.commit === commit) return { state, moved: false, say: `Wolf ${version} is live already` };
  if (state.undone && num(version) <= num(state.undone)) {
    return { state, moved: false, say: `Wolf ${state.undone} was undone, so ${version} stays off: the fix needs a higher version` };
  }
  // one per version: a second commit of the same version takes the first one's place
  const past = state.version === version ? state.past : [entry(state), ...state.past.filter((p) => p.version !== state.version)];
  return { state: { commit, version, at: at(now), since: state.version === version ? state.since || state.at : at(now), undone: null, cf: state.cf ?? null,
    past: past.filter((p) => p.version !== version).slice(0, KEEP) }, moved: true,
    say: `Wolf ${version} is live (${state.version} before)` };
}

export function undo(state, to, now = Date.now()) {
  const want = String(to || "").trim().replace(/^v/, "").replace(/^(\d+)$/, "0.$1"); // "182", "v0.182" and "0.182" alike
  const back = want ? state.past.find((p) => p.version === want) : state.past[0];
  if (!back) throw new Error(want ? `no Wolf ${want} to go back to (there's ${state.past.map((p) => p.version).join(", ") || "none"})` : "no earlier Wolf to go back to");
  return { state: { ...entry(back), at: at(now), since: back.at, cf: state.cf ?? null, undone: num(state.version) > num(state.undone) ? state.version : state.undone,
    past: state.past.slice(state.past.indexOf(back) + 1) }, moved: true, say: `back to Wolf ${back.version} (${state.version} undone)` };
}

// due on CurseForge: a version newer than the newest there, live for an hour. Minutes left otherwise (null: nothing to send)
// (no record of what CurseForge has: never sent on a guess)
export function cfDue(state, now = Date.now()) {
  if (!state || !state.cf || state.undone || num(state.version) <= num(state.cf)) return { due: false, left: null };
  const left = Date.parse(state.since || state.at) + CF_WAIT - now;
  return { due: left <= 0, left: Math.max(0, Math.ceil(left / 60e3)) };
}

const REPO = process.env.GITHUB_REPOSITORY || "PetcoWoW/Wolf";
async function gh(path, opt = {}) {
  const res = await fetch(`https://api.github.com/repos/${REPO}/${path}`, { ...opt,
    headers: { Authorization: `Bearer ${process.env.GH_TOKEN}`, Accept: "application/vnd.github+json" } });
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`${path}: HTTP ${res.status} ${(await res.text()).slice(0, 200)}`);
  return res.json();
}
const unpack = (f) => Buffer.from(f.content, "base64").toString("utf8");

async function main() {
  const [what, arg] = process.argv.slice(2);
  const file = await gh("contents/live.json?ref=live");
  const state = file ? JSON.parse(unpack(file)) : null;
  if (what === "get") { console.log(state ? state.commit : ""); return; }
  let r;
  if (what === "cf") {
    const c = cfDue(state);
    console.log(c.due ? `Wolf ${state.version} is due on CurseForge` : c.left == null ? "CurseForge has the newest Wolf" : `Wolf ${state.version} goes to CurseForge in ${c.left} min`);
    if (process.env.GITHUB_OUTPUT) fs.appendFileSync(process.env.GITHUB_OUTPUT, `due=${c.due ? 1 : 0}\n`);
    return;
  }
  if (what === "cf-sent") {
    r = { state: { ...state, cf: arg }, moved: state.cf !== arg, say: `Wolf ${arg} is on CurseForge` };
  } else if (what === "pass") {
    // an older commit's tests ending late never take a newer one's place
    if (state && state.commit !== arg) {
      const c = await gh(`compare/${state.commit}...${arg}`);
      if (!c || c.status !== "ahead") { console.log(`::notice::${arg.slice(0, 7)} isn't newer than the live Wolf (${c?.status}): left alone`); return; }
    }
    const toc = unpack(await gh(`contents/WolfOfBootyBay.toc?ref=${arg}`));
    r = pass(state, arg, toc.match(/^## Version:\s*([\d.]+)/m)[1]);
  } else if (what === "undo") {
    if (!state) throw new Error("no live.json yet");
    // (the undone version is on CurseForge: the one before has to go there too)
    if (process.env.GITHUB_OUTPUT) fs.appendFileSync(process.env.GITHUB_OUTPUT, `oncf=${num(state.cf) >= num(state.version) ? 1 : 0}\n`);
    r = undo(state, arg);
  } else throw new Error("get, pass <commit>, undo [version], cf or cf-sent <version>");
  console.log(`::notice::${process.env.DRY === "1" ? "(a test, nothing changed) " : ""}${r.say}`);
  if (!r.moved || process.env.DRY === "1") return;
  await gh("contents/live.json", { method: "PUT", body: JSON.stringify({ message: r.say, branch: "live", sha: file?.sha,
    content: Buffer.from(JSON.stringify(r.state, null, 2) + "\n").toString("base64") }) });
  if (process.env.GITHUB_OUTPUT) fs.appendFileSync(process.env.GITHUB_OUTPUT, "moved=1\n");
}

if (process.argv[1] && import.meta.url === `file://${fs.realpathSync(process.argv[1])}`) main().catch((e) => { console.log(`::error::${e.message}`); process.exit(1); });
