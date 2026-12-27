// node tools/health/check.test.mjs
import assert from "node:assert/strict";
import { evaluate, decide, shape, expiry, LIMITS } from "./check.mjs";

const now = Date.parse("2026-12-26T23:00:00Z");
const at = (min) => new Date(now - min * 60e3).toISOString();
const ok = {
  robotGood: at(20), timerRing: at(10), denOn: true, denUploaded: at(50), warnings: { "the web's learner failed": 1 },
  jobs: [{ name: "news", last: "success", at: at(600) }],
  branches: [{ name: "history", say: "history", hours: 3, at: at(30) }],
  tokens: [{ name: "robot", where: "x", expires: new Date(now + 60 * 86400e3).toISOString() }],
};
const state = (rows) => Object.fromEntries(rows.map((r) => [r.check, r.state]));

// all well: green, no email
let rows = evaluate(ok, now);
assert.ok(rows.every((r) => r.state === "green"), JSON.stringify(rows));
assert.equal(decide(rows, null, now).email, false);

// the timer stopped 2 hours ago, the robot 4: both red, an email
rows = evaluate({ ...ok, timerRing: at(120), robotGood: at(240) }, now);
let s = state(rows);
assert.equal(s.timer, "red"); assert.equal(s.prices, "red");
let d = decide(rows, { red: [], email: 0 }, now);
assert.equal(d.email, true); assert.deepEqual(d.fresh, ["prices", "timer"]);
// the next run, still the same: no second email...
let d2 = decide(rows, d.next, now + 3 * 3600e3);
assert.equal(d2.email, false);
// ...until a day has gone by
assert.equal(decide(rows, d.next, now + LIMITS.quiet + 1).email, true);
// a new red (the ledger stopped) is news at once
rows = evaluate({ ...ok, timerRing: at(120), robotGood: at(240), branches: [{ name: "ledger", say: "l", hours: 36, at: at(40 * 60) }] }, now);
assert.deepEqual(decide(rows, d.next, now + 3600e3).fresh, ["ledger"]);

// the Den: amber after 3 hours, red after 12; off: not checked
assert.equal(state(evaluate({ ...ok, denUploaded: at(4 * 60) }, now)).den, "amber");
assert.equal(state(evaluate({ ...ok, denUploaded: at(13 * 60) }, now)).den, "red");
assert.equal(state(evaluate({ ...ok, denOn: false, denUploaded: null }, now)).den, undefined);

// a step failing in 3 runs today: red, with its words
rows = evaluate({ ...ok, warnings: { "the item names didn't load: tomorrow again": 5 } }, now);
assert.ok(rows.some((r) => r.check === "steps" && r.state === "red" && /5 robot runs/.test(r.say)));
assert.equal(shape("Wolf's Den upload failed (HTTP 502)"), "Wolf's Den upload failed (HTTP #)");

// tokens: amber at 14 days, red at 3, expired red; no date: amber, never red
const tok = (days) => state(evaluate({ ...ok, tokens: [{ name: "t", where: "x", expires: days == null ? null : new Date(now + days * 86400e3).toISOString() }] }, now)).t;
assert.equal(tok(30), "green"); assert.equal(tok(10), "amber"); assert.equal(tok(2), "red"); assert.equal(tok(-1), "red");
assert.equal(tok(null), "amber");
assert.equal(state(evaluate({ ...ok, tokens: [{ name: "t", where: "x", expires: "never" }] }, now)).t, "green");

// a workflow whose last run failed: red
assert.equal(state(evaluate({ ...ok, jobs: [{ name: "news", last: "failure", at: at(60) }] }, now)).news, "red");
// GitHub's expiry header, both ways it's written
assert.equal(expiry("2027-03-26 07:00:00 UTC"), "2027-03-26T07:00:00.000Z");
assert.equal(expiry("2027-03-26 00:00:00 -0700"), "2027-03-26T07:00:00.000Z");
console.log("health check: all good");
