-- The test mock's layout: where every frame and text would sit on a 1920x1080 screen, from their anchors, sizes and
-- an estimate of how wide the game draws each text. Then: texts that draw over each other. The game's own fonts
-- aren't here, so widths are estimates (a little generous): it finds real collisions, and now and then a near miss.
local Frame = getmetatable(UIParent)
local methods = setmetatable({}, { __index = function(_, k) return Frame.__index(UIParent, k) end })

-- every object knows its children (to walk a window)
local newObj = mock.newObj
local function kids(p) if not p then return nil end p.__kids = p.__kids or {} return p.__kids end
local CF = CreateFrame
CreateFrame = function(kind, name, parent, template)
    local f = CF(kind, name, parent, template)
    -- no parent: the game puts it on the screen itself
    local k = kids(parent or UIParent); if k then k[#k + 1] = f end
    return f
end
local M = {}
mock.layout = M
local idx = Frame.__index
local RegionLacks = mock_RegionLacks
Frame.__index = function(self, k)
    if RegionLacks and RegionLacks(self, k) then return nil end
    local own = M[k]
    if own then return own end
    return idx(self, k)
end

M.CreateFontString = function(self, name)
    local fs = newObj("FontString", name, self)
    local k = kids(self); k[#k + 1] = fs
    return fs
end
M.GetFontString = function(self)
    if not self.__fs then
        self.__fs = newObj("FontString", nil, self)
        local k = kids(self); k[#k + 1] = self.__fs
        self.__fs.__anch = { CENTER = { point = "CENTER", rel = self, relPoint = "CENTER", x = 0, y = 0 } }
        self.__fs.__justify = "CENTER"
    end
    return self.__fs
end
M.SetParent = function(self, p)
    local old = self.__parent
    if old and old.__kids then
        for i, c in ipairs(old.__kids) do if c == self then table.remove(old.__kids, i) break end end
    end
    self.__parent = p
    local k = kids(p); if k then k[#k + 1] = self end
end

local function pointArgs(self, point, a, b, c, d)
    local rel, relPoint, x, y
    if type(a) == "number" then x, y = a, b
    elseif a == nil and b == nil then
    else
        rel = a
        if type(b) == "number" then relPoint, x, y = point, b, c
        else relPoint, x, y = b or point, c, d end
    end
    if type(rel) == "string" then rel = _G[rel] end
    return { point = point, rel = rel, relPoint = relPoint or point, x = x or 0, y = y or 0 }
end
M.SetPoint = function(self, point, a, b, c, d)
    self.__points = (self.__points or 0) + 1
    self.__anch = self.__anch or {}
    local p = pointArgs(self, point, a, b, c, d)
    -- (the Update 147 audit) a rounded texture (UI.RoundTex) is a Lua table, not a region: the game can't place
    -- anything against it. Anchor to its .base
    if type(p.rel) == "table" and rawget(p.rel, "isRound") then
        print("ROUNDREL " .. debug.traceback("SetPoint against a rounded texture: anchor to its .base", 2):gsub("\n", " // "))
    end
    self.__anch[point] = p
end
M.ClearAllPoints = function(self) self.__points = 0; self.__anch = {} end
M.SetAllPoints = function(self, rel)
    if type(rel) == "table" and rawget(rel, "isRound") then
        print("ROUNDREL " .. debug.traceback("SetAllPoints over a rounded texture: use its .base", 2):gsub("\n", " // "))
    end
    self.__points = 2
    self.__anch = { TOPLEFT = { point = "TOPLEFT", rel = rel, relPoint = "TOPLEFT", x = 0, y = 0 },
        BOTTOMRIGHT = { point = "BOTTOMRIGHT", rel = rel, relPoint = "BOTTOMRIGHT", x = 0, y = 0 } }
end
M.SetWidth = function(self, w) self.__w = w; self.__wSet = true end
M.SetHeight = function(self, h) self.__h = h; self.__hSet = true end
M.SetSize = function(self, w, h) self.__w, self.__h = w, h or w; self.__wSet, self.__hSet = true, true end
M.SetFont = function(self, _, size) self.__fsize = size; return true end
M.SetFontObject = function(self) end
M.SetJustifyH = function(self, j) self.__justify = j end
M.SetWordWrap = function(self, v) self.__wrap = v and true or false end
M.SetMaxLines = function(self, n) self.__maxLines = n end
M.GetStringWidth = function(self) return M.TextWidth(self) end
-- (Update 90) a wrapped text's height: its lines at its width (the guide view stacks blocks by it)
M.GetStringHeight = function(self)
    local bw = self.__w or 0
    if bw <= 0 then local r = M.Rect(self); bw = r[2] - r[1] end
    local tw = M.TextWidth(self)
    local lines = (self.__wrap and bw > 0 and tw > bw + 1) and math.ceil(tw / bw * 1.06) or 1 -- (whole words go to the next line)
    if self.__maxLines then lines = math.min(lines, self.__maxLines) end
    return lines * M.LineHeight(self)
end
M.GetUnboundedStringWidth = function(self) return M.TextWidth(self) end

-- what the game draws of a text: colour codes, links and textures out (a texture is about a letter's square)
local function Visible(t)
    t = tostring(t or "")
    local icons = 0
    t = t:gsub("|T.-|t", function() icons = icons + 1 return "" end)
    t = t:gsub("|A.-|a", function() icons = icons + 1 return "" end)
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
    return t, icons
end
M.Visible = Visible

-- a line's height: the letters, or the coin icons in it, which the game draws taller and a little low
function M.LineHeight(f)
    local size = f.__fsize or 12
    return tostring(f.__text or ""):find("|T") and size * 1.4 or size * 1.2
end

function M.TextWidth(self)
    local widest = 0
    for line in (tostring(self.__text or "") .. "\n"):gmatch("(.-)\n") do
        widest = math.max(widest, M.LineWidth(self, line))
    end
    return widest
end

function M.LineWidth(self, text)
    local t, icons = Visible(text)
    local size = self.__fsize or 12
    local w = 0
    for ch in t:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        if ch == " " then w = w + 0.28
        elseif ch:match("[ilI%.,:;'!|]") then w = w + 0.3
        elseif ch:match("[mwMW]") then w = w + 0.82
        elseif ch:match("[%u%d%%]") then w = w + 0.64
        else w = w + 0.52 end
    end
    return w * size + icons * size
end

-- the rectangle of a frame: left, right, top, bottom (y up), from UIParent's 1920x1080
local SCREEN = { 0, 1920, 1080, 0 }
local function H(point) if point:find("LEFT") then return "l" elseif point:find("RIGHT") then return "r" else return "c" end end
local function V(point) if point:find("TOP") then return "t" elseif point:find("BOTTOM") then return "b" else return "m" end end

-- (the cleanup) sizes and places remembered between changes, always (WOLF_NOCACHE=1: worked out every time, as
-- before): any setter that can move or resize something forgets them all - most of the layout check's time went to
-- working the same frames out again and again
local ALWAYS = not (os and os.getenv and os.getenv("WOLF_NOCACHE"))
local cache, caching, depth = {}, ALWAYS, 0
function M.Rect(f)
    if f == UIParent or f == nil then return SCREEN end
    if caching and cache[f] then return cache[f] end
    depth = depth + 1
    if depth > 60 then depth = depth - 1; return SCREEN end
    local l, r, cx, t, b, cy
    for _, a in pairs(f.__anch or {}) do
        local rr = M.Rect(a.rel or f.__parent or UIParent)
        local x = (H(a.relPoint) == "l" and rr[1]) or (H(a.relPoint) == "r" and rr[2]) or (rr[1] + rr[2]) / 2
        local y = (V(a.relPoint) == "t" and rr[3]) or (V(a.relPoint) == "b" and rr[4]) or (rr[3] + rr[4]) / 2
        x, y = x + (a.x or 0), y + (a.y or 0)
        local h, v = H(a.point), V(a.point)
        if h == "l" then l = x elseif h == "r" then r = x else cx = x end
        if v == "t" then t = y elseif v == "b" then b = y else cy = y end
    end
    local w, hgt
    if f.__kind == "FontString" then
        w = f.__wSet and f.__w or M.TextWidth(f)
        hgt = f.__hSet and f.__h or M.LineHeight(f)
    else
        w, hgt = f.__w or 100, f.__h or 20
    end
    if l and r then w = r - l elseif l then r = l + w elseif r then l = r - w elseif cx then l, r = cx - w / 2, cx + w / 2
    else
        local pr = M.Rect(f.__parent or UIParent); l, r = pr[1], pr[1] + w
    end
    if t and b then hgt = t - b elseif t then b = t - hgt elseif b then t = b + hgt elseif cy then t, b = cy + hgt / 2, cy - hgt / 2
    else
        local pr = M.Rect(f.__parent or UIParent); t, b = pr[3], pr[3] - hgt
    end
    local rect = { l, r, t, b }
    if caching then cache[f] = rect end
    depth = depth - 1
    return rect
end
function M.Reset() cache = {} end
-- like the game: sizes remembered until something moves (the ms test - it measures the addon, not this solver)
local live = false
function M.Live(on) live, caching, cache = on, on or ALWAYS, {} end
for _, k in ipairs({ "SetPoint", "ClearAllPoints", "SetAllPoints", "SetWidth", "SetHeight", "SetSize", "SetParent", "SetText", "SetFormattedText", "Show", "Hide" }) do
    local fn = M[k]
    if fn then M[k] = function(...) if live then cache = {} end return fn(...) end end
end

-- what the addon asks of a frame's size and place: the layout's answers
M.GetWidth = function(self) local r = M.Rect(self) return r[2] - r[1] end
M.GetHeight = function(self) local r = M.Rect(self) return r[3] - r[4] end
M.GetSize = function(self) local r = M.Rect(self) return r[2] - r[1], r[3] - r[4] end
M.GetLeft = function(self) return M.Rect(self)[1] end
M.GetRight = function(self) return M.Rect(self)[2] end
M.GetTop = function(self) return M.Rect(self)[3] end
M.GetBottom = function(self) return M.Rect(self)[4] end
M.GetCenter = function(self) local r = M.Rect(self) return (r[1] + r[2]) / 2, (r[3] + r[4]) / 2 end
M.GetRect = function(self) local r = M.Rect(self) return r[1], r[4], r[2] - r[1], r[3] - r[4] end

-- the game tells frames when their size changes: here, for every shown frame that listens, with its size now
function M.Settle(root)
    for _ = 1, 3 do
        local function walk(f)
            if f.__shown == false then return end
            local fn = f.__scripts and f.__scripts.OnSizeChanged
            if fn then
                local r = M.Rect(f)
                local w, h = r[2] - r[1], r[3] - r[4]
                if f.__lastW ~= w or f.__lastH ~= h then
                    f.__lastW, f.__lastH = w, h
                    mock.call("OnSizeChanged", fn, f, w, h)
                end
            end
            for _, k in ipairs(f.__kids or {}) do walk(k) end
        end
        walk(root)
    end
end

local function Shown(f)
    while f do
        if f.__shown == false then return false end
        if f == UIParent then return true end
        f = f.__parent
    end
    return true
end

-- where the letters of a text land: inside its box, by its justification, cut at the box's width
function M.Ink(f)
    local box = M.Rect(f)
    local tw = M.TextWidth(f)
    local bw = box[2] - box[1]
    local w = math.min(tw, math.max(0, bw))
    local j = f.__justify or "LEFT"
    if f.__kind ~= "FontString" then j = "CENTER" end
    local l
    if j == "RIGHT" then l = box[2] - w elseif j == "CENTER" then l = (box[1] + box[2]) / 2 - w / 2 else l = box[1] end
    local lh = M.LineHeight(f)
    local mid = (box[3] + box[4]) / 2
    if f.__wrap and tw > bw + 1 and bw > 0 then
        -- wrapped: lines down from the top of the box
        local need = math.ceil(tw / bw)
        local lines = math.min(need, f.__maxLines or 99)
        -- (v0.52) more lines than it may show ends in "...": cut too
        return { box[1], box[2], box[3], box[3] - lines * lh }, f.__maxLines ~= nil and need > f.__maxLines
    end
    -- (v0.63) a name that ends in "..." on purpose (UI.Ellipsis): not cut
    return { l, l + w, mid + lh / 2, mid - lh / 2 }, tw > bw + 1 and bw > 0 and not f.ellipsis
end

-- every text drawn in a window (shown, with letters), its ink and whether it's cut
function M.Texts(root)
    M.Reset()
    caching = true
    local out = {}
    local function walk(f, clip)
        if not Shown(f) then return end
        -- a scroll frame shows only what's inside it
        if f.__kind == "ScrollFrame" then
            local r = M.Rect(f)
            clip = clip and { math.max(clip[1], r[1]), math.min(clip[2], r[2]), math.min(clip[3], r[3]), math.max(clip[4], r[4]) } or r
        end
        local text = f.__text
        if text and text ~= "" and (f.__kind == "FontString" or (f.__kind or ""):find("Button")) and (f.__alpha or 1) > 0 then
            local vis = Visible(text)
            if vis:match("%S") then
                local ink, cut = M.Ink(f)
                if clip then
                    ink = { math.max(ink[1], clip[1]), math.min(ink[2], clip[2]), math.min(ink[3], clip[3]), math.max(ink[4], clip[4]) }
                end
                if ink[2] - ink[1] > 1 and ink[3] - ink[4] > 1 then
                    -- a list row's text that hangs out of its row (into the next one)
                    local spill = false
                    local p = f.__parent
                    if p and p.__kind == "Button" and f.__kind == "FontString" and p.__h and p.__h <= 80 then
                        local pr = M.Rect(p)
                        spill = ink[4] < pr[4] - 2 or ink[3] > pr[3] + 2
                    end
                    -- letters past the left or right side of the frame it's in (its window's edge, a panel's border)
                    local out_ = false
                    local pf = f.__parent
                    if pf and pf ~= UIParent and f.__kind == "FontString" then
                        local pr = M.Rect(pf)
                        out_ = ink[2] > pr[2] + 3 or ink[1] < pr[1] - 3
                    end
                    out[#out + 1] = { f = f, text = vis, ink = ink, cut = cut, spill = spill, out = out_ }
                end
            end
        end
        for _, k in ipairs(f.__kids or {}) do walk(k, clip) end
    end
    walk(root)
    caching = ALWAYS
    return out
end

-- (the Update 147 audit) a drawer that covers the page (a frame marked .opaque: a solid background over what's
-- under it): a text under it isn't seen there, so it can't collide with the drawer's own texts
local function Inside(f, box)
    local p = f
    while p do if p == box then return true end p = p.__parent end
    return false
end
local function Level(f)
    local p = f.__kind == "FontString" and f.__parent or f
    return p and p.GetFrameLevel and p:GetFrameLevel() or 0
end
local function Covered(a, b, root)
    local found = false
    local function walk(f)
        if found or not Shown(f) then return end
        if rawget(f, "opaque") then
            local ia, ib = Inside(a.f, f), Inside(b.f, f)
            if ia ~= ib then
                local under = ia and b or a
                if Level(under.f) < f:GetFrameLevel() then found = true return end
            end
        end
        for _, k in ipairs(f.__kids or {}) do walk(k) end
    end
    walk(root)
    return found
end

-- texts whose letters overlap (by more than a sliver)
function M.Overlaps(root)
    local texts = M.Texts(root)
    local found = {}
    for i = 1, #texts do
        local a = texts[i]
        for j = i + 1, #texts do
            local b = texts[j]
            local w = math.min(a.ink[2], b.ink[2]) - math.max(a.ink[1], b.ink[1])
            local h = math.min(a.ink[3], b.ink[3]) - math.max(a.ink[4], b.ink[4])
            if w > 3 and h > 4 and not Covered(a, b, root) then found[#found + 1] = { a, b, w, h } end
        end
    end
    return found, texts
end

-- a frame's place, for the report: its parents' names or kinds
function M.Where(f)
    local parts = {}
    local p = f.__parent
    for _ = 1, 4 do
        if not p or p == UIParent then break end
        parts[#parts + 1] = p.__name or (p.__tag) or p.__kind
        p = p.__parent
    end
    return table.concat(parts, " < ")
end

-- (the cleanup) what forgets the remembered sizes: every setter but those that only paint (colour, texture, alpha,
-- scripts, layers), and ClearAllPoints, Show, Hide
local PAINT = {}
for _, k in ipairs({ "SetTextColor", "SetVertexColor", "SetColorTexture", "SetTexture", "SetTexCoord", "SetAlpha", "SetScript",
    "SetDrawLayer", "SetFrameStrata", "SetFrameLevel", "SetAtlas", "SetDesaturated", "SetBlendMode", "SetGradient", "SetEnabled",
    "SetChecked", "SetCursorPosition", "SetFocus", "SetMovable", "SetClampedToScreen", "SetBackdropColor", "SetBackdropBorderColor",
    "SetShadowColor", "SetShadowOffset", "SetHighlightTexture", "SetNormalTexture", "SetPushedTexture", "SetDisabledTexture",
    "SetToplevel", "SetUserPlaced", "SetHitRectInsets", "SetMotionScriptsWhileDisabled", "SetAutoFocus", "SetNumeric",
    "SetMaxLetters", "SetID", "SetAttribute", "SetPropagateKeyboardInput", "SetIgnoreParentAlpha", "SetHyperlinksEnabled",
    "SetValue", "SetMinMaxValues", "SetStatusBarColor", "SetStatusBarTexture", "SetVertexOffset" }) do PAINT[k] = true end
if ALWAYS then
    local forgetting = {}
    local idx3 = Frame.__index
    Frame.__index = function(self, k)
        local v = idx3(self, k)
        if type(v) == "function" and type(k) == "string" and not PAINT[k]
            and (k:sub(1, 3) == "Set" or k == "ClearAllPoints" or k == "Show" or k == "Hide") then
            local w = forgetting[v]
            if not w then
                w = function(...) cache = {} return v(...) end
                forgetting[v] = w
            end
            return w
        end
        return v
    end
end

---------------------------------------------------------------------------
-- (Update 134) Pictures as the game draws them: every texture's colour, every text's colour and size, lines, the
-- chart's glow, backdrops - recorded as the addon paints, then walked into one list (M.Paint) for tools/test/draw.py.
-- Jay: "you need to figure out what you're doing in between the mockup and in game" - this is the in-game side, so a
-- built page can sit next to the picture it was built to.
---------------------------------------------------------------------------
local LAYER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }
local function Track(self, o, layer, sub)
    local k = kids(self); k[#k + 1] = o
    o.__layer = LAYER[layer or "ARTWORK"] or 3
    o.__sub = sub or 0
    return o
end
M.CreateTexture = function(self, name, layer, _, sub) return Track(self, newObj("Texture", name, self), layer, sub) end
M.CreateLine = function(self, name, layer, _, sub) return Track(self, newObj("Line", name, self), layer, sub) end
local fsCreate = M.CreateFontString
M.CreateFontString = function(self, name, layer) local fs = fsCreate(self, name) fs.__layer = LAYER[layer or "OVERLAY"] or 4 return fs end
M.SetDrawLayer = function(self, layer, sub) self.__layer = LAYER[layer] or self.__layer; self.__sub = sub or self.__sub end
M.SetColorTexture = function(self, r, g, b, a) self.__fill = { r or 1, g or 1, b or 1, a or 1 }; self.__tex = nil end
M.SetVertexColor = function(self, r, g, b, a) self.__vc = { r or 1, g or 1, b or 1, a or 1 } end
M.SetTexture = function(self, t) self.__tex = t; if t then self.__fill = nil end return true end
M.SetTextColor = function(self, r, g, b, a) self.__tc = { r or 1, g or 1, b or 1, a or 1 } end
M.SetBackdrop = function(self, b) self.__bd = b end
M.SetBackdropColor = function(self, r, g, b, a) self.__bdc = { r or 0, g or 0, b or 0, a or 1 } end
M.SetBackdropBorderColor = function(self, r, g, b, a) self.__bdb = { r or 1, g or 1, b or 1, a or 1 } end
M.SetFrameLevel = function(self, n) self.__level = n end
M.GetFrameLevel = function(self) return self.__level or ((self.__parent and self.__parent.GetFrameLevel and self.__parent:GetFrameLevel() or 0) + 1) end
M.SetThickness = function(self, w) self.__thick = w end
M.SetStartPoint = function(self, point, rel, x, y) self.__p1 = { point, rel, x or 0, y or 0 } end
M.SetEndPoint = function(self, point, rel, x, y) self.__p2 = { point, rel, x or 0, y or 0 } end
M.SetVertexOffset = function(self, v, x, y) self.__vo = self.__vo or {}; self.__vo[v] = { x or 0, y or 0 } end
M.SetGradient = function(self, orient, a, b)
    local function C(c) if type(c) == "table" then return { c.r or c[1] or 1, c.g or c[2] or 1, c.b or c[3] or 1, c.a or c[4] or 1 } end end
    self.__grad = { orient, C(a), C(b) }
end
M.GetTextColor = function(self) local c = self.__tc or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
M.GetVertexColor = function(self) local c = self.__vc or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end

local function Pt(spec)
    local r = M.Rect(spec[2])
    local p = spec[1]
    local x = p:find("LEFT") and r[1] or (p:find("RIGHT") and r[2] or (r[1] + r[2]) / 2)
    local y = p:find("TOP") and r[3] or (p:find("BOTTOM") and r[4] or (r[3] + r[4]) / 2)
    return x + spec[3], y + spec[4]
end
local function Esc(s) return (tostring(s or ""):gsub("[\t\n]", " ")) end
-- a text's width is fixed when it's set, or when it's anchored on both sides (else the game sizes it to its words)
local function Sides(o)
    local l, r = false, false
    for _, a in pairs(o.__anch or {}) do
        if a.point:find("LEFT") then l = true end
        if a.point:find("RIGHT") then r = true end
    end
    return l and r
end
local function Col(c) return c and string.format("%.3f,%.3f,%.3f,%.3f", c[1], c[2], c[3], c[4]) or "" end

-- every piece drawn in root, in the order the game stacks it: frames by level, inside each its layers
function M.Paint(root)
    M.Reset()
    caching = true
    local out = {}
    local function Alpha(f)
        local a = 1
        while f and f ~= UIParent do a = a * (f.__alpha or 1); f = f.__parent end
        return a
    end
    local function Emit(o)
        if o.__shown == false then return end
        local a = Alpha(o)
        if a <= 0.01 then return end
        if o.__kind == "Line" then
            if not (o.__p1 and o.__p2) then return end
            local x1, y1 = Pt(o.__p1)
            local x2, y2 = Pt(o.__p2)
            out[#out + 1] = table.concat({ "L", x1, y1, x2, y2, o.__thick or 1, Col(o.__vc or o.__fill or { 1, 1, 1, 1 }), a }, "\t")
        elseif o.__kind == "Texture" then
            local r = M.Rect(o)
            if r[2] - r[1] < 0.5 or r[3] - r[4] < 0.5 then return end
            local vo = o.__vo and table.concat({ (o.__vo[1] or o.__vo[0] or { 0, 0 })[2], (o.__vo[3] or o.__vo[2] or { 0, 0 })[2] }, ",") or ""
            local g = o.__grad and (Col(o.__grad[2]) .. "|" .. Col(o.__grad[3]) .. "|" .. tostring(o.__grad[1])) or ""
            out[#out + 1] = table.concat({ "T", r[1], r[2], r[3], r[4], Col(o.__fill), Col(o.__vc), Esc(o.__tex), a, vo, g }, "\t")
        elseif o.__kind == "FontString" then
            local text = o.__text
            if not text or text == "" or not Visible(text):match("%S") then return end
            local ink = M.Ink(o)
            local box = M.Rect(o)
            -- the box too (wrapping and "..." are the game's, by its width), and whether it wraps and how many lines
            out[#out + 1] = table.concat({ "S", ink[1], ink[2], ink[3], ink[4], o.__fsize or 12, Col(o.__tc or { 1, 1, 1, 1 }), o.__justify or "LEFT", a, Esc(text),
                box[1], box[2], box[3], box[4], o.__wrap and 1 or 0, o.__maxLines or 0, (o.__wSet or (o.__anch and Sides(o))) and 1 or 0 }, "\t")
        end
    end
    -- (Update 134, the cart's picture) the game draws frames by frame level across the whole window, not by who
    -- holds whom: every shown frame is gathered with its level, then painted lowest first (ties: the tree's order)
    local all = {}
    local function Gather(f)
        if f.__shown == false then return end
        all[#all + 1] = { f = f, lv = f.GetFrameLevel and f:GetFrameLevel() or 0, n = #all + 1 }
        for _, k in ipairs(f.__kids or {}) do
            if not (k.__kind == "Texture" or k.__kind == "Line" or k.__kind == "FontString") then Gather(k) end
        end
    end
    -- a scroll frame shows only what's inside it: anything wholly outside the nearest one is left out
    local function Clipped(o)
        local p = o.__parent
        while p and p ~= UIParent do
            if p.__kind == "ScrollFrame" then
                local c, r = M.Rect(p), M.Rect(o)
                return r[2] <= c[1] or r[1] >= c[2] or r[3] <= c[4] or r[4] >= c[3]
            end
            p = p.__parent
        end
        return false
    end
    local function Paint(f)
        if Clipped(f) then return end
        if f.__bd or f.__bdc then
            local r = M.Rect(f)
            local bg = type(f.__bd) == "table" and f.__bd.bgFile or ""
            out[#out + 1] = table.concat({ "B", r[1], r[2], r[3], r[4], Col(f.__bdc or { 0, 0, 0, 0.9 }), Col(f.__bdb or { 1, 1, 1, 1 }), Alpha(f), Esc(bg) }, "\t")
        end
        local regions = {}
        for i, k in ipairs(f.__kids or {}) do
            if k.__kind == "Texture" or k.__kind == "Line" or k.__kind == "FontString" then regions[#regions + 1] = { k, i } end
        end
        table.sort(regions, function(x, y)
            local la, lb = x[1].__layer or 3, y[1].__layer or 3
            if la ~= lb then return la < lb end
            if (x[1].__sub or 0) ~= (y[1].__sub or 0) then return (x[1].__sub or 0) < (y[1].__sub or 0) end
            return x[2] < y[2]
        end)
        for _, x in ipairs(regions) do if not Clipped(x[1]) then Emit(x[1]) end end
    end
    local function Walk(root)
        Gather(root)
        table.sort(all, function(x, y)
            if x.lv ~= y.lv then return x.lv < y.lv end
            return x.n < y.n
        end)
        for _, x in ipairs(all) do Paint(x.f) end
    end
    local wr = M.Rect(root)
    out[1] = table.concat({ "W", wr[1], wr[2], wr[3], wr[4] }, "\t")
    Walk(root)
    caching = ALWAYS
    return out
end
