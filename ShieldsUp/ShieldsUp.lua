-- ShieldsUp: shows the absorb amount of every absorb shield on you on one bar.
-- Written for the 1.12.1 client (Lua 5.0).
-- Requires nampower (github.com/Emyrk/nampower): it tells which shields you gain and lose,
-- gives the shields' spell data and icons, and the absorbed amounts.
-- Settings: click the ShieldsUp button on the minimap or type /su, or /su l (lock) and /su t (timers).

local BAR_WIDTH = 100   -- width of the empty bar while it is unlocked
local ABSORB_PER_PIXEL = 10 -- each shield's slot is 1 pixel wide per 10 absorb
local TEX_WIDTH = 128   -- diagonal gradient texture
local TEX_HEIGHT = 16
local PAT_WIDTH = 512   -- pattern textures (stripes, scanlines, blocks)
local PATH = "Interface\\AddOns\\ShieldsUp\\textures\\"
local FONT = "Fonts\\FRIZQT__.TTF"
local FONT_FLAGS = "OUTLINE"

-- Spell aura types (EffectApplyAuraName) that absorb damage.
local AURA_SCHOOL_ABSORB = 69
local AURA_MANA_SHIELD = 97
local EFFECT_APPLY_AURA = 6
local MOD_ALL_EFFECTS = 8 -- GetSpellModifiers type used by Improved Power Word: Shield and Improved Spellstone

-- Colors, 0-255: dark end r, g, b, light end r, g, b.
-- The mage four were picked by L. The others are the 2 most contrasting colors of the shield's own icon.
-- Shields with their own color, by spell name:
local NAME_COLOR = {
	["Ice Barrier"] = { 92, 180, 175, 225, 255, 254 },
	["Mana Shield"] = { 2, 26, 82, 41, 249, 200 },
	["Fire Ward"] = { 107, 18, 7, 216, 152, 99 },
	["Frost Ward"] = { 22, 20, 101, 229, 243, 246 },
	["Power Word: Shield"] = { 121, 44, 38, 246, 246, 238 },   -- #792C26 -> #F6F6EE
	["Sacrifice"] = { 57, 1, 0, 226, 189, 69 },               -- #390100 -> #E2BD45
	["Shadow Ward"] = { 23, 0, 61, 220, 0, 233 },             -- #17003D -> #DC00E9
	["Spellstone"] = { 81, 31, 174, 120, 220, 237 },          -- #511FAE -> #78DCED
	["Greater Spellstone"] = { 81, 31, 174, 120, 220, 237 },
	["Major Spellstone"] = { 81, 31, 174, 120, 220, 237 },
}
-- Other shields (items, potions) by the school they absorb (school mask):
local SCHOOL_COLOR = {
	[1] = { 22, 28, 52, 217, 207, 183 },     -- Physical #161C34 -> #D9CFB7
	[2] = { 67, 7, 0, 244, 248, 114 },       -- Holy     #430700 -> #F4F872
	[4] = { 61, 15, 2, 228, 213, 162 },      -- Fire     #3D0F02 -> #E4D5A2
	[8] = { 29, 54, 36, 109, 204, 56 },      -- Nature   #1D3624 -> #6DCC38
	[16] = { 2, 66, 128, 229, 252, 248 },    -- Frost    #024280 -> #E5FCF8
	[32] = { 51, 12, 52, 228, 228, 222 },    -- Shadow   #330C34 -> #E4E4DE
	[64] = { 70, 8, 0, 247, 247, 162 },      -- Arcane   #460800 -> #F7F7A2
}
local OTHER_COLOR = { 58, 58, 92, 220, 220, 240 } -- more than one school

-- Time marker: a 1 pixel center line with a 3 pixel glow on each side.
-- Colors are 0-255: center first, then glow.
-- The first four were picked by hand; the others are made from the shield color
-- the same way as Frost Ward and Fire Ward (center 55% of the dark end, glow 15% of the way to the light end).
local MARK_COLOR = {
	["Frost Ward"] = { 12, 11, 55, 53, 53, 123 },     -- #0C0B37, #35357B
	["Fire Ward"] = { 58, 9, 3, 123, 38, 21 },        -- #3A0903, #7B2615
	["Ice Barrier"] = { 41, 81, 78, 64, 125, 122 },   -- #29514E, #407D7A
	["Mana Shield"] = { 1, 14, 45, 8, 59, 100 },      -- #010E2D, #083B64
}
local MARK_GLOW = { 1, 0.7, 0.2 } -- glow strength 1, 2 and 3 pixels from the center

local PULSE_HALF = 0.333 -- seconds from 100% to 20% visible
local PULSE_LOW = 0.2
local WARN_TIME = 5      -- seconds left when the segment starts to pulse
local REMOVE_TIME = 0.5  -- seconds of the fade out when a segment is removed
local SLIDE_TIME = 0.3   -- seconds a segment takes to shrink after a hit
local EMPTY_ALPHA = 0.5  -- the emptied part of a slot: the shield's dark color at this alpha
local TIMER_OFFSET = 10
local ICON_MIN = 10      -- icons on the bar are at least this many pixels high

-- Bar styles (the 12 presets of bar-gallery.png). Colors are 0-1.
-- h: bar height. bg: background color. bgPad: background reaches this far outside the bar.
-- fill: "grad" (dark color + diagonal light gradient), "blocks" (one block per 60 absorb), "neon" (glowing line).
-- over2: extra pattern over the fill. empty: how the emptied part of a slot looks.
-- pieces: frame parts around the bar. number/timer: position, size and color of the total and the seconds.
-- marker: "line" (moving line), "under" (tick on a line under the slot), "tier" (separate timer line under the bar).
-- markColor/markGlow: marker color instead of the shield's own, and whether the glow is drawn.
-- gap: pixels between slots. padL: extra room left of the bar before the total number.
local GOLD = { 0.79, 0.64, 0.24 }
local CYAN = { 0.44, 0.78, 0.88 }
local WHITE = { 1, 1, 1 }

-- Frame parts: { layer, texture or nil, r, g, b, a, point, barPoint, x, y, point2, barPoint2, x2, y2, height, width, texcoords }
-- layer: "bg" under the segments, "top" over the segments, "edge" outside the bar.
-- A part with two points stretches with the bar; a part with one point uses height and width.
local function Edges(pad, size, top, left, right, bottom)
	return {
		{ "edge", nil, top[1], top[2], top[3], 1, "TOPLEFT", "TOPLEFT", -pad, pad, "TOPRIGHT", "TOPRIGHT", pad, pad, size },
		{ "edge", nil, bottom[1], bottom[2], bottom[3], 1, "BOTTOMLEFT", "BOTTOMLEFT", -pad, -pad, "BOTTOMRIGHT", "BOTTOMRIGHT", pad, -pad, size },
		{ "edge", nil, left[1], left[2], left[3], 1, "TOPLEFT", "TOPLEFT", -pad, pad, "BOTTOMLEFT", "BOTTOMLEFT", -pad, -pad, nil, size },
		{ "edge", nil, right[1], right[2], right[3], 1, "TOPRIGHT", "TOPRIGHT", pad, pad, "BOTTOMRIGHT", "BOTTOMRIGHT", pad, -pad, nil, size },
	}
end

-- Rounded ends: the two halves of a circle left and right of the bar.
local function Caps(h, r, g, b, a)
	return {
		{ "bg", "cap", r, g, b, a, "RIGHT", "LEFT", 0, 0, nil, nil, 0, 0, h, h / 2, { 0, 0.5, 0, 1 } },
		{ "bg", "cap", r, g, b, a, "LEFT", "RIGHT", 0, 0, nil, nil, 0, 0, h, h / 2, { 0.5, 1, 0, 1 } },
	}
end

-- Corner brackets left and right of the bar.
local function Brackets(h, c)
	local t = h + 6
	return {
		{ "edge", nil, c[1], c[2], c[3], 1, "RIGHT", "LEFT", -2, 0, nil, nil, 0, 0, t, 1 },
		{ "edge", nil, c[1], c[2], c[3], 1, "TOPLEFT", "TOPLEFT", -3, 3, nil, nil, 0, 0, 1, 4 },
		{ "edge", nil, c[1], c[2], c[3], 1, "BOTTOMLEFT", "BOTTOMLEFT", -3, -3, nil, nil, 0, 0, 1, 4 },
		{ "edge", nil, c[1], c[2], c[3], 1, "LEFT", "RIGHT", 2, 0, nil, nil, 0, 0, t, 1 },
		{ "edge", nil, c[1], c[2], c[3], 1, "TOPRIGHT", "TOPRIGHT", 3, 3, nil, nil, 0, 0, 1, 4 },
		{ "edge", nil, c[1], c[2], c[3], 1, "BOTTOMRIGHT", "BOTTOMRIGHT", 3, -3, nil, nil, 0, 0, 1, 4 },
	}
end

local function Join(a, b)
	local t = {}
	for i = 1, table.getn(a) do
		table.insert(t, a[i])
	end
	for i = 1, table.getn(b) do
		table.insert(t, b[i])
	end
	return t
end

local STYLES = {
	{ -- 1 Classic Blizzard: gold frame, gold numbers
		name = "Classic Blizzard", h = 10, bg = { 0, 0, 0, 0.6 }, fill = "grad", empty = "solid",
		pieces = Edges(2, 1, GOLD, GOLD, GOLD, GOLD), padL = 3,
		number = { "left", 12, 1, 0.82, 0 }, timer = { "right", 8, 1, 0.82, 0 },
		marker = "line", markColor = { 1, 0.82, 0 }, markGlow = false, gap = 0,
	},
	{ -- 2 Glass tube: round, glossy shine
		name = "Glass tube", h = 10, bg = { 0, 0, 0, 0.55 }, fill = "grad", empty = "solid",
		pieces = Join(Caps(10, 0, 0, 0, 0.55), { { "top", "gloss", 1, 1, 1, 0.6, "TOPLEFT", "TOPLEFT", 0, 0, "BOTTOMRIGHT", "BOTTOMRIGHT", 0, 0 } }), padL = 6,
		number = { "left", 13, 1, 1, 1 }, timer = { "inside", 7, 1, 1, 1 },
		marker = "line", gap = 0,
	},
	{ -- 3 Neon: glowing lines, seconds above
		name = "Neon", h = 4, fill = "neon", empty = "outline", pieces = {}, padL = 2,
		number = { "left", 14, 1, 1, 1 }, timer = { "above", 8, "light" },
		marker = "line", markColor = WHITE, markExtra = 6, gap = 6,
	},
	{ -- 4 Armor blocks: one block per 60 absorb, timer underline
		name = "Armor blocks", h = 10, fill = "blocks", empty = "blocks", pieces = {}, padL = 2,
		number = { "left", 14, 1, 1, 1 }, timer = { "above", 8, 1, 1, 1 },
		marker = "under", gap = 8,
	},
	{ -- 5 Sci-fi HUD: corner brackets, scanlines, two digit seconds
		name = "Sci-fi HUD", h = 10, bg = { 0, 0.05, 0.08, 0.6 }, fill = "grad", over2 = "scan", empty = "solid",
		pieces = Brackets(10, CYAN), padL = 6,
		number = { "left", 13, CYAN[1], CYAN[2], CYAN[3] }, timer = { "right", 8, 1, 1, 1, "%02d" },
		marker = "line", gap = 0,
	},
	{ -- 6 Minimal: thin line, big number above
		name = "Minimal", h = 3, bg = { 0, 0, 0, 0.4 }, fill = "grad", empty = "solid", pieces = {}, padL = 0,
		number = { "above", 14, 1, 1, 1 }, timer = { "below", 7, 0.75, 0.75, 0.75 },
		marker = "line", markExtra = 4, gap = 6,
	},
	{ -- 7 Candy stripes: diagonal stripes, rounded
		name = "Candy stripes", h = 10, bg = { 0.05, 0.05, 0.05, 0.6 }, fill = "grad", over2 = "stripes", empty = "solid",
		pieces = Caps(10, 0.05, 0.05, 0.05, 0.6), padL = 6,
		number = { "left", 14, 1, 1, 1 }, timer = { "inside", 8, 1, 1, 1 },
		marker = "line", markColor = WHITE, markGlow = false, gap = 0,
	},
	{ -- 8 Metal: brushed steel frame, bevel
		name = "Metal", h = 10, bg = { 0, 0, 0, 0.85 }, bgPad = 1, fill = "grad", empty = "solid",
		pieces = Edges(3, 2, { 0.85, 0.85, 0.85 }, { 0.69, 0.69, 0.69 }, { 0.54, 0.54, 0.54 }, { 0.42, 0.42, 0.42 }), padL = 5,
		number = { "left", 12, 1, 1, 1 }, timer = { "right", 8, 1, 1, 1 },
		marker = "line", gap = 0,
	},
	{ -- 9 Floating glow: soft fade, numbers on top
		name = "Floating glow", h = 6, fill = "grad", empty = "solid", emptyAlpha = 0.3,
		pieces = { { "bg", "fade", 1, 1, 1, 1, "TOPLEFT", "TOPLEFT", -30, 14, "BOTTOMRIGHT", "BOTTOMRIGHT", 30, -10 } }, padL = 0,
		number = { "aboveCenter", 12, 1, 1, 1 }, timer = { "below", 7, 0.8, 0.8, 0.8 },
		marker = "line", markColor = WHITE, markGlow = false, markExtra = 2, gap = 0,
	},
	{ -- 10 Two-tier: absorb bar plus separate timer line under it
		name = "Two-tier", h = 10, bg = { 0, 0, 0, 0.6 }, fill = "grad", empty = "solid", pieces = {}, padL = 0,
		number = { "left", 14, 1, 1, 1 }, timer = { "right", 9, 1, 1, 1 },
		marker = "tier", gap = 2,
	},
	{ -- 11 Chevrons: arrow-shaped segments
		name = "Chevrons", h = 10, bg = { 0, 0, 0, 0.5 }, fill = "grad", empty = "solid", tip = true, pieces = {}, padL = 0,
		number = { "left", 14, 1, 1, 1 }, timer = { "inside", 7, 1, 1, 1 },
		marker = "line", gap = 7,
	},
	{ -- 12 Icon tabs: small shield-colored tab before each bar
		name = "Icon tabs", h = 10, bg = { 0, 0, 0, 0.6 }, fill = "grad", empty = "solid", tab = true, pieces = {}, padL = 0,
		number = { "left", 14, 1, 1, 1 }, timer = { "right", 8, 1, 1, 1 },
		marker = "line", gap = 3,
	},
}

-- Shields are kept by spell id.
local order = {}     -- spell ids in the order they were gained (left to right on the bar)
local info = {}      -- spell id -> { name, mask, mana, duration, color, mark, icon }
local active = {}    -- spell id -> starting absorb
local left = {}      -- spell id -> absorb left
local endTime = {}   -- spell id -> GetTime() when it runs out
local casterLevels = {} -- spell id -> level of the caster
local removing = {}  -- spell id -> seconds into its fade out
local gone = {}      -- spell id -> true when it faded and must be cleared after the fade out
local shownX = {}    -- spell id -> left edge of its slot
local shownW = {}    -- spell id -> width of its slot (its starting absorb)
local shownFill = {} -- spell id -> width of the colored part of its slot
local slideFrom = {} -- spell id -> shown absorb left when the slide started
local slideTime = {} -- spell id -> seconds into its slide
local segs = {}      -- spell id -> textures of its segment
local demo = {}      -- spell id -> true for the example shields shown while the settings window is open
local showTimer = true
local showIcons = false
local styleIndex = 1
local minimapX = -0.94 -- minimap button direction from the minimap center: lower left
local minimapY = -0.34
local pulseTime = 0
local locked = true
local style = STYLES[1]

-- Spell data ----------------------------------------------------------------------

-- Reads a spell's absorb effect from the client's spell data.
-- Returns nil when the spell does not absorb damage or has no time limit.
local function ReadShield(id)
	local effect = GetSpellRecField(id, "effect", 1)
	local aura = GetSpellRecField(id, "effectApplyAuraName", 1)
	local e
	for i = 1, 3 do
		if not e and effect[i] == EFFECT_APPLY_AURA and (aura[i] == AURA_SCHOOL_ABSORB or aura[i] == AURA_MANA_SHIELD) then
			e = i
		end
	end
	if not e then
		return nil
	end
	local duration = GetSpellDuration(id)
	if duration <= 0 then
		return nil
	end
	local name = GetSpellRecField(id, "name")
	local mask = GetSpellRecField(id, "effectMiscValue", 1)[e]
	local color = NAME_COLOR[name] or SCHOOL_COLOR[mask] or OTHER_COLOR
	local mark = MARK_COLOR[name]
	if not mark then
		mark = {}
		for k = 1, 3 do
			mark[k] = floor(color[k] * 0.55)
			mark[k + 3] = floor(color[k] + (color[k + 3] - color[k]) * 0.15)
		end
	end
	return {
		name = name,
		effect = e,
		mask = mask,
		mana = aura[e] == AURA_MANA_SHIELD,
		duration = duration / 1000,
		color = color,
		mark = mark,
		icon = GetSpellIconTexture(GetSpellRecField(id, "spellIconID")),
	}
end

-- Starting absorb of a shield, from its spell data and the caster's level.
-- A random amount (potions) starts at its highest value.
local function ShieldValue(id, casterLevel)
	local e = info[id].effect
	local base = GetSpellRecField(id, "effectBasePoints", 1)[e]
	local dieSides = GetSpellRecField(id, "effectDieSides", 1)[e]
	local perLevel = GetSpellRecField(id, "effectRealPointsPerLevel", 1)[e]
	local spellLevel = GetSpellRecField(id, "spellLevel")
	local maxLevel = GetSpellRecField(id, "maxLevel")
	local level = casterLevel
	if maxLevel > 0 and level > maxLevel then
		level = maxLevel
	end
	local value = base + dieSides
	if level > spellLevel then
		value = value + floor(perLevel * (level - spellLevel))
	end
	-- Talents that raise the amount (your own talents).
	local flat, percent = GetSpellModifiers(id, MOD_ALL_EFFECTS)
	if percent >= 100 then
		percent = percent - 100
	end
	value = floor((value + flat) * (100 + percent) / 100)
	return value
end

-- Bar --------------------------------------------------------------------------

local bar = CreateFrame("Frame", "ShieldsUpBar", UIParent)
bar:SetWidth(BAR_WIDTH)
bar:SetHeight(10)
bar:SetPoint("CENTER", UIParent, "CENTER", 0, -150)
bar:SetMovable(true)
bar:RegisterForDrag("LeftButton")
bar:Hide()

local bg = bar:CreateTexture(nil, "BACKGROUND")

-- Child frame so the time markers are drawn on top of the segments.
local lineFrame = CreateFrame("Frame", nil, bar)
lineFrame:SetAllPoints(bar)

-- Child frame of lineFrame so the numbers are drawn on top of the time markers.
local timerFrame = CreateFrame("Frame", nil, lineFrame)
timerFrame:SetAllPoints(bar)

local text = timerFrame:CreateFontString(nil, "OVERLAY")

-- Frame parts of the current style, kept to be used again by the next style.
local pieces = { bg = {}, top = {}, edge = {} }
local PIECE_PARENT = { bg = { bar, "BACKGROUND" }, top = { lineFrame, "ARTWORK" }, edge = { bar, "OVERLAY" } }

local function Light(c)
	return c[4] / 255, c[5] / 255, c[6] / 255
end

local function Dark(c)
	return c[1] / 255, c[2] / 255, c[3] / 255
end

-- Places a texture at x, y from the top left of the bar (y up is positive) and shows it.
local function Put(tex, x, y, w, h)
	tex:ClearAllPoints()
	tex:SetPoint("TOPLEFT", bar, "TOPLEFT", x, y)
	tex:SetWidth(w)
	tex:SetHeight(h)
	tex:Show()
end

-- Segments that are no longer used, kept to be used again.
local spare = {}

local function NewTexture(parent, layer)
	return parent:CreateTexture(nil, layer)
end

-- Sets a segment's textures and colors for the current style.
-- s.alpha keeps each texture's own strength, used by SetSegmentAlpha.
local function PaintSegment(id)
	local s = segs[id]
	local c = info[id].color
	local m = info[id].mark
	local st = style
	local h = st.h
	s.alpha = {}
	local function Strength(tex, a)
		s.alpha[tex] = a
		tex:SetAlpha(a)
	end
	-- The colored part.
	if st.fill == "blocks" then
		s.base:SetTexture(PATH .. "blocks")
		s.base:SetVertexColor(Light(c))
	elseif st.fill == "neon" then
		s.base:SetTexture(Light(c))
		s.base:SetVertexColor(1, 1, 1)
	else
		s.base:SetTexture(Dark(c))
		s.base:SetVertexColor(1, 1, 1)
	end
	s.base:SetTexCoord(0, 1, 0, 1)
	Strength(s.base, 1)
	s.over:SetVertexColor(Light(c))
	Strength(s.over, 1)
	if st.over2 then
		s.over2:SetTexture(PATH .. st.over2)
	end
	Strength(s.over2, 1)
	s.glow:SetVertexColor(Light(c))
	Strength(s.glow, 0.7)
	-- The emptied part.
	if st.empty == "blocks" then
		s.empty:SetTexture(PATH .. "blocks")
		s.empty:SetVertexColor(Dark(c))
		Strength(s.empty, 0.6)
	else
		s.empty:SetTexture(Dark(c))
		s.empty:SetVertexColor(1, 1, 1)
		s.empty:SetTexCoord(0, 1, 0, 1)
		Strength(s.empty, st.emptyAlpha or EMPTY_ALPHA)
	end
	for _, tex in ipairs({ s.eTop, s.eBot, s.eEnd }) do
		tex:SetTexture(Light(c))
		Strength(tex, 0.5)
	end
	-- Underline, timer line, chevron, tab and icon.
	s.track:SetTexture(Light(c))
	Strength(s.track, 0.35)
	s.tier:SetTexture(Light(c))
	Strength(s.tier, 0.9)
	s.tip:SetVertexColor(Light(c))
	Strength(s.tip, 1)
	Strength(s.chev, 0.7)
	s.tabB:SetTexture(Light(c))
	Strength(s.tabB, 1)
	s.tabI:SetTexture(Dark(c))
	Strength(s.tabI, 1)
	s.icon:SetTexture(info[id].icon)
	Strength(s.icon, 1)
	-- Time marker.
	local markH = h + (st.markExtra or 0)
	if st.marker == "under" then
		markH = 3
	end
	for k = 1, 7 do
		local mk = s.marks[k]
		if st.markColor then
			mk.tex:SetTexture(st.markColor[1], st.markColor[2], st.markColor[3])
		elseif mk.offset == 0 then
			mk.tex:SetTexture(m[1] / 255, m[2] / 255, m[3] / 255)
		else
			mk.tex:SetTexture(m[4] / 255, m[5] / 255, m[6] / 255)
		end
		mk.tex:SetHeight(markH)
		mk.on = st.marker ~= "tier" and (mk.offset == 0 or (st.markGlow ~= false and st.marker == "line"))
	end
	-- Seconds number.
	s.timer:SetFont(FONT, st.timer[2], FONT_FLAGS)
	if st.timer[3] == "light" then
		s.timer:SetTextColor(Light(c))
	else
		s.timer:SetTextColor(st.timer[3], st.timer[4], st.timer[5])
	end
	Strength(s.timer, 1)
end

-- Hides every texture of a segment.
local function HideSegment(s)
	for _, tex in ipairs(s.all) do
		tex:Hide()
	end
	for k = 1, 7 do
		s.marks[k].tex:Hide()
	end
	s.timer:Hide()
end

-- Gives a shield its segment textures in its own colors.
local function MakeSegment(id)
	local s = table.remove(spare)
	if not s then
		s = {}
		s.glow = NewTexture(bar, "BACKGROUND")
		s.glow:SetTexture(PATH .. "glow")
		s.base = NewTexture(bar, "BORDER")
		s.empty = NewTexture(bar, "BORDER")
		s.over = NewTexture(bar, "ARTWORK")
		s.over:SetTexture(PATH .. "diagonal")
		s.over2 = NewTexture(bar, "OVERLAY")
		s.eTop = NewTexture(bar, "ARTWORK")
		s.eBot = NewTexture(bar, "ARTWORK")
		s.eEnd = NewTexture(bar, "ARTWORK")
		s.track = NewTexture(bar, "ARTWORK")
		s.tier = NewTexture(bar, "ARTWORK")
		s.tip = NewTexture(bar, "ARTWORK")
		s.tip:SetTexture(PATH .. "tip")
		s.chev = NewTexture(bar, "ARTWORK")
		s.chev:SetTexture(PATH .. "chev")
		s.tabB = NewTexture(bar, "ARTWORK")
		s.tabI = NewTexture(bar, "OVERLAY")
		s.icon = NewTexture(bar, "OVERLAY")
		s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		s.all = { s.glow, s.base, s.empty, s.over, s.over2, s.eTop, s.eBot, s.eEnd, s.track, s.tier, s.tip, s.chev, s.tabB, s.tabI, s.icon }
		s.marks = {}
		for offset = -3, 3 do
			local mark = lineFrame:CreateTexture(nil, "OVERLAY")
			mark:SetWidth(1)
			local strength = 1
			if offset ~= 0 then
				strength = MARK_GLOW[abs(offset)]
			end
			s.marks[offset + 4] = { tex = mark, offset = offset, strength = strength }
		end
		s.timer = timerFrame:CreateFontString(nil, "OVERLAY")
	end
	segs[id] = s
	PaintSegment(id)
	HideSegment(s)
end

-- Absorb left as shown: slides from the old to the new value, fast at the start, slow at the end.
local function ShownLeft(id)
	if slideTime[id] and left[id] then
		local p = 1 - slideTime[id] / SLIDE_TIME
		return left[id] + (slideFrom[id] - left[id]) * p * p
	end
	return left[id]
end

-- Width of the icon or tab in front of each slot (0 when there is none).
local function LeadWidth()
	if showIcons then
		local iw = style.h
		if iw < ICON_MIN then
			iw = ICON_MIN
		end
		return iw + 1, iw
	elseif style.tab then
		return style.h + 1, style.h
	end
	return 0, 0
end

-- Draws one slot: sx = left edge of the slot, w = slot width, fill = width of the colored part.
local function PlaceSegment(id, sx, w, fill)
	local s = segs[id]
	local st = style
	local h = st.h
	local lead, iw = LeadWidth()
	HideSegment(s)
	-- Colored part.
	if fill > 0.01 then
		Put(s.base, sx, 0, fill, h)
		if st.fill == "blocks" then
			s.base:SetTexCoord(0, fill / PAT_WIDTH, 0, h / TEX_HEIGHT)
		elseif st.fill == "neon" then
			Put(s.glow, sx - 2, 6, fill + 4, h + 12)
		else
			-- The gradient texture is TEX_WIDTH wide: a wider slot stretches it over the slot.
			local texW = TEX_WIDTH
			if w > texW then
				texW = w
			end
			Put(s.over, sx, 0, fill, h)
			s.over:SetTexCoord(0, fill / texW, 0, h / TEX_HEIGHT)
		end
		if st.over2 then
			Put(s.over2, sx, 0, fill, h)
			s.over2:SetTexCoord(0, fill / PAT_WIDTH, 0, h / TEX_HEIGHT)
		end
	end
	-- Emptied part.
	if w - fill > 0.5 then
		if st.empty == "outline" then
			Put(s.eTop, sx + fill, 0, w - fill, 1)
			Put(s.eBot, sx + fill, 1 - h, w - fill, 1)
		else
			Put(s.empty, sx + fill, 0, w - fill, h)
			if st.empty == "blocks" then
				s.empty:SetTexCoord(fill / PAT_WIDTH, w / PAT_WIDTH, 0, h / TEX_HEIGHT)
			end
		end
	end
	if st.empty == "outline" then
		Put(s.eEnd, sx + w - 1, 0, 1, h)
	end
	-- Icon or tab in front of the slot.
	if showIcons then
		Put(s.icon, sx - lead, (iw - h) / 2, iw, iw)
	elseif st.tab then
		Put(s.tabB, sx - lead, 0, h, h)
		Put(s.tabI, sx - lead + 2, -2, h - 4, h - 4)
	end
	-- Chevron: arrow tip at the end of the colored part, ">" at the end of the slot.
	if st.tip then
		if fill > 0.01 then
			Put(s.tip, sx + fill, 0, ceil(h / 2) + 1, h)
		end
		Put(s.chev, sx + w + 1, 0, 6, h)
	end
	-- Timer underline and timer line.
	if st.marker == "under" then
		Put(s.track, sx, -(h + 2), w, 1)
	elseif st.marker == "tier" then
		Put(s.tier, sx, -(h + 1), w, 2)
	end
	for k = 1, 7 do
		if s.marks[k].on then
			s.marks[k].tex:Show()
		end
	end
	-- Seconds number.
	local pos = st.timer[1]
	s.timer:ClearAllPoints()
	if pos == "inside" then
		s.timer:SetPoint("LEFT", bar, "TOPLEFT", sx + TIMER_OFFSET, -h / 2)
	elseif pos == "right" then
		s.timer:SetPoint("RIGHT", bar, "TOPLEFT", sx + w - 2, -h / 2)
	elseif pos == "above" then
		s.timer:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", sx, 2)
	elseif pos == "below" then
		s.timer:SetPoint("TOPLEFT", bar, "TOPLEFT", sx, -(h + 2))
	else
		s.timer:SetPoint("BOTTOMRIGHT", bar, "TOPLEFT", sx + w, 2)
	end
	if showTimer then
		s.timer:Show()
	end
end

local function Update()
	local total = 0
	local totalLeft = 0
	for i = 1, table.getn(order) do
		total = total + (active[order[i]] or 0)
		totalLeft = totalLeft + (ShownLeft(order[i]) or 0)
	end

	local lead = LeadWidth()
	local x = 0
	for i = 1, table.getn(order) do
		local id = order[i]
		local s = segs[id]
		local v = ShownLeft(id)
		local w, fill
		if removing[id] then
			w = shownW[id]
			fill = shownFill[id]
		elseif v and v > 0 then
			w = active[id] / ABSORB_PER_PIXEL
			fill = w * v / active[id]
		end
		if i > 1 then
			x = x + style.gap
		end
		if w then
			shownX[id] = x + lead
			shownW[id] = w
			shownFill[id] = fill
			PlaceSegment(id, x + lead, w, fill)
			x = x + lead + w
		else
			HideSegment(s)
			if active[id] then
				PlaceSegment(id, x + lead, active[id] / ABSORB_PER_PIXEL, 0)
				for k = 1, 7 do
					s.marks[k].tex:Hide()
				end
				s.timer:Hide()
				x = x + lead + active[id] / ABSORB_PER_PIXEL
			end
			shownW[id] = nil
			shownFill[id] = nil
		end
	end

	if total > 0 then
		bar:SetWidth(x)
		text:SetText(floor(totalLeft + 0.5))
		bar:Show()
	else
		bar:SetWidth(BAR_WIDTH)
		text:SetText("")
		if locked then
			bar:Hide()
		end
	end
end

-- Sets the look of the whole bar for the current style and redraws every segment.
local function ApplyStyle()
	local st = style
	bar:SetHeight(st.h)
	if st.bg then
		local p = st.bgPad or 0
		bg:ClearAllPoints()
		bg:SetPoint("TOPLEFT", bar, "TOPLEFT", -p, p)
		bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", p, -p)
		bg:SetTexture(st.bg[1], st.bg[2], st.bg[3], st.bg[4])
		bg:Show()
	else
		bg:Hide()
	end
	-- Frame parts.
	for layer, list in pairs(pieces) do
		for i = 1, table.getn(list) do
			list[i]:Hide()
		end
	end
	local used = { bg = 0, top = 0, edge = 0 }
	for i = 1, table.getn(st.pieces) do
		local p = st.pieces[i]
		local layer = p[1]
		used[layer] = used[layer] + 1
		local tex = pieces[layer][used[layer]]
		if not tex then
			tex = PIECE_PARENT[layer][1]:CreateTexture(nil, PIECE_PARENT[layer][2])
			pieces[layer][used[layer]] = tex
		end
		if p[2] then
			tex:SetTexture(PATH .. p[2])
			tex:SetVertexColor(p[3], p[4], p[5])
			tex:SetAlpha(p[6])
		else
			tex:SetTexture(p[3], p[4], p[5])
			tex:SetVertexColor(1, 1, 1)
			tex:SetAlpha(p[6])
		end
		if p[17] then
			tex:SetTexCoord(p[17][1], p[17][2], p[17][3], p[17][4])
		else
			tex:SetTexCoord(0, 1, 0, 1)
		end
		tex:ClearAllPoints()
		tex:SetPoint(p[7], bar, p[8], p[9], p[10])
		if p[11] then
			tex:SetPoint(p[11], bar, p[12], p[13], p[14])
		end
		if p[15] then
			tex:SetHeight(p[15])
		end
		if p[16] then
			tex:SetWidth(p[16])
		end
		tex:Show()
	end
	-- Total number.
	text:SetFont(FONT, st.number[2], FONT_FLAGS)
	text:SetTextColor(st.number[3], st.number[4], st.number[5])
	text:ClearAllPoints()
	if st.number[1] == "left" then
		text:SetPoint("RIGHT", bar, "LEFT", -3 - st.padL, 0)
	elseif st.number[1] == "above" then
		text:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, 3)
	else
		text:SetPoint("BOTTOM", bar, "TOP", 0, 3)
	end
	for id in pairs(segs) do
		PaintSegment(id)
	end
	Update()
end

local function SetSegmentAlpha(id, alpha)
	local s = segs[id]
	for tex, a in pairs(s.alpha) do
		tex:SetAlpha(a * alpha)
	end
	for k = 1, 7 do
		s.marks[k].tex:SetAlpha(s.marks[k].strength * alpha)
	end
end

-- Takes a shield out of the order list.
local function TakeOut(id)
	for i = table.getn(order), 1, -1 do
		if order[i] == id then
			table.remove(order, i)
		end
	end
end

-- Clears a shield completely and keeps its segment for later use.
local function Clear(id)
	if segs[id] then
		SetSegmentAlpha(id, 1)
		HideSegment(segs[id])
		table.insert(spare, segs[id])
		segs[id] = nil
	end
	TakeOut(id)
	active[id] = nil
	left[id] = nil
	endTime[id] = nil
	removing[id] = nil
	gone[id] = nil
	demo[id] = nil
	shownX[id] = nil
	shownW[id] = nil
	shownFill[id] = nil
	slideFrom[id] = nil
	slideTime[id] = nil
end

-- Ticker: a hidden frame whose OnUpdate only runs while it is shown,
-- and it is shown only while at least one shield is up or fading out.
-- It moves the markers, sets the timers, pulses and fades the segments.
local ticker = CreateFrame("Frame", nil, bar)
ticker:Hide()
ticker:SetScript("OnUpdate", function()
	pulseTime = pulseTime + arg1
	if pulseTime >= 2 * PULSE_HALF then
		pulseTime = pulseTime - 2 * PULSE_HALF
	end
	local pulse
	if pulseTime < PULSE_HALF then
		pulse = 1 - (1 - PULSE_LOW) * pulseTime / PULSE_HALF
	else
		pulse = PULSE_LOW + (1 - PULSE_LOW) * (pulseTime - PULSE_HALF) / PULSE_HALF
	end
	local now = GetTime()
	local any = false
	local changed = false
	local h = style.h
	local markY = -h / 2
	if style.marker == "under" then
		markY = -(h + 2) - 0.5
	end
	-- Backwards, because Clear takes shields out of the order list.
	for i = table.getn(order), 1, -1 do
		local id = order[i]
		local s = segs[id]
		if removing[id] then
			any = true
			removing[id] = removing[id] + arg1
			if removing[id] >= REMOVE_TIME then
				if gone[id] then
					Clear(id)
				else
					removing[id] = nil
					SetSegmentAlpha(id, 1)
				end
				changed = true
			else
				SetSegmentAlpha(id, 1 - removing[id] / REMOVE_TIME)
			end
		elseif active[id] then
			any = true
			if slideTime[id] then
				slideTime[id] = slideTime[id] + arg1
				if slideTime[id] >= SLIDE_TIME then
					slideTime[id] = nil
				end
				changed = true
			end
			local duration = info[id].duration
			-- The example shields start over when their time runs out.
			if demo[id] and endTime[id] <= now then
				endTime[id] = now + duration
			end
			local timeLeft = endTime[id] - now
			if timeLeft < 0 then
				timeLeft = 0
			end
			if timeLeft > duration then
				timeLeft = duration
			end
			if shownW[id] then
				local pos = shownX[id] + shownW[id] * timeLeft / duration
				for k = 1, 7 do
					s.marks[k].tex:ClearAllPoints()
					s.marks[k].tex:SetPoint("CENTER", bar, "TOPLEFT", pos + s.marks[k].offset, markY)
				end
				if style.marker == "tier" then
					local tw = shownW[id] * timeLeft / duration
					if tw > 0.01 then
						s.tier:SetWidth(tw)
						s.tier:Show()
					else
						s.tier:Hide()
					end
				end
				s.timer:SetText(string.format(style.timer[6] or "%d", ceil(timeLeft)))
			end
			if timeLeft <= WARN_TIME then
				SetSegmentAlpha(id, pulse)
			else
				SetSegmentAlpha(id, 1)
			end
		end
	end
	if changed then
		Update()
	end
	if not any then
		this:Hide()
	end
end)

-- Starts the fade out of a segment that is shown.
local function StartRemove(id)
	if shownW[id] and not removing[id] then
		removing[id] = 0
		ticker:Show()
	end
end

-- Takes an absorbed amount off the shields that take this school:
-- first the absorb shields in the order they were gained, then mana shields.
local function Absorb(school, amount)
	local bit = 1
	for i = 1, school do
		bit = bit * 2
	end
	for pass = 1, 2 do
		local mana = pass == 2
		for i = 1, table.getn(order) do
			local id = order[i]
			if left[id] and amount > 0 and info[id].mana == mana and math.mod(floor(info[id].mask / bit), 2) == 1 then
				local take = amount
				if take > left[id] then
					take = left[id]
				end
				slideFrom[id] = ShownLeft(id)
				slideTime[id] = 0
				ticker:Show()
				left[id] = left[id] - take
				amount = amount - take
				if left[id] == 0 then
					slideTime[id] = nil
					StartRemove(id)
				end
			end
		end
	end
	Update()
	return amount
end

-- Melee hits: nampower gives the absorbed amount but not the school, the combat log line gives the school.
-- Each absorbed melee hit waits here until its combat log line names the attacker and the school.
local pending = {}     -- { name, amount, time } in the order they came
local meleeSchool = {} -- attacker name -> school of its last melee line
local schoolOf = {}    -- lower case school word -> school number
local HIT, HIT_SCHOOL, FULL, hitFmt, schoolFmt, critFmt, critSchoolFmt, fullFmt

-- Turns a client format string into a Lua pattern: %s -> (.-), %d -> (%d+).
local function Pattern(fmt)
	fmt = string.gsub(fmt, "([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
	fmt = string.gsub(fmt, "%%s", "(.-)")
	fmt = string.gsub(fmt, "%%d", "(%%d+)")
	return "^" .. fmt
end

-- Builds the patterns again when the client strings have changed (other addons can rewrite them).
local function BuildPatterns()
	if hitFmt == COMBATHITOTHERSELF and schoolFmt == COMBATHITSCHOOLOTHERSELF and critFmt == COMBATHITCRITOTHERSELF
		and critSchoolFmt == COMBATHITCRITSCHOOLOTHERSELF and fullFmt == VSABSORBOTHERSELF then
		return
	end
	hitFmt = COMBATHITOTHERSELF
	schoolFmt = COMBATHITSCHOOLOTHERSELF
	critFmt = COMBATHITCRITOTHERSELF
	critSchoolFmt = COMBATHITCRITSCHOOLOTHERSELF
	fullFmt = VSABSORBOTHERSELF
	HIT = { Pattern(hitFmt), Pattern(critFmt) }
	HIT_SCHOOL = { Pattern(schoolFmt), Pattern(critSchoolFmt) }
	FULL = Pattern(fullFmt)
	for i = 0, 6 do
		schoolOf[string.lower(getglobal("SPELL_SCHOOL" .. i .. "_CAP"))] = i
	end
end

-- Takes a melee absorb off the shields. With the school unknown: Physical first, then the other schools.
local function AbsorbMelee(name, amount, school)
	if not school then
		school = meleeSchool[name]
	end
	if school then
		Absorb(school, amount)
	else
		for s = 0, 6 do
			if amount > 0 then
				amount = Absorb(s, amount)
			end
		end
	end
end

-- A melee line aimed at you: finds its attacker's waiting hit and takes it off with the line's school.
local function MeleeLine(msg)
	BuildPatterns()
	local name, school, word
	for i = 1, 2 do
		local _, _, n, _, w = string.find(msg, HIT_SCHOOL[i])
		if n then
			name = n
			word = w
		end
	end
	if name then
		school = schoolOf[string.lower(word)]
	else
		for i = 1, 2 do
			local _, _, n = string.find(msg, HIT[i])
			if n then
				name = n
				school = 0
			end
		end
	end
	if not name then
		local _, _, n = string.find(msg, FULL)
		name = n
	end
	if not name then
		return
	end
	if school then
		meleeSchool[name] = school
	end
	for i = 1, table.getn(pending) do
		if pending[i][1] == name then
			local amount = pending[i][2]
			table.remove(pending, i)
			AbsorbMelee(name, amount, school)
			return
		end
	end
end

-- A waiting hit whose line did not come within 2 seconds is taken off without it.
local pendingFrame = CreateFrame("Frame", nil, bar)
pendingFrame:Hide()
pendingFrame:SetScript("OnUpdate", function()
	local now = GetTime()
	while pending[1] and now - pending[1][3] > 2 do
		local p = table.remove(pending, 1)
		AbsorbMelee(p[1], p[2])
	end
	if not pending[1] then
		pendingFrame:Hide()
	end
end)

-- Example shields shown while the settings window is open and no shield is up.
local DEMO = { { 11426, 0.7, 0.6 }, { 1463, 0.45, 0.4 }, { 543, 0.2, 0.5 } } -- Ice Barrier, Mana Shield, Fire Ward: spell id, absorb left, time left

local function StopDemo()
	local had = false
	for id in pairs(demo) do
		Clear(id)
		had = true
	end
	if had then
		Update()
	end
end

local function StartDemo()
	if table.getn(order) > 0 then
		return
	end
	for i = 1, table.getn(DEMO) do
		local id = DEMO[i][1]
		local data = ReadShield(id)
		if data then
			info[id] = data
			MakeSegment(id)
			table.insert(order, id)
			demo[id] = true
			active[id] = ShieldValue(id, UnitLevel("player"))
			left[id] = floor(active[id] * DEMO[i][2])
			endTime[id] = GetTime() + data.duration * DEMO[i][3]
		end
	end
	Update()
	ticker:Show()
end

-- Starts a shield at full with a new timer, at the right end of the bar.
-- remainingMs: time left on the buff in milliseconds.
local function StartShield(id, casterLevel, remainingMs)
	local data = info[id] or ReadShield(id)
	if not data then
		return
	end
	StopDemo()
	Clear(id)
	info[id] = data
	MakeSegment(id)
	table.insert(order, id)
	casterLevels[id] = casterLevel
	active[id] = ShieldValue(id, casterLevel)
	left[id] = active[id]
	endTime[id] = GetTime() + remainingMs / 1000
	Update()
	ticker:Show()
end

-- Removes a shield that faded or broke.
local function EndShield(id)
	if not active[id] or demo[id] then
		return
	end
	if removing[id] then
		gone[id] = true
	elseif shownW[id] then
		gone[id] = true
		StartRemove(id)
	else
		Clear(id)
		Update()
	end
end

-- Saved settings: position, timers, lock, style, icons, minimap button direction.
local function Save()
	ShieldsUpDB = ShieldsUpDB or {}
	ShieldsUpDB[5] = showTimer
	ShieldsUpDB[6] = locked
	ShieldsUpDB[7] = styleIndex
	ShieldsUpDB[8] = showIcons
	ShieldsUpDB[9] = minimapX
	ShieldsUpDB[10] = minimapY
end

bar:SetScript("OnDragStart", function()
	this:StartMoving()
end)

bar:SetScript("OnDragStop", function()
	this:StopMovingOrSizing()
	-- Saved by the left edge, so the bar grows to the right.
	Save()
	ShieldsUpDB[1] = "TOPLEFT"
	ShieldsUpDB[2] = "BOTTOMLEFT"
	ShieldsUpDB[3] = this:GetLeft()
	ShieldsUpDB[4] = this:GetTop()
	this:ClearAllPoints()
	this:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", ShieldsUpDB[3], ShieldsUpDB[4])
end)

-- Settings window ------------------------------------------------------------------

local CARD_W = 186
local CARD_H = 46
local CARD_GAP = 8
local COLUMNS = 3
local WIN_W = 16 + COLUMNS * CARD_W + (COLUMNS - 1) * CARD_GAP + 16
local ACCENT = { 0.31, 0.72, 0.94 }

local function Solid(parent, layer, r, g, b, a)
	local t = parent:CreateTexture(nil, layer)
	t:SetTexture(r, g, b, a or 1)
	return t
end

local function Label(parent, size, r, g, b)
	local f = parent:CreateFontString(nil, "OVERLAY")
	f:SetFont(FONT, size)
	f:SetTextColor(r, g, b)
	return f
end

local win = CreateFrame("Frame", "ShieldsUpSettings", UIParent)
win:SetWidth(WIN_W)
win:SetHeight(64 + 4 * (CARD_H + 6) + 58)
-- Near the top of the screen, so the bar (by default below the center) stays visible as a live preview.
win:SetPoint("TOP", UIParent, "TOP", 0, -80)
win:SetFrameStrata("DIALOG")
win:SetMovable(true)
win:EnableMouse(true)
win:RegisterForDrag("LeftButton")
win:SetScript("OnDragStart", function() this:StartMoving() end)
win:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
win:Hide()
-- Escape closes the window.
table.insert(UISpecialFrames, "ShieldsUpSettings")

-- Background, 1 pixel border, header.
local winBg = Solid(win, "BACKGROUND", 0.094, 0.11, 0.15, 0.97)
winBg:SetAllPoints(win)
local bTop = Solid(win, "BORDER", 0.17, 0.2, 0.25)
bTop:SetPoint("TOPLEFT", win, "TOPLEFT", 0, 0)
bTop:SetPoint("TOPRIGHT", win, "TOPRIGHT", 0, 0)
bTop:SetHeight(1)
local bBot = Solid(win, "BORDER", 0.17, 0.2, 0.25)
bBot:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 0, 0)
bBot:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", 0, 0)
bBot:SetHeight(1)
local bLeft = Solid(win, "BORDER", 0.17, 0.2, 0.25)
bLeft:SetPoint("TOPLEFT", win, "TOPLEFT", 0, 0)
bLeft:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 0, 0)
bLeft:SetWidth(1)
local bRight = Solid(win, "BORDER", 0.17, 0.2, 0.25)
bRight:SetPoint("TOPRIGHT", win, "TOPRIGHT", 0, 0)
bRight:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", 0, 0)
bRight:SetWidth(1)
local header = Solid(win, "BORDER", 0.067, 0.078, 0.11)
header:SetPoint("TOPLEFT", win, "TOPLEFT", 1, -1)
header:SetPoint("TOPRIGHT", win, "TOPRIGHT", -1, -1)
header:SetHeight(35)

local title = Label(win, 16, 1, 1, 1)
title:SetPoint("LEFT", win, "TOPLEFT", 16, -18)
title:SetText("ShieldsUp")
local subtitle = Label(win, 13, 0.6, 0.63, 0.7)
subtitle:SetPoint("LEFT", title, "RIGHT", 8, -1)
subtitle:SetText("settings")

-- Close button (X).
local close = CreateFrame("Button", nil, win)
close:SetWidth(24)
close:SetHeight(24)
close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -8, -6)
local closeText = Label(close, 15, 0.75, 0.77, 0.82)
closeText:SetPoint("CENTER", close, "CENTER", 0, 0)
closeText:SetText("X")
close:SetScript("OnEnter", function() closeText:SetTextColor(1, 1, 1) end)
close:SetScript("OnLeave", function() closeText:SetTextColor(0.75, 0.77, 0.82) end)
close:SetScript("OnClick", function() win:Hide() end)

local section = Label(win, 13, 0.85, 0.87, 0.9)
section:SetPoint("TOPLEFT", win, "TOPLEFT", 16, -46)
section:SetText("Bar style")

-- Style cards: a picture of the style and its name. Click = use that style now.
local cards = {}

-- The chosen card gets a 2 pixel accent border (its own textures, drawn on top of the card).
local function MarkSelected()
	for i = 1, table.getn(cards) do
		for k = 1, 4 do
			if i == styleIndex then
				cards[i].border[k]:Show()
			else
				cards[i].border[k]:Hide()
			end
		end
		if i == styleIndex then
			cards[i].name:SetTextColor(1, 1, 1)
		else
			cards[i].name:SetTextColor(0.75, 0.77, 0.82)
		end
	end
end

for i = 1, table.getn(STYLES) do
	local c = CreateFrame("Button", nil, win)
	c:SetWidth(CARD_W)
	c:SetHeight(CARD_H)
	local col = math.mod(i - 1, COLUMNS)
	local row = floor((i - 1) / COLUMNS)
	c:SetPoint("TOPLEFT", win, "TOPLEFT", 16 + col * (CARD_W + CARD_GAP), -(64 + row * (CARD_H + 6)))
	c.bg = Solid(c, "BACKGROUND", 0.118, 0.137, 0.188)
	c.bg:SetAllPoints(c)
	local pic = c:CreateTexture(nil, "ARTWORK")
	pic:SetTexture(PATH .. "style" .. i)
	pic:SetWidth(176)
	pic:SetHeight(22)
	pic:SetPoint("TOP", c, "TOP", 0, -5)
	c.name = Label(c, 11, 0.75, 0.77, 0.82)
	c.name:SetPoint("TOPLEFT", c, "TOPLEFT", 8, -31)
	c.border = {}
	for k = 1, 4 do
		c.border[k] = Solid(c, "OVERLAY", ACCENT[1], ACCENT[2], ACCENT[3])
	end
	c.border[1]:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
	c.border[1]:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, 0)
	c.border[1]:SetHeight(2)
	c.border[2]:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 0, 0)
	c.border[2]:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 0, 0)
	c.border[2]:SetHeight(2)
	c.border[3]:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
	c.border[3]:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 0, 0)
	c.border[3]:SetWidth(2)
	c.border[4]:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, 0)
	c.border[4]:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 0, 0)
	c.border[4]:SetWidth(2)
	c.name:SetText(i .. "  " .. STYLES[i].name)
	c.index = i
	c:SetScript("OnEnter", function() this.bg:SetTexture(0.15, 0.17, 0.23) end)
	c:SetScript("OnLeave", function() this.bg:SetTexture(0.118, 0.137, 0.188) end)
	c:SetScript("OnClick", function()
		styleIndex = this.index
		style = STYLES[styleIndex]
		Save()
		ApplyStyle()
		MarkSelected()
	end)
	cards[i] = c
end

local line = Solid(win, "ARTWORK", 0.17, 0.2, 0.25)
line:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 16, 52)
line:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -16, 52)
line:SetHeight(1)

-- On/off switches.
local switches = {}

local function Switch(x, label, get, set)
	local b = CreateFrame("Button", nil, win)
	b:SetHeight(20)
	b:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", x, 18)
	b.knob = b:CreateTexture(nil, "ARTWORK")
	b.knob:SetWidth(32)
	b.knob:SetHeight(16)
	b.knob:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.label = Label(b, 13, 0.9, 0.91, 0.94)
	b.label:SetPoint("LEFT", b.knob, "RIGHT", 8, 0)
	b.label:SetText(label)
	b:SetWidth(32 + 8 + b.label:GetStringWidth())
	b.get = get
	b.set = set
	b.Refresh = function()
		if b.get() then
			b.knob:SetTexture(PATH .. "switch_on")
		else
			b.knob:SetTexture(PATH .. "switch_off")
		end
	end
	b:SetScript("OnClick", function()
		this.set(not this.get())
		Save()
		this.Refresh()
	end)
	table.insert(switches, b)
	return b
end

Switch(16, "Lock bar in place",
	function() return locked end,
	function(v)
		locked = v
		bar:EnableMouse(not locked)
		if not locked then
			bar:Show()
		end
		Update()
	end)
Switch(196, "Show timers",
	function() return showTimer end,
	function(v)
		showTimer = v
		Update()
	end)
Switch(346, "Show icons",
	function() return showIcons end,
	function(v)
		showIcons = v
		Update()
	end)

-- Close button.
local done = CreateFrame("Button", nil, win)
done:SetWidth(100)
done:SetHeight(28)
done:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -16, 14)
done.bg = Solid(done, "BACKGROUND", 0.15, 0.17, 0.23)
done.bg:SetAllPoints(done)
local doneEdge = Solid(done, "BORDER", 0.3, 0.33, 0.4)
doneEdge:SetPoint("TOPLEFT", done, "TOPLEFT", 0, 0)
doneEdge:SetPoint("BOTTOMRIGHT", done, "BOTTOMRIGHT", 0, 0)
local doneInner = Solid(done, "ARTWORK", 0.15, 0.17, 0.23)
doneInner:SetPoint("TOPLEFT", done, "TOPLEFT", 1, -1)
doneInner:SetPoint("BOTTOMRIGHT", done, "BOTTOMRIGHT", -1, 1)
local doneText = Label(done, 13, 1, 1, 1)
doneText:SetPoint("CENTER", done, "CENTER", 0, 0)
doneText:SetText("Close")
done:SetScript("OnEnter", function() doneInner:SetTexture(0.2, 0.23, 0.3) end)
done:SetScript("OnLeave", function() doneInner:SetTexture(0.15, 0.17, 0.23) end)
done:SetScript("OnClick", function() win:Hide() end)

-- While the window is open the bar shows example shields when no shield is up.
win:SetScript("OnShow", function()
	MarkSelected()
	for i = 1, table.getn(switches) do
		switches[i].Refresh()
	end
	StartDemo()
end)
win:SetScript("OnHide", function()
	StopDemo()
end)

-- Minimap button: click opens or closes the settings, drag moves it around the minimap.
local MINIMAP_RADIUS = 80

local mini = CreateFrame("Button", "ShieldsUpMinimapButton", Minimap)
-- Sizes copied from the 1.12.1 tracking button (FrameXML Minimap.xml, MiniMapTrackingFrame).
mini:SetWidth(33)
mini:SetHeight(33)
mini:SetFrameStrata("MEDIUM")
mini:SetFrameLevel(8)
mini:RegisterForClicks("LeftButtonUp")
mini:RegisterForDrag("LeftButton")
mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local miniIcon = mini:CreateTexture(nil, "BACKGROUND")
miniIcon:SetWidth(26)
miniIcon:SetHeight(26)
miniIcon:SetPoint("TOPLEFT", mini, "TOPLEFT", 7, -6)
miniIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
local miniBorder = mini:CreateTexture(nil, "OVERLAY")
miniBorder:SetWidth(64)
miniBorder:SetHeight(64)
miniBorder:SetPoint("TOPLEFT", mini, "TOPLEFT", 0, 0)
miniBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

-- The button's place is kept as a direction from the minimap center (x, y of length 1),
-- so no angle math is needed.
local function PlaceMinimapButton()
	mini:ClearAllPoints()
	mini:SetPoint("CENTER", Minimap, "CENTER", MINIMAP_RADIUS * minimapX, MINIMAP_RADIUS * minimapY)
end

local function DragMinimapButton()
	local mx, my = Minimap:GetCenter()
	local cx, cy = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	local dx = cx / scale - mx
	local dy = cy / scale - my
	local len = math.sqrt(dx * dx + dy * dy)
	if len > 0 then
		minimapX = dx / len
		minimapY = dy / len
		PlaceMinimapButton()
	end
end

mini:SetScript("OnDragStart", function()
	this:SetScript("OnUpdate", DragMinimapButton)
end)
mini:SetScript("OnDragStop", function()
	this:SetScript("OnUpdate", nil)
	Save()
end)
mini:SetScript("OnClick", function()
	if win:IsShown() then
		win:Hide()
	else
		win:Show()
	end
end)
mini:SetScript("OnEnter", function()
	GameTooltip:SetOwner(this, "ANCHOR_LEFT")
	GameTooltip:SetText("ShieldsUp")
	GameTooltip:AddLine("Click: settings", 1, 1, 1)
	GameTooltip:AddLine("Drag: move this button", 1, 1, 1)
	GameTooltip:Show()
end)
mini:SetScript("OnLeave", function()
	GameTooltip:Hide()
end)

-- Events ------------------------------------------------------------------------------

bar:RegisterEvent("VARIABLES_LOADED")
-- nampower events:
-- buffs on you (arg3 = spell id, arg5 = caster level, arg6 = aura slot),
-- a buff on you renewed (arg1 = aura slot, arg2 = new duration in ms, arg4 = spell id),
-- melee hits (arg2 = target, arg8 = total absorbed)
-- and spell hits (arg1 = target, arg5 = "absorb,block,resist", arg7 = school).
bar:RegisterEvent("BUFF_ADDED_SELF")
bar:RegisterEvent("BUFF_REMOVED_SELF")
bar:RegisterEvent("BUFF_UPDATE_DURATION_SELF")
bar:RegisterEvent("AUTO_ATTACK_OTHER")
bar:RegisterEvent("SPELL_DAMAGE_EVENT_OTHER")
-- environmental damage on you (arg2 = type, arg4 = absorbed)
-- and the combat log lines of melee hits on you (they carry the school).
bar:RegisterEvent("ENVIRONMENTAL_DMG_SELF")
bar:RegisterEvent("CHAT_MSG_COMBAT_CREATURE_VS_SELF_HITS")
bar:RegisterEvent("CHAT_MSG_COMBAT_HOSTILEPLAYER_HITS")
bar:RegisterEvent("CHAT_MSG_COMBAT_FRIENDLYPLAYER_HITS")
bar:RegisterEvent("CHAT_MSG_COMBAT_PARTY_HITS")

bar:SetScript("OnEvent", function()
	if event == "VARIABLES_LOADED" then
		DEFAULT_CHAT_FRAME:AddMessage("ShieldsUp: settings on the minimap button, /su l lock, /su t timer")
		-- nampower 4.5.0 and later sends melee hits to addons that register AUTO_ATTACK_OTHER,
		-- so ShieldsUp leaves nampower's settings (NP_EnableAutoAttackEvents) alone.
		if ShieldsUpDB then
			if ShieldsUpDB[1] then
				bar:ClearAllPoints()
				bar:SetPoint(ShieldsUpDB[1], UIParent, ShieldsUpDB[2], ShieldsUpDB[3], ShieldsUpDB[4])
			end
			if ShieldsUpDB[5] ~= nil then
				showTimer = ShieldsUpDB[5]
			end
			if ShieldsUpDB[6] ~= nil then
				locked = ShieldsUpDB[6]
			end
			if ShieldsUpDB[7] and STYLES[ShieldsUpDB[7]] then
				styleIndex = ShieldsUpDB[7]
			end
			if ShieldsUpDB[8] ~= nil then
				showIcons = ShieldsUpDB[8]
			end
			if ShieldsUpDB[9] then
				minimapX = ShieldsUpDB[9]
				minimapY = ShieldsUpDB[10]
			end
		end
		style = STYLES[styleIndex]
		miniIcon:SetTexture(GetSpellIconTexture(GetSpellRecField(11426, "spellIconID")))
		PlaceMinimapButton()
		bar:EnableMouse(not locked)
		if not locked then
			bar:Show()
		end
		ApplyStyle()
	elseif event == "BUFF_ADDED_SELF" then
		-- arg7 = 0: newly added (2 is a stack change).
		if arg7 == 0 then
			local _, remainingMs = GetPlayerAuraDuration(arg6)
			StartShield(arg3, arg5, remainingMs)
		end
	elseif event == "BUFF_UPDATE_DURATION_SELF" then
		-- A shield that is cast again while it is up: back to full with a new timer.
		if arg4 > 0 and active[arg4] and not demo[arg4] then
			StartShield(arg4, casterLevels[arg4], arg2)
		end
	elseif event == "BUFF_REMOVED_SELF" then
		if arg7 == 1 then
			EndShield(arg3)
		end
	elseif event == "AUTO_ATTACK_OTHER" then
		if arg2 == GetUnitGUID("player") and tonumber(arg8) > 0 then
			table.insert(pending, { UnitName(arg1), tonumber(arg8), GetTime() })
			pendingFrame:Show()
		end
	elseif event == "SPELL_DAMAGE_EVENT_OTHER" then
		if arg1 == GetUnitGUID("player") then
			local _, _, amount = string.find(arg5, "^(%d+)")
			Absorb(tonumber(arg7), tonumber(amount))
		end
	elseif event == "ENVIRONMENTAL_DMG_SELF" then
		-- Lava and fire are Fire, slime is Nature, the rest (fatigue, drowning, falling) is Physical.
		if tonumber(arg4) > 0 then
			local school = 0
			if arg2 == 3 or arg2 == 5 then
				school = 2
			elseif arg2 == 4 then
				school = 3
			end
			Absorb(school, tonumber(arg4))
		end
	elseif string.find(event, "^CHAT_MSG_COMBAT_") then
		MeleeLine(arg1)
	end
end)

-- Slash commands: /su opens the settings, /su l toggles the lock, /su t toggles the timers

SLASH_SHIELDSUP1 = "/su"
SlashCmdList["SHIELDSUP"] = function(msg)
	if msg == "l" then
		locked = not locked
		bar:EnableMouse(not locked)
		if not locked then
			bar:Show()
		end
		Update()
	elseif msg == "t" then
		showTimer = not showTimer
		Update()
	else
		win:Show()
		return
	end
	Save()
	for i = 1, table.getn(switches) do
		switches[i].Refresh()
	end
end
