// The story reader's checks (node tools/news/test.mjs): made-up pages shaped like Wowhead's
import assert from "node:assert/strict";
import { readStory, lines } from "./read.mjs";

const a = (id, name) => `<a href="https://www.wowhead.com/forever/item=${id}/${name.toLowerCase().replace(/ /g, "-")}" class="q2">${name}</a>`;

// a crafting-cost story: reagents decreased -> those reagents down; the crafted item isn't touched
let page = `<div class="news-post-content"><h2>Blacksmithing</h2><ul>
  <li>${a(12360, "Arcanite Reaper")}: Reagent ${a(12359, "Thorium Bar")} amount decreased from 20 to 12.</li>
  <li>${a(12420, "Thorium Shield Spike")}: Reagent ${a(12359, "Thorium Bar")} amount decreased from 8 to 4.</li>
  <li>${a(7969, "Mithril Spurs")}: Reagent ${a(3860, "Mithril Bar")} amount decreased from 4 to 3.</li>
  <li>${a(15993, "Thorium Grenade")}: Reagent ${a(7079, "Globe of Water")} amount decreased from 2 to 1.</li>
</ul><p>Sidebar: ${a(19019, "Thunderfury")} is popular this week.</p></div>`;
let r = readStory(page);
assert.equal(r.lean, "down");
assert.deepEqual(r.items.sort((x, y) => x - y), [3860, 7079, 12359]);
assert.ok(!r.items.includes(12360) && !r.items.includes(19019), "the crafted items and the sidebar aren't leaned");

// a vendor story: "now sold by" -> down
page = `<p>${a(14341, "Rune Thread")} is now sold by Tailoring supply vendors.</p><p>${a(8343, "Heavy Silken Thread")} is now sold by vendors too.</p>`;
r = readStory(page);
assert.equal(r.lean, "down");
assert.deepEqual(r.items.sort((x, y) => x - y), [8343, 14341]);

// drop rates cut -> up
r = readStory(`<li>${a(12808, "Essence of Undeath")} drop rate reduced on Scholomance trash.</li><li>${a(7076, "Essence of Earth")} drop rate reduced.</li>`);
assert.equal(r.lean, "up");

// a reagent added to a recipe -> that reagent up
r = readStory(`<li>${a(13444, "Major Mana Potion")}: Added reagent: ${a(13467, "Icecap")} x1.</li>`);
assert.equal(r.lean, "up");
assert.deepEqual(r.items, [13467]);

// split both ways, or nothing it knows: no lean
r = readStory(`<li>Reagent ${a(1, "A")} amount decreased.</li><li>Reagent ${a(2, "B")} amount increased.</li>`);
assert.equal(r.lean, undefined);
r = readStory(`<p>Raids open at 3 pm. ${a(19019, "Thunderfury")} drops from Ragnaros.</p>`);
assert.equal(r.lean, undefined);

// a long paragraph naming many items says nothing by itself
r = readStory(`<p>${"word ".repeat(60)} ${a(1, "A")} ${a(2, "B")} ${a(3, "C")} ${a(4, "D")} now sold by vendors.</p>`);
assert.equal(r.lean, undefined);

// Wowhead's real form: the story as markup in its page's script
page = `<script>WH.markup.printHtml("[db=classicplus]Costs cut.\\r\\n[ul][li][b][spell=1252344 tempname=\\"Enriched Thorium Breastplate\\"] &nbsp;[\\/b][color=lightblue]Reagent [item=251291] amount decreased from 24 to 16.[\\/color][\\/li][li][b][spell=1 tempname=\\"X\\"][\\/b]Reagent [item=7079] amount decreased from 2 to 1.[\\/li][\\/ul]", "x");</script><a href="/forever/item=19019/thunderfury">Thunderfury</a> now sold by vendors`;
r = readStory(page);
assert.equal(r.lean, "down");
assert.deepEqual(r.items.sort((x, y) => x - y), [7079, 251291]);
assert.ok(!r.items.includes(19019), "only the story, not the page around it");

assert.ok(lines(`<p>x ${a(5, "Five")}</p>`)[0].includes("[[5]]Five"));
console.log("news reader: all checks passed");
