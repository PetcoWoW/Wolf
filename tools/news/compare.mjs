// The free reader against Claude's Intel (node tools/news/compare.mjs [entries.json]): for each Claude-written entry
// with a Wowhead link, the reader's lean and items on the same page - do they agree? Run on GitHub (it reads Wowhead):
// the news workflow's "compare" input.
import fs from "node:fs";
import { readStory } from "./read.mjs";
const list = JSON.parse(fs.readFileSync(process.argv[2] || new URL("./compare-claude.json", import.meta.url), "utf8"));
let agree = 0, both = 0;
for (const c of list) {
  let r;
  try {
    const res = await fetch(c.url, { headers: { "User-Agent": "Wolf news watcher (github.com/PetcoWoW/Wolf)" } });
    r = readStory(await res.text());
  } catch (e) { console.log(`- ${c.title}: couldn't read (${e.message})`); continue; }
  const ci = new Set(c.items || []), ri = new Set(r.items);
  const shared = [...ri].filter((x) => ci.has(x)).length;
  if (c.lean && r.lean) { both++; if (c.lean === r.lean) agree++; }
  console.log(`- ${c.title}\n    Claude: ${c.lean || "no lean"}, ${ci.size} items | free reader: ${r.lean || "no lean"}, ${ri.size} items | ${shared} items in both`);
}
console.log(`leans compared: ${both}, the same: ${agree}`);
