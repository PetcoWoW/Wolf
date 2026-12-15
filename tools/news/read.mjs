// Wolf's news watcher, the story reader (Dec 15, 2026; Jay: "what's the free option? I don't want to pay"). A Wowhead
// story's own page links every item it names (wowhead.com/forever/item=ID): this reads the page, and from the lines
// that say what changed - "Reagent Thorium Bar amount decreased from 20 to 12", "now sold by a vendor", "drop rate
// reduced" - which items go down or up. Fixed phrases, exact item ids from the links: nothing guessed, no AI, free.
// A line that says nothing this knows gives nothing; a story whose items split both ways gives no lean.
//   import { readStory } from "./read.mjs"; readStory(html) -> { items: [ids], lean: "down"|"up"|undefined, n }

const unescape = (s) => s.replace(/&nbsp;/g, " ").replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
  .replace(/&quot;/g, '"').replace(/&#39;|&apos;|&#8217;/g, "'").replace(/&#(\d+);/g, (_, n) => String.fromCharCode(Number(n)));

// the page as lines of text, each item kept as [[id]]. Wowhead's story is markup inside its page's script
// (WH.markup.printHtml("...[li]Reagent [item=251291] amount decreased from 24 to 16.[/li]...")): read that when it's
// there - the story only, not the comments or the sidebars - else the page's own links.
export function lines(html) {
  const m = html.match(/WH\.markup\.printHtml\("((?:[^"\\]|\\.)*)"/);
  if (m) {
    let body;
    try { body = JSON.parse(`"${m[1]}"`); } catch { body = m[1].replace(/\\(.)/g, "$1"); }
    return unescape(body
      .replace(/\[\/?(li|ul|ol|tr|td|h\d|p|br|table)\b[^\]]*\]/gi, "\n")
      .replace(/\[(?!item=)[^\]]*\]/gi, " ")
      .replace(/\[item=(\d+)[^\]]*\]/gi, " [[$1]] ")
      .replace(/<[^>]+>/g, " "))
      .split(/\r?\n/).map((l) => l.replace(/\s+/g, " ").trim()).filter((l) => l.length > 0);
  }
  return unescape(html
    .replace(/<(script|style|noscript)[\s\S]*?<\/\1>/gi, " ")
    .replace(/<a\b[^>]*href="[^"]*?\/item=(\d+)[^"]*"[^>]*>([\s\S]*?)<\/a>/gi, (_, id, t) => ` [[${id}]]${t.replace(/<[^>]+>/g, "")} `)
    .replace(/<(br|\/p|\/li|li|\/h\d|\/div|\/tr|\/td)\b[^>]*>/gi, "\n")
    .replace(/<[^>]+>/g, " "))
    .split("\n").map((l) => l.replace(/\s+/g, " ").trim()).filter((l) => l.length > 0);
}

// a reagent's own change: "Reagent [[id]]Thorium Bar amount decreased from 20 to 12", "Removed reagent: [[id]]..."
const REAGENT = [
  [/reagent:?\s+\[\[(\d+)\]\][^[]*?\b(decreased|reduced|lowered)\b/gi, "down"],
  [/reagent:?\s+\[\[(\d+)\]\][^[]*?\b(increased|raised)\b/gi, "up"],
  [/reagent:?\s+\[\[(\d+)\]\][^[]*?\bremoved\b/gi, "down"],
  [/removed (?:the )?reagent:?\s+\[\[(\d+)\]\]/gi, "down"],
  [/reagent:?\s+\[\[(\d+)\]\][^[]*?\badded\b/gi, "up"],
  [/(?:added|new) (?:a )?reagent:?\s+\[\[(\d+)\]\]/gi, "up"],
];
// a short line naming at most three items, with a change that moves their supply or demand
const DOWN = /\b(now sold by|sold by (?:a |the )?vendors?|vendor price (?:reduced|decreased|lowered|cut)|drop (?:rates?|chances?) (?:increased|raised|doubled|improved)|(?:fewer|less) [a-z ]{0,20}needed|no longer (?:needed|required))\b/i;
const UP = /\b(no longer sold|removed from (?:the )?vendors?|drop (?:rates?|chances?) (?:reduced|decreased|lowered|halved|nerfed)|now (?:needed|required) (?:by|for|in))\b/i;
const SHORT = 220, MAX_ITEMS = 40;

export function readStory(html) {
  const lean = new Map(); // id -> { down, up }
  const add = (id, way) => {
    const n = Number(id);
    if (!(n > 0 && n < 1e7)) return;
    const x = lean.get(n) || { down: 0, up: 0 };
    x[way]++;
    lean.set(n, x);
  };
  for (const l of lines(html)) {
    let hit = false;
    for (const [re, way] of REAGENT) {
      re.lastIndex = 0;
      for (const m of l.matchAll(re)) { add(m[1], way); hit = true; }
    }
    if (hit || l.length > SHORT) continue;
    const ids = [...l.matchAll(/\[\[(\d+)\]\]/g)].map((m) => m[1]);
    if (!ids.length || ids.length > 3) continue;
    const d = DOWN.test(l), u = UP.test(l);
    if (d !== u) for (const id of ids) add(id, d ? "down" : "up");
  }
  const downs = [], ups = [];
  for (const [id, x] of lean) {
    if (x.down > x.up) downs.push(id); else if (x.up > x.down) ups.push(id);
  }
  // one lean a story: the way most of its items go, and only when that's clear (three to one or better)
  if (downs.length && downs.length >= 3 * ups.length) return { items: downs.slice(0, MAX_ITEMS), lean: "down", n: downs.length };
  if (ups.length && ups.length >= 3 * downs.length) return { items: ups.slice(0, MAX_ITEMS), lean: "up", n: ups.length };
  return { items: [], lean: undefined, n: 0 };
}
