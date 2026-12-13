// (Update 135, Jay: "weird square characters" on Make's filters) a character the game's fonts don't have draws as a
// square. Every string in the addon's files may use: ASCII, Latin-1 (accents, ×, ±), Cyrillic (Russian clients), and
// the few marks already seen drawn in game (· – — • … ‹ ›; Update 137: → and − drew a square, Jay saw it). Anything else (✓ ◆ ▮ ★ ●): use a texture instead
// (UI.TICK, UI.Swatch). node tools/test/glyphs.js <addon folder>
const fs = require('fs'), path = require('path'), lp = require(process.env.LUAPARSE || 'luaparse');
const root = process.argv[2];
const toc = fs.readFileSync(path.join(root, 'WolfOfBootyBay.toc'), 'utf8').split(/\r?\n/)
  .filter(l => l && !l.startsWith('#')).map(l => l.replace(/\\/g, '/'));
const OK = new Set([...'·–—•…‹›']);
const fine = (c) => { const n = c.codePointAt(0); return n < 0x80 || (n >= 0xA0 && n <= 0xFF) || (n >= 0x400 && n <= 0x4FF) || OK.has(c); };
let bad = 0;
for (const f of toc) {
  if (!f.endsWith('.lua')) continue;
  const p = path.join(root, f);
  if (!fs.existsSync(p)) continue;
  const src = fs.readFileSync(p, 'utf8');
  let ast; try { ast = lp.parse(src, { luaVersion: '5.1', locations: true }); } catch (e) { continue; }
  const walk = (n) => {
    if (!n || typeof n !== 'object') return;
    if (Array.isArray(n)) { n.forEach(walk); return; }
    if (n.type === 'StringLiteral') {
      for (const c of n.raw) if (!fine(c)) { bad++; console.log(`${f}:${n.loc.start.line}: "${c}" (U+${c.codePointAt(0).toString(16).toUpperCase()}) - the game's fonts draw a square`); }
      return;
    }
    for (const k in n) if (k !== 'loc' && k !== 'range') walk(n[k]);
  };
  walk(ast);
}
console.log(bad ? `${bad} character(s) the fonts don't have` : 'every character the fonts have');
process.exit(bad ? 1 : 0);
