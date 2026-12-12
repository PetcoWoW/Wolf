# (Update 134) A Wolf page as the game draws it, from a load test run with WOLF_PAINT=<dir>: every texture's colour,
# every line (the charts), the glow, every text in its colour and size - in the game's font's stand-in (Marcellus,
# OFL; Friz Quadrata is the game's and isn't ours to ship). Not a screenshot: what the addon asked the game to draw,
# laid out by the test mock. Icons are plain squares (the game's art isn't here).
#   python3 tools/test/draw.py <paint dir> <out dir> [font.woff2]
import os, re, sys, html, base64
from playwright.sync_api import sync_playwright

src, out = sys.argv[1], sys.argv[2]
font = sys.argv[3] if len(sys.argv) > 3 else "/tmp/fnt/package/files/marcellus-latin-400-normal.woff2"
os.makedirs(out, exist_ok=True)
FONT = base64.b64encode(open(font, "rb").read()).decode() if os.path.exists(font) else None

def rgba(s, mul=1.0):
    if not s:
        return None
    r, g, b, a = (float(x) for x in s.split(","))
    return f"rgba({int(r*255)},{int(g*255)},{int(b*255)},{max(0,min(1,a*mul)):.3f})"

COIN = {"Gold": "#e2a925", "Silver": "#c7ccd4", "Copper": "#c27a4a"}
def runs(text, base):
    """the game's colour codes into tspans; |T coin icons into a coloured dot; links and other icons dropped"""
    text = re.sub(r"\|H.-?\|h", "", text)
    text = text.replace("|h", "")
    parts, color, i = [], base, 0
    pat = re.compile(r"\|c([0-9a-fA-F]{8})|\|r|\|T([^|]*)\|t|\|A[^|]*\|a")
    for m in pat.finditer(text):
        if m.start() > i:
            parts.append((color, text[i:m.start()]))
        if m.group(1):
            h = m.group(1)
            color = f"#{h[2:]}"
        elif m.group(0) == "|r":
            color = base
        elif m.group(2) is not None:
            metal = next((k for k in COIN if k in m.group(2)), None)
            parts.append(("coin:" + (COIN[metal] if metal else "#888"), "●"))
        i = m.end()
    if i < len(text):
        parts.append((color, text[i:]))
    return parts

def page(lines):
    W = lines[0].split("\t")
    L_, R_, T_, B_ = (float(x) for x in W[1:5])
    w, h = R_ - L_, T_ - B_
    X = lambda x: float(x) - L_
    Y = lambda y: T_ - float(y)
    # (Update 134, the cart's picture) shapes and words in the order the game paints them: the shapes so far go into
    # their own layer before each word, so a drawer over the page covers the page's words too
    el, texts = [], []
    def Flush():
        if el:
            texts.append(f'<svg width="{int(w)}" height="{int(h)}" viewBox="0 0 {w:.0f} {h:.0f}" style="position:absolute;left:0;top:0">{"".join(el)}</svg>')
            el.clear()
    for ln in lines[1:]:
        p = ln.split("\t")
        k = p[0]
        if k == "B":
            l, r, t, b = map(float, p[1:5]); a = float(p[7]); bg = p[8].lower() if len(p) > 8 else ""
            fill = p[5]
            # the game's backdrop art is tinted by the colour: the dialog's stone is dark, the tooltip's near black
            if "dialogbox-background" in bg:
                c = [float(x) for x in fill.split(",")]; fill = ",".join(str(v * 0.16) for v in c[:3]) + ",0.96"
            elif not bg:
                fill = "0,0,0,0"
            el.append(f'<rect x="{X(l):.1f}" y="{Y(t):.1f}" width="{r-l:.1f}" height="{t-b:.1f}" fill="{rgba(fill, a)}" stroke="#8a6a2a" stroke-opacity="{a*0.9:.2f}" stroke-width="1.5"/>')
        elif k == "T":
            l, r, t, b = map(float, p[1:5])
            fill, vc, tex, a = p[5], p[6], p[7], float(p[8])
            vo, grad = (p[9] if len(p) > 9 else ""), (p[10] if len(p) > 10 else "")
            texl = tex.lower()
            color = None
            if fill:
                color = rgba(fill, a)
            elif vc:
                color = rgba(vc, a)
            elif "icons" in texl or texl.endswith(".blp") and "icon" in texl:
                color = "rgba(40,52,80,1)"
            elif "white8x8" in texl or texl == "":
                color = None if not texl else "rgba(255,255,255,%.2f)" % a
            if grad:
                bits = grad.split("|")
                lo, hi = bits[0], bits[1]
                gid = f"g{len(el)}"
                # the game's HORIZONTAL: the first colour at the left; VERTICAL: the first at the bottom
                xy = 'x1="0" y1="0" x2="1" y2="0"' if len(bits) > 2 and bits[2] == "HORIZONTAL" else 'x1="0" y1="1" x2="0" y2="0"'
                el.append(f'<defs><linearGradient id="{gid}" {xy}><stop offset="0" stop-color="{rgba(lo, a)}"/><stop offset="1" stop-color="{rgba(hi, a)}"/></linearGradient></defs>')
                color = f"url(#{gid})"
            if not color:
                continue
            if vo:
                o1, o2 = (float(x) for x in vo.split(","))
                el.append(f'<polygon points="{X(l):.1f},{Y(t)-o1:.1f} {X(r):.1f},{Y(t)-o2:.1f} {X(r):.1f},{Y(b):.1f} {X(l):.1f},{Y(b):.1f}" fill="{color}"/>')
            elif "round.tga" in texl or "disc" in texl:
                el.append(f'<ellipse cx="{(X(l)+X(r))/2:.1f}" cy="{(Y(t)+Y(b))/2:.1f}" rx="{(r-l)/2:.1f}" ry="{(t-b)/2:.1f}" fill="{color}"/>')
            else:
                el.append(f'<rect x="{X(l):.1f}" y="{Y(t):.1f}" width="{r-l:.1f}" height="{t-b:.1f}" fill="{color}"/>')
        elif k == "L":
            x1, y1, x2, y2, th = map(float, p[1:6]); a = float(p[7])
            el.append(f'<line x1="{X(x1):.1f}" y1="{Y(y1):.1f}" x2="{X(x2):.1f}" y2="{Y(y2):.1f}" stroke="{rgba(p[6], a)}" stroke-width="{max(1,th*0.6):.1f}" stroke-linecap="round"/>')
        elif k == "S":
            l, r, t, b = map(float, p[1:5]); size = float(p[5]); just = p[7]; a = float(p[8]); text = p[9]
            bl, br, bt, bb = (map(float, p[10:14])) if len(p) > 13 else (l, r, t, b)
            wrap = len(p) > 14 and p[14] == "1"
            maxl = int(p[15]) if len(p) > 15 else 0
            fixed = len(p) > 16 and p[16] == "1"
            base = rgba(p[6], a)
            spans = []
            for c, s_ in runs(text, base):
                if c.startswith("coin:"):
                    spans.append(f'<span style="color:{c[5:]};font-size:{size*0.8:.1f}px">●</span>')
                else:
                    spans.append(f'<span style="color:{c}">{html.escape(s_)}</span>')
            align = {"LEFT": "left", "RIGHT": "right", "CENTER": "center"}.get(just, "left")
            width = max(4, br - bl)
            if wrap:
                lines = f"-webkit-line-clamp:{maxl};display:-webkit-box;-webkit-box-orient:vertical;" if maxl else ""
                Flush(); texts.append(f'<div style="position:absolute;left:{X(bl):.1f}px;top:{Y(bt):.1f}px;width:{width:.1f}px;font-size:{size:.1f}px;line-height:1.2;text-align:{align};overflow:hidden;{lines}">{"".join(spans)}</div>')
            elif fixed:
                top = Y(t) + (t - b) / 2 - size * 0.62
                Flush(); texts.append(f'<div style="position:absolute;left:{X(bl):.1f}px;top:{top:.1f}px;width:{width:.1f}px;font-size:{size:.1f}px;line-height:1.2;text-align:{align};white-space:pre;overflow:hidden;text-overflow:ellipsis">{"".join(spans)}</div>')
            else:
                # sized to its words: placed by its anchor side, never cut
                top = Y(t) + (t - b) / 2 - size * 0.62
                if align == "right":
                    pos = f"right:{(R_ - L_) - X(br):.1f}px"
                elif align == "center":
                    pos = f"left:{(X(bl) + X(br)) / 2:.1f}px;transform:translateX(-50%)"
                else:
                    pos = f"left:{X(bl):.1f}px"
                Flush(); texts.append(f'<div style="position:absolute;{pos};top:{top:.1f}px;font-size:{size:.1f}px;line-height:1.2;white-space:pre">{"".join(spans)}</div>')
    Flush()
    face = f'@font-face{{font-family:Marc;src:url(data:font/woff2;base64,{FONT}) format("woff2")}}' if FONT else ""
    return int(w), int(h), f'<!doctype html><html><head><meta charset="utf-8"><style>{face}body{{margin:0;background:#000}}</style></head><body><div style="position:relative;width:{int(w)}px;height:{int(h)}px;font-family:Marc,serif"><svg width="{int(w)}" height="{int(h)}" viewBox="0 0 {w:.0f} {h:.0f}" style="position:absolute;left:0;top:0;background:#0c0a07"></svg>{"".join(texts)}</div></body></html>'

with sync_playwright() as pw:
    b = pw.chromium.launch()
    for name in sorted(os.listdir(src)):
        if not name.endswith(".paint"):
            continue
        lines = open(os.path.join(src, name), encoding="utf-8", errors="replace").read().splitlines()
        if not lines or not lines[0].startswith("W"):
            continue
        w, h, doc = page(lines)
        f = os.path.join(out, name.replace(".paint", ".html"))
        open(f, "w").write(doc)
        pg = b.new_page(viewport={"width": max(200, w), "height": max(200, h)})
        pg.goto("file://" + os.path.abspath(f)); pg.wait_for_timeout(200)
        pg.screenshot(path=f.replace(".html", ".png"))
        pg.close()
    b.close()
print("pictures in", out)
