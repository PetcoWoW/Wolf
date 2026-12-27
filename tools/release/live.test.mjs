// node tools/release/live.test.mjs
import assert from "node:assert/strict";
import { pass, undo } from "./live.mjs";
let s = pass(null, "a182", "0.182").state;
s = pass(s, "a183", "0.183").state;
s = pass(s, "b183", "0.183").state; // the robot's own commit (recipes) of the same version
assert.equal(s.commit, "b183");
assert.deepEqual(s.past.map((p) => p.commit), ["a182"]);
// undo: the version before, not the commit before
let u = undo(s).state;
assert.equal(u.commit, "a182"); assert.equal(u.undone, "0.183"); assert.deepEqual(u.past, []);
// main still has 183: a recipe commit's tests pass, nothing moves
assert.equal(pass(u, "c183", "0.183").moved, false);
// the fix is 184: live, and the undo is over
u = pass(u, "a184", "0.184").state;
assert.equal(u.commit, "a184"); assert.equal(u.undone, null); assert.equal(u.past[0].version, "0.182");
// a named version, written any way; two undos in a row; nothing left
s = pass(pass(s, "a184", "0.184").state, "a185", "0.185").state;
for (const v of ["182", "v0.182", "0.182"]) assert.equal(undo(s, v).state.commit, "a182");
u = undo(undo(s).state).state;
assert.equal(u.version, "0.183"); assert.equal(u.undone, "0.185");
assert.throws(() => undo(s, "150"), /no Wolf 0.150/);
assert.throws(() => undo(pass(null, "x", "0.1").state), /no earlier/);
console.log("live: all good");
