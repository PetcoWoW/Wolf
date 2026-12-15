// What a Wowhead story page holds, raw (node tools/news/peek.mjs <url>): where its items and change lines sit
const url = process.argv[2];
const html = await (await fetch(url, { headers: { "User-Agent": "Wolf news watcher (github.com/PetcoWoW/Wolf)" } })).text();
console.log("length", html.length);
for (const re of [/item=\d+/g, /[Rr]eagent/g, /markup/g, /\[item=/g]) {
  const all = [...html.matchAll(re)];
  console.log(`== ${re}: ${all.length}`);
  for (const m of all.slice(0, 3)) console.log("   ..." + html.slice(Math.max(0, m.index - 160), m.index + 160).replace(/\s+/g, " ") + "...");
}
