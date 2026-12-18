-- ShieldsUp: shows the absorb amount of every absorb shield on you, one bar per shield, stacked.
-- Written for the 1.12.1 client (Lua 5.0).
-- Requires nampower (github.com/Emyrk/nampower): it tells which shields you gain and lose,
-- gives the shields' spell data and icons, and the absorbed amounts.
-- Settings: click the ShieldsUp button on the minimap or type /su, or /su l (lock) and /su t (timers).
-- The bars stack down, up, right or left (right and left: upright bars side by side).

local BAR_WIDTH = 100   -- width of the empty bar while it is unlocked
local ROW_WIDTH = 150   -- every shield's bar is this long
local ROW_CLEAR = 1     -- clear pixels between one bar (with its outline) and the next
local TIMER_MODE = "rim"
local RIM = 2           -- timer behind the bar: it shows this many pixels above and below the bar
local ADD_TIME = 0.4    -- a new bar: the bars below move down to make room (first half), then it fades in (second half)
local NAME_SIZE = 8     -- the shield's name inside its bar
local NAME_LINE = 8     -- upright bars: pixels per stacked letter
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
-- Brighter colors for the Neon style (each shield its own clear hue, bright on dark).
-- Shields not in this list keep their own color.
local VIVID = {
	["Ice Barrier"] = { 20, 70, 90, 110, 230, 255 },
	["Mana Shield"] = { 10, 30, 110, 90, 140, 255 },
	["Fire Ward"] = { 110, 25, 5, 255, 130, 40 },
	["Frost Ward"] = { 20, 40, 120, 150, 200, 255 },
	["Power Word: Shield"] = { 110, 90, 10, 255, 225, 90 },
}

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

-- Bar styles: the 3 slot styles first, then the 3 v19 styles (kept from the 12 presets of bar-gallery.png). Colors are 0-1.
-- pic: picture of the style in the settings window (textures folder).
-- h: bar height. bg: background color. bgPad: background reaches this far outside the bar.
-- fill: "grad" (dark color + diagonal light gradient), "blocks" (one block per 60 absorb), "neon" (glowing line).
-- over2: extra pattern over the fill. empty: how the emptied part of a slot looks.
-- pieces: frame parts around the bar. number/timer: position, size and color of the total and the seconds.
-- marker: "line" (moving line), "under" (tick on a line under the slot), "tier" (separate timer line under the bar).
-- markColor/markGlow: marker color instead of the shield's own, and whether the glow is drawn.
-- gap: pixels between slots. padL: extra room left of the bar before the absorb number.
-- out: pixels the style draws above and below a bar (outline, ring), kept clear of the next bar.
local WHITE = { 1, 1, 1 }

-- Frame parts: { layer, texture or nil, r, g, b, a, point, barPoint, x, y, point2, barPoint2, x2, y2, height, width, texcoords }
-- layer: "bg" under the segments, "top" over the segments, "edge" outside the bar.
-- A part with two points stretches with the bar; a part with one point uses height and width.
-- Slot styles (slot = true), signed off by L 2026-12-15 (renders: bar-presets-fresh/round4/kept-styles.png):
-- each shield has its own slot with a 1 pixel outline, a square icon in front with the same outline,
-- 1 pixel clear between icon and slot and between shields, and above each slot a thin timer strip
-- with the seconds above it. Nothing but absorb is drawn inside or under the bar.
-- edge: slot and icon outline color (0-1), or "light" (the shield's light color, with a black ring outside).
-- vivid: the brighter VIVID colors where a shield has one. timer[3] = "light": seconds in the shield's light color.
local SLOT_GAP = 3   -- icon to slot and slot to next icon: 1 pixel outline, 1 pixel clear, 1 pixel outline
local STRIP_H = 3    -- timer strip height
local STRIP_GAP = 4  -- pixels between the top of the slot outline and the timer strip
local STYLES = {
	{ -- Floating glow: diagonal gradient, soft shadow under the bar
		name = "Floating glow", pic = "card_glow", slot = true, fill = "grad", empty = "solid", emptyAlpha = 0.45,
		edge = { 30 / 255, 30 / 255, 30 / 255 }, halo = true, pieces = {}, padL = 2,
		number = { "left", 20, 1, 1, 1 }, timer = { "strip", 10, 1, 1, 1 }, gap = SLOT_GAP, out = 1,
	},
	{ -- Neon: bright flat fill with a glow and a white line, outlined in the shield's color
		name = "Neon", pic = "card_neon", slot = true, fill = "neon", empty = "solid", emptyAlpha = 0.35,
		edge = "light", vivid = true, pieces = {}, padL = 2,
		number = { "left", 20, 1, 1, 1 }, timer = { "strip", 10, "light" }, gap = SLOT_GAP, out = 2,
	},
	{ -- Armor blocks: light blocks over the dark color
		name = "Armor blocks", pic = "card_armor", slot = true, fill = "blocks", empty = "blocks", emptyAlpha = 0.7,
		edge = { 60 / 255, 60 / 255, 60 / 255 }, pieces = {}, padL = 2,
		number = { "left", 20, 1, 1, 1 }, timer = { "strip", 10, 1, 1, 1 }, gap = SLOT_GAP, out = 1,
	},
	-- The v19 styles, kept next to the new ones (L, 2026-12-15).
	{ -- Floating glow: soft fade, numbers on top
		name = "Floating glow classic", pic = "style9", h = 6, fill = "grad", empty = "solid", emptyAlpha = 0.3,
		pieces = { { "bg", "fade", 1, 1, 1, 1, "TOPLEFT", "TOPLEFT", -30, 14, "BOTTOMRIGHT", "BOTTOMRIGHT", 30, -10 } }, padL = 2,
		number = { "left", 14, 1, 1, 1 }, timer = { "below", 10, 0.8, 0.8, 0.8 },
		marker = "line", markColor = WHITE, markGlow = false, markExtra = 2, gap = 0, out = 0,
	},
	{ -- Neon: glowing lines, seconds above
		name = "Neon classic", pic = "style3", h = 4, fill = "neon", empty = "outline", pieces = {}, padL = 2,
		number = { "left", 14, 1, 1, 1 }, timer = { "above", 10, "light" },
		marker = "line", markColor = WHITE, markExtra = 6, gap = 6, out = 0,
	},
	{ -- Armor blocks: one block per 60 absorb, timer underline
		name = "Armor blocks classic", pic = "style4", h = 10, fill = "blocks", empty = "blocks", pieces = {}, padL = 2,
		number = { "left", 14, 1, 1, 1 }, timer = { "above", 10, 1, 1, 1 },
		marker = "under", gap = 8, out = 0,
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
local adding = {}    -- spell id -> seconds into its slide in
local demo = {}      -- spell id -> true for the example shields shown while the settings window is open
local demoOn = false -- true while the settings window is open
local StartDemo      -- set further down; the ticker and EndShield call it when the last real shield is gone
local showTimer = false
local showIcons = true
local showNumber = true
local showItems = true   -- shields from potions and items
local combatOnly = false
local inCombat = false
local scalePct = 100     -- bar scale in percent
local heightPx = 18      -- bar height in pixels
local styleIndex = 1
local minimapX = -0.94 -- minimap button direction from the minimap center: lower left
local minimapY = -0.34
local pulseTime = 0
local locked = true
local style

-- The current style with the bar height from the settings.
local function SetStyle(i)
	styleIndex = i
	style = {}
	for k, v in pairs(STYLES[i]) do
		style[k] = v
	end
	style.h = heightPx
end
SetStyle(1)

-- Class shields; every other shield comes from a potion or an item.
local CLASS_SHIELD = {
	["Ice Barrier"] = true, ["Mana Shield"] = true, ["Fire Ward"] = true, ["Frost Ward"] = true,
	["Power Word: Shield"] = true, ["Shadow Ward"] = true, ["Sacrifice"] = true,
}

-- Order of the bars, top to bottom: 1 shields, 2 wards, 3 consumables (potions and items).
local WARD = { ["Fire Ward"] = true, ["Frost Ward"] = true, ["Shadow Ward"] = true }
local function Category(id)
	local name = info[id].name
	if WARD[name] then
		return 2
	elseif CLASS_SHIELD[name] then
		return 1
	end
	return 3
end

-- Seconds as "45", or "1:30" from one minute up.
local function FormatTime(t)
	if t >= 60 then
		return string.format("%d:%02d", floor(t / 60), math.mod(t, 60))
	end
	return string.format("%d", t)
end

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

-- Child frame for the slot styles' slots, icons and timer strips, drawn over their black slot background and glow.
local slotFrame = CreateFrame("Frame", nil, bar)
slotFrame:SetAllPoints(bar)

-- Child frame so the time markers are drawn on top of the segments.
local lineFrame = CreateFrame("Frame", nil, slotFrame)
lineFrame:SetAllPoints(bar)

-- Child frame of lineFrame so the numbers are drawn on top of the time markers.
local timerFrame = CreateFrame("Frame", nil, lineFrame)
timerFrame:SetAllPoints(bar)


-- Where each kind of frame part is drawn: "bg" under the segments, "top" over them, "edge" outside the bar.
local PIECE_PARENT = { bg = { bar, "BACKGROUND" }, top = { lineFrame, "ARTWORK" }, edge = { bar, "OVERLAY" } }

local function Light(c)
	return c[4] / 255, c[5] / 255, c[6] / 255
end

local function Dark(c)
	return c[1] / 255, c[2] / 255, c[3] / 255
end

-- Top of the shield bar being drawn, from the top of the whole frame (0 or below).
local rowY = 0
local shownY = {}    -- spell id -> top of its bar
-- Which way the bars stack: "down", "up" (bars lie flat), "right", "left" (bars stand upright, side by side).
-- colX: upright bars: left edge of the bar being drawn. barLen: upright bars: length of a bar with its icon.
-- numSize: upright bars: size of the absorb numbers.
-- upright: Vertical() for the bars being drawn. font, flags: the font of the numbers.
local SD = { dir = "down", colX = 0, barLen = 0, numSize = 14, upright = false, font = FONT, flags = FONT_FLAGS }
local upright = {}   -- textures never turned (icons)
local turned = {}    -- textures drawn turned a quarter
local function Vertical()
	return SD.dir == "right" or SD.dir == "left"
end
-- Sets a texture's texture coordinates; for upright bars the picture is turned a quarter
-- (left of the flat picture at the bottom, its top at the left).
local function TC(tex, l, r, t, b)
	if Vertical() and not upright[tex] then
		tex:SetTexCoord(r, t, l, t, r, b, l, b)
		turned[tex] = true
	else
		tex:SetTexCoord(l, r, t, b)
		turned[tex] = nil
	end
end

-- Places a texture at x, y from the top left of the shield bar being drawn (y up is positive) and shows it.
local function Put(tex, x, y, w, h)
	tex:ClearAllPoints()
	if Vertical() then
		-- Along the bar becomes up, across the bar becomes right.
		tex:SetPoint("TOPLEFT", bar, "TOPLEFT", SD.colX - y, x + w - SD.barLen)
		tex:SetWidth(h)
		tex:SetHeight(w)
		if not upright[tex] then
			TC(tex, 0, 1, 0, 1)
		end
	else
		tex:SetPoint("TOPLEFT", bar, "TOPLEFT", x, y + rowY)
		tex:SetWidth(w)
		tex:SetHeight(h)
		if turned[tex] then
			TC(tex, 0, 1, 0, 1)
		end
	end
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
	-- Name inside the bar, the black block behind it (striped styles only), absorb number left of the bar.
	s.name:SetFont(FONT, NAME_SIZE, FONT_FLAGS)
	s.name:SetTextColor(1, 1, 1)
	s.name:SetText(info[id].name)
	Strength(s.name, 1)
	s.nameBlock:SetTexture(0, 0, 0)
	Strength(s.nameBlock, 1)
	s.number:SetFont(FONT, st.number[2], FONT_FLAGS)
	do
		local nc = c
		if st.vivid and VIVID[info[id].name] then
			nc = VIVID[info[id].name]
		end
		s.number:SetTextColor(Light(nc))
	end
	Strength(s.number, 1)
	-- Timer: the shield's light color for the time left, a dark track for the time gone.
	do
		local tc = c
		if st.vivid and VIVID[info[id].name] then
			tc = VIVID[info[id].name]
		end
		local lr, lg, lb = Light(tc)
		s.timerBlock:SetTexture(0, 0, 0)
		Strength(s.timerBlock, 1)
		s.tTrack1:SetTexture(lr * 0.22, lg * 0.22, lb * 0.22)
		s.tTrack2:SetTexture(lr * 0.22, lg * 0.22, lb * 0.22)
		s.tFill1:SetTexture(lr, lg, lb)
		s.tFill2:SetTexture(lr, lg, lb)
		s.tShade:SetTexture(lr, lg, lb)
		s.tLineB:SetTexture(0, 0, 0)
		s.tLine:SetTexture(1, 1, 1)
		for _, tex in ipairs({ s.tTrack1, s.tTrack2, s.tFill1, s.tFill2, s.tLineB, s.tLine }) do
			Strength(tex, 1)
		end
		Strength(s.tShade, 0.35)
	end
	if st.slot then
		if st.vivid and VIVID[info[id].name] then
			c = VIVID[info[id].name]
		end
		local lr, lg, lb = Light(c)
		local dr, dg, db = Dark(c)
		s.halo:SetVertexColor(1, 1, 1)
		Strength(s.halo, 1)
		Strength(s.back, 1)
		s.nglow:SetVertexColor(lr, lg, lb)
		Strength(s.nglow, 0.8)
		local er, eg, eb = 0, 0, 0
		if st.edge == "light" then
			er, eg, eb = lr, lg, lb
		else
			er, eg, eb = st.edge[1], st.edge[2], st.edge[3]
		end
		for k = 1, 4 do
			Strength(s.ring[k], 1)
			s.edge[k]:SetTexture(er, eg, eb)
			Strength(s.edge[k], 1)
			s.iedge[k]:SetTexture(er, eg, eb)
			Strength(s.iedge[k], 1)
		end
		-- Emptied part.
		if st.empty == "blocks" then
			s.sEmpty:SetTexture(PATH .. "blocks")
			s.sEmpty:SetVertexColor(dr, dg, db)
		else
			s.sEmpty:SetTexture(dr, dg, db)
			s.sEmpty:SetVertexColor(1, 1, 1)
			TC(s.sEmpty, 0, 1, 0, 1)
		end
		Strength(s.sEmpty, st.emptyAlpha)
		-- Colored part: base color, then the gradient or the blocks over it.
		if st.fill == "neon" then
			s.sBase:SetTexture(lr, lg, lb)
		else
			s.sBase:SetTexture(dr, dg, db)
		end
		Strength(s.sBase, 1)
		if st.fill == "blocks" then
			s.sOver:SetTexture(PATH .. "blocks")
		else
			s.sOver:SetTexture(PATH .. "diagonal")
		end
		s.sOver:SetVertexColor(lr, lg, lb)
		Strength(s.sOver, 1)
		Strength(s.nline, 0.85)
		s.sIcon:SetTexture(info[id].icon)
		Strength(s.sIcon, 1)
		-- Timer strip: black edge, dark track in the shield's hue, light time left.
		Strength(s.stripBox, 1)
		s.stripTrack:SetTexture(lr * 0.22, lg * 0.22, lb * 0.22)
		Strength(s.stripTrack, 1)
		s.stripFill:SetTexture(lr, lg, lb)
		Strength(s.stripFill, 1)
		for k = 1, 7 do
			s.marks[k].on = false
		end
		s.timer:SetFont(FONT, st.timer[2], FONT_FLAGS)
		if st.timer[3] == "light" then
			s.timer:SetTextColor(lr, lg, lb)
		else
			s.timer:SetTextColor(st.timer[3], st.timer[4], st.timer[5])
		end
		Strength(s.timer, 1)
		return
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
	TC(s.base, 0, 1, 0, 1)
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
		TC(s.empty, 0, 1, 0, 1)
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
	if st.marker == "under" then
		-- Timer under the bar: line in the light color, solid black tick.
		s.track:SetTexture(Light(c))
		Strength(s.track, 0.8)
		s.uTick:SetTexture(0, 0, 0)
		Strength(s.uTick, 1)
	end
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
		mk.on = st.marker ~= "tier" and st.marker ~= "under" and (mk.offset == 0 or (st.markGlow ~= false and st.marker == "line"))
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
	s.name:Hide()
	s.number:Hide()
	for i = 1, table.getn(s.pieces) do
		s.pieces[i]:Hide()
	end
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
		-- Style 6 timer tick: on a layer above the timer line, so the line never covers it.
		s.uTick = NewTexture(bar, "OVERLAY")
		s.tip = NewTexture(bar, "ARTWORK")
		s.tip:SetTexture(PATH .. "tip")
		s.chev = NewTexture(bar, "ARTWORK")
		s.chev:SetTexture(PATH .. "chev")
		s.tabB = NewTexture(bar, "ARTWORK")
		s.tabI = NewTexture(bar, "OVERLAY")
		s.icon = NewTexture(bar, "OVERLAY")
		s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		upright[s.icon] = true
		s.all = { s.glow, s.base, s.empty, s.over, s.over2, s.eTop, s.eBot, s.eEnd, s.track, s.tier, s.uTick, s.tip, s.chev, s.tabB, s.tabI, s.icon }
		-- Slot styles. On the bar: shadow, black slot background and black ring, neon glow (each its own layer).
		s.halo = NewTexture(bar, "BACKGROUND")
		s.halo:SetTexture(PATH .. "fade")
		s.back = NewTexture(bar, "BORDER")
		s.back:SetTexture(0, 0, 0)
		s.ring = {}
		for k = 1, 4 do
			s.ring[k] = NewTexture(bar, "BORDER")
			s.ring[k]:SetTexture(0, 0, 0)
		end
		s.nglow = NewTexture(bar, "ARTWORK")
		s.nglow:SetTexture(PATH .. "glow")
		-- On slotFrame, over those: outlines, emptied and colored part, icon, timer strip.
		s.edge = {}
		s.iedge = {}
		for k = 1, 4 do
			s.edge[k] = NewTexture(slotFrame, "BACKGROUND")
			s.iedge[k] = NewTexture(slotFrame, "BACKGROUND")
		end
		s.sEmpty = NewTexture(slotFrame, "BACKGROUND")
		s.sBase = NewTexture(slotFrame, "BACKGROUND")
		s.stripBox = NewTexture(slotFrame, "BACKGROUND")
		s.stripBox:SetTexture(0, 0, 0)
		s.sOver = NewTexture(slotFrame, "BORDER")
		s.sIcon = NewTexture(slotFrame, "BORDER")
		s.sIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		upright[s.sIcon] = true
		s.stripTrack = NewTexture(slotFrame, "BORDER")
		s.nline = NewTexture(slotFrame, "ARTWORK")
		s.nline:SetTexture(1, 1, 1)
		s.stripFill = NewTexture(slotFrame, "ARTWORK")
		for _, tex in ipairs({ s.halo, s.back, s.nglow, s.sEmpty, s.sBase, s.stripBox, s.sOver, s.sIcon, s.stripTrack, s.nline, s.stripFill }) do
			table.insert(s.all, tex)
		end
		for k = 1, 4 do
			table.insert(s.all, s.ring[k])
			table.insert(s.all, s.edge[k])
			table.insert(s.all, s.iedge[k])
		end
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
		s.name = timerFrame:CreateFontString(nil, "OVERLAY")
		s.nameBlock = NewTexture(lineFrame, "ARTWORK")
		table.insert(s.all, s.nameBlock)
		s.timerBlock = NewTexture(lineFrame, "ARTWORK")
		s.tTrack1 = NewTexture(slotFrame, "BORDER")
		s.tTrack2 = NewTexture(slotFrame, "BORDER")
		s.tFill1 = NewTexture(slotFrame, "ARTWORK")
		s.tFill2 = NewTexture(slotFrame, "ARTWORK")
		s.tShade = NewTexture(slotFrame, "BORDER")
		s.tLineB = NewTexture(lineFrame, "ARTWORK")
		s.tLine = NewTexture(lineFrame, "OVERLAY")
		for _, tex in ipairs({ s.timerBlock, s.tTrack1, s.tTrack2, s.tFill1, s.tFill2, s.tShade, s.tLineB, s.tLine }) do
			table.insert(s.all, tex)
		end
		s.number = timerFrame:CreateFontString(nil, "OVERLAY")
		s.pieces = {}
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
	if style.slot then
		-- Square icon exactly as high as the bar, then the gap to the slot.
		if showIcons then
			return style.h + SLOT_GAP, style.h
		end
		return 0, 0
	end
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

-- 1 pixel frame of four textures around the box x, y, w, h (y up is positive), outside it.
local function Frame4(t, x, y, w, h)
	Put(t[1], x - 1, y + 1, w + 2, 1)
	Put(t[2], x - 1, y - h, w + 2, 1)
	Put(t[3], x - 1, y, 1, h)
	Put(t[4], x + w, y, 1, h)
end

-- Width of the timer strip for the time left of a shield.
local function StripWidth(id, w)
	local timeLeft = endTime[id] - GetTime()
	if timeLeft < 0 then
		timeLeft = 0
	end
	if timeLeft > info[id].duration then
		timeLeft = info[id].duration
	end
	return floor(w * timeLeft / info[id].duration + 0.5)
end

-- The shield's name inside its bar, 4 pixels from the bar's left edge. On the striped styles a black block,
-- 3 pixels past the letters left and right, sits behind it so it stays readable.
local function PlaceName(id, sx)
	local s = segs[id]
	local h = style.h
	s.name:ClearAllPoints()
	if Vertical() then
		-- Upright bars carry no text (L).
		s.name:Hide()
		s.nameBlock:Hide()
		return
	end
	s.name:SetText(info[id].name)
	s.name:SetPoint("LEFT", bar, "TOPLEFT", sx + 4, -h / 2 + rowY)
	s.name:Show()
	if style.fill == "blocks" then
		Put(s.nameBlock, sx + 1, -floor((h - NAME_SIZE - 4) / 2) - 1, floor(s.name:GetStringWidth() + 0.5) + 6, NAME_SIZE + 3)
	end
end

-- Draws one slot of a slot style: sx = left edge of the slot, w = slot width, fill = width of the colored part.
local function PlaceSlot(id, sx, w, fill)
	local s = segs[id]
	local st = style
	local h = st.h
	local lead, iw = LeadWidth()
	-- Shadow under the icon and slot.
	if st.halo then
		Put(s.halo, sx - lead - 14, 9, lead + w + 28, h + 18)
	end
	-- Black slot background, outline, and for Neon a black ring outside the light outline.
	Put(s.back, sx, 0, w, h)
	Frame4(s.edge, sx, 0, w, h)
	if st.edge == "light" then
		Frame4(s.ring, sx - 1, 1, w + 2, h + 2)
	end
	-- Emptied part.
	if w - fill > 0.5 then
		Put(s.sEmpty, sx + fill, 0, w - fill, h)
		if st.empty == "blocks" then
			TC(s.sEmpty, fill / PAT_WIDTH, w / PAT_WIDTH, 0, h / TEX_HEIGHT)
		end
	end
	-- Colored part.
	if fill > 0.01 then
		Put(s.sBase, sx, 0, fill, h)
		if st.fill == "neon" then
			Put(s.nglow, sx - 2, 3, fill + 4, h + 6)
			Put(s.nline, sx, 1 - floor(h / 2), fill, 2)
		elseif st.fill == "blocks" then
			Put(s.sOver, sx, 0, fill, h)
			TC(s.sOver, 0, fill / PAT_WIDTH, 0, h / TEX_HEIGHT)
		else
			-- The gradient texture is TEX_WIDTH wide: a wider slot stretches it over the slot.
			local texW = TEX_WIDTH
			if w > texW then
				texW = w
			end
			Put(s.sOver, sx, 0, fill, h)
			TC(s.sOver, 0, fill / texW, 0, h / TEX_HEIGHT)
		end
	end
	-- Square icon in front of the slot, with the same outline.
	if showIcons then
		Put(s.sIcon, sx - lead, 0, iw, iw)
		Frame4(s.iedge, sx - lead, 0, iw, iw)
	end
	PlaceName(id, sx)
end

-- Pixels the current style draws above and below a bar, with the timer.
local function RowOut()
	if showTimer and TIMER_MODE == "rim" then
		return style.out + RIM
	end
	return style.out
end

-- The timer of one bar (sx = left edge, w = bar width), with the seconds.
-- rim: a bar behind the shield bar, showing RIM pixels above and below it (outside the outline), shrinking to the left.
-- fill: the time left lights up the emptied part of the bar. line: a white line moves through the bar.
-- after: only the seconds, right of the bar.
local function PlaceTimer(id, sx, w)
	local s = segs[id]
	local h = style.h
	local timeLeft = endTime[id] - GetTime()
	if timeLeft < 0 then
		timeLeft = 0
	end
	if timeLeft > info[id].duration then
		timeLeft = info[id].duration
	end
	local tw = floor(w * timeLeft / info[id].duration + 0.5)
	local o = style.out
	if TIMER_MODE == "rim" then
		Put(s.tTrack1, sx - o, o + RIM, w + 2 * o, RIM)
		Put(s.tTrack2, sx - o, -h - o, w + 2 * o, RIM)
		if tw > 0 then
			Put(s.tFill1, sx - o, o + RIM, tw + o, RIM)
			Put(s.tFill2, sx - o, -h - o, tw + o, RIM)
		end
	elseif TIMER_MODE == "fill" then
		local f = shownFill[id] or 0
		if tw > f then
			Put(s.tShade, sx + f, 0, tw - f, h)
		end
	elseif TIMER_MODE == "line" then
		Put(s.tLineB, sx + tw - 2, 0, 4, h)
		Put(s.tLine, sx + tw - 1, 0, 2, h)
	end
	if Vertical() then
		s.timer:Hide()
		s.timerBlock:Hide()
		return
	end
	s.timer:SetFont(FONT, 10, FONT_FLAGS)
	s.timer:SetTextColor(1, 1, 1)
	s.timer:SetText(FormatTime(floor(timeLeft)))
	s.timer:ClearAllPoints()
	if TIMER_MODE == "after" then
		s.timer:SetPoint("LEFT", bar, "TOPLEFT", sx + w + o + 4, -h / 2 + rowY)
	else
		s.timer:SetPoint("RIGHT", bar, "TOPLEFT", sx + w - 4, -h / 2 + rowY)
		if style.fill == "blocks" then
			local bw = floor(s.timer:GetStringWidth() + 0.5) + 6
			Put(s.timerBlock, sx + w - 1 - bw, -floor((h - NAME_SIZE - 4) / 2) - 1, bw, NAME_SIZE + 3)
		end
	end
	s.timer:Show()
end

-- Draws one slot: sx = left edge of the slot, w = slot width, fill = width of the colored part.
-- Timer under the bar: 2 pixel line, 3 pixels under the bar, and a solid black tick 4 wide and 4 high
-- where the time left ends.
local function PlaceUnder(id, sx, w, timeLeft)
	local s = segs[id]
	local h = style.h
	local duration = info[id].duration
	if timeLeft > duration then
		timeLeft = duration
	end
	if timeLeft < 0 then
		timeLeft = 0
	end
	local px = floor(sx + w * timeLeft / duration + 0.5)
	Put(s.track, sx, -(h + 4), w, 2)
	Put(s.uTick, px - 2, -(h + 3), 4, 4)
end

local function PlaceSegment(id, sx, w, fill)
	local s = segs[id]
	local st = style
	local h = st.h
	local lead, iw = LeadWidth()
	HideSegment(s)
	if st.slot then
		PlaceSlot(id, sx, w, fill)
		return
	end
	-- The classic styles' own timers (moving line, underline, line above, seconds above or below) are not drawn:
	-- every style uses the same timer (PlaceTimer).
	-- Colored part.
	if fill > 0.01 then
		Put(s.base, sx, 0, fill, h)
		if st.fill == "blocks" then
			TC(s.base, 0, fill / PAT_WIDTH, 0, h / TEX_HEIGHT)
		elseif st.fill == "neon" then
			Put(s.glow, sx - 2, 6, fill + 4, h + 12)
		else
			-- The gradient texture is TEX_WIDTH wide: a wider slot stretches it over the slot.
			local texW = TEX_WIDTH
			if w > texW then
				texW = w
			end
			Put(s.over, sx, 0, fill, h)
			TC(s.over, 0, fill / texW, 0, h / TEX_HEIGHT)
		end
		if st.over2 then
			Put(s.over2, sx, 0, fill, h)
			TC(s.over2, 0, fill / PAT_WIDTH, 0, h / TEX_HEIGHT)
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
				TC(s.empty, fill / PAT_WIDTH, w / PAT_WIDTH, 0, h / TEX_HEIGHT)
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
	PlaceName(id, sx)
end

-- The style's frame parts (the soft fade of Floating glow classic) around one shield bar:
-- y = top of the bar, w = width of the bar with its icon. Each part stretches over the bar like it did over the old single bar.
local function PlacePieces(id, y, w)
	local s = segs[id]
	local h = style.h
	for i = 1, table.getn(style.pieces) do
		local p = style.pieces[i]
		local tex = s.pieces[i]
		if not tex then
			tex = PIECE_PARENT[p[1]][1]:CreateTexture(nil, PIECE_PARENT[p[1]][2])
			s.pieces[i] = tex
		end
		if p[2] then
			tex:SetTexture(PATH .. p[2])
			tex:SetVertexColor(p[3], p[4], p[5])
		else
			tex:SetTexture(p[3], p[4], p[5])
			tex:SetVertexColor(1, 1, 1)
		end
		tex:SetAlpha(p[6])
		Put(tex, p[9], p[10], w - p[9] + p[13], h + p[10] - p[14])
	end
end

-- Draws every shield as its own bar, ROW_WIDTH long, the bars stacked top to bottom:
-- shields, then wards, then consumables, each group in the order the shields were gained.
-- Each bar has its own absorb left on its left.
-- How far a bar is in: the room it takes (0 to 1) and how visible it is (0 to 1).
-- Coming in: first the room opens, then it fades in. Going away: first it fades out, then the room closes.
local function Presence(id)
	local t
	if removing[id] then
		t = 1 - removing[id] / REMOVE_TIME
	elseif adding[id] then
		t = adding[id] / ADD_TIME
	else
		return 1, 1
	end
	if t < 0 then
		t = 0
	end
	if t < 0.5 then
		return t * 2, 0
	end
	return 1, t * 2 - 1
end

local function Alpha(id)
	local _, seen = Presence(id)
	return seen
end

-- Clear pixels between bars; the timer behind the bar gets 2 more, so each bar's timer stays apart from the next one's.
local function RowClear()
	if showTimer and TIMER_MODE == "rim" then
		return ROW_CLEAR + 2
	end
	return ROW_CLEAR
end

local function Update()
	local lead = LeadWidth()
	local rows = 0
	-- From the top of one bar to the top of the next: 1 pixel between bars. Bars with an outline share
	-- one outline line with the bar below. The timer behind the bar keeps each bar's timer apart.
	local step = style.h + 1
	if showTimer and TIMER_MODE == "rim" then
		step = style.h + 2 * RowOut() + RowClear()
	end
	-- All the room the bars take: "up" and "left" put the first bar at the far end.
	local total = 0
	for i = 1, table.getn(order) do
		local id = order[i]
		local shown = showItems or CLASS_SHIELD[info[id].name]
		local v = ShownLeft(id)
		if shown and (removing[id] or (v and v > 0) or active[id]) then
			local room = Presence(id)
			total = total + step * room
		end
	end
	SD.barLen = lead + ROW_WIDTH
	SD.upright = SD.dir == "right" or SD.dir == "left"
	local acc = 0    -- pixels taken by the bars above
	local bottom = 0 -- lowest pixel drawn
	for r = 1, 3 do
		for i = 1, table.getn(order) do
			local id = order[i]
			if Category(id) == r then
				local s = segs[id]
				local v = ShownLeft(id)
				local shown = showItems or CLASS_SHIELD[info[id].name]
				local w, fill
				if not shown then
					v = nil
				elseif removing[id] then
					w = shownW[id]
					fill = shownFill[id]
				elseif v and v > 0 then
					w = ROW_WIDTH
					fill = w * v / active[id]
					-- Slot styles use whole pixels, so their 1 pixel outlines stay sharp.
					if style.slot then
						fill = floor(fill + 0.5)
						if fill > w then
							fill = w
						end
					end
				end
				if w or (active[id] and shown) then
					rows = rows + 1
					local room, seen = Presence(id)
					local off = acc
					if SD.dir == "up" or SD.dir == "left" then
						off = total - acc - step * room
					end
					local y = floor(-off + 0.5)
					acc = acc + step * room
					if SD.upright then
						SD.colX = -y
						y = 0
					end
					if seen > 0 and y - style.h < bottom then
						bottom = y - style.h
					end
					rowY = y
					shownX[id] = lead
					shownY[id] = y
					if w then
						shownW[id] = w
						shownFill[id] = fill
						PlaceSegment(id, lead, w, fill)
						if showTimer then
							PlaceTimer(id, lead, w)
						end
						s.number:SetText(floor(v + 0.5))
					else
						-- Used up but not yet gone: an empty bar, no timer.
						PlaceSegment(id, lead, ROW_WIDTH, 0)
						for k = 1, 7 do
							s.marks[k].tex:Hide()
						end
						s.timer:Hide()
						s.stripBox:Hide()
						s.stripTrack:Hide()
						s.stripFill:Hide()
						s.number:SetText(0)
						shownW[id] = nil
						shownFill[id] = nil
					end
					s.number:ClearAllPoints()
					if SD.upright then
						-- Every other number above the bars, so numbers of bars next to each other never touch.
						s.number:SetFont(SD.font, SD.numSize, SD.flags)
						if math.mod(rows, 2) == 1 then
							s.number:SetPoint("TOP", bar, "TOPLEFT", SD.colX + style.h / 2, -SD.barLen - 3)
						else
							s.number:SetPoint("BOTTOM", bar, "TOPLEFT", SD.colX + style.h / 2, 3)
						end
					else
						s.number:SetFont(SD.font, style.number[2], SD.flags)
						s.number:SetPoint("RIGHT", bar, "TOPLEFT", -3 - style.padL, y - style.h / 2)
					end
					s.number:Show()
					PlacePieces(id, y, lead + ROW_WIDTH)
					if seen <= 0 then
						HideSegment(s)
					end
					rowY = 0
				else
					HideSegment(s)
					shownW[id] = nil
					shownFill[id] = nil
				end
			end
		end
	end

	if rows > 0 and SD.upright then
		bar:SetWidth(total - step + style.h)
		bar:SetHeight(SD.barLen)
		if combatOnly and not inCombat and locked and not ShieldsUpSettings:IsShown() then
			bar:Hide()
		else
			bar:Show()
		end
	elseif rows > 0 then
		bar:SetWidth(lead + ROW_WIDTH)
		if bottom > -style.h then
			bottom = -style.h
		end
		bar:SetHeight(-bottom)
		if combatOnly and not inCombat and locked and not ShieldsUpSettings:IsShown() then
			bar:Hide()
		else
			bar:Show()
		end
	else
		bar:SetWidth(BAR_WIDTH)
		bar:SetHeight(style.h)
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
	adding[id] = nil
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
local ticker = CreateFrame("Frame", nil, UIParent)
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
				SetSegmentAlpha(id, Alpha(id))
				changed = true
			end
		elseif active[id] then
			any = true
			if adding[id] then
				adding[id] = adding[id] + arg1
				if adding[id] >= ADD_TIME then
					adding[id] = nil
				end
				changed = true
			end
			if showTimer then
				changed = true
			end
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
			if timeLeft <= WARN_TIME then
				SetSegmentAlpha(id, pulse * Alpha(id))
			else
				SetSegmentAlpha(id, Alpha(id))
			end
		end
	end
	if changed then
		Update()
	end
	if not any then
		this:Hide()
		if demoOn then
			StartDemo()
		end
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

function StartDemo()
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
			adding[id] = 0
			SetSegmentAlpha(id, 0)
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
	local wasShown = shownW[id] and not removing[id]
	Clear(id)
	info[id] = data
	MakeSegment(id)
	table.insert(order, id)
	if not wasShown then
		adding[id] = 0
		SetSegmentAlpha(id, 0)
	end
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
		if demoOn then
			StartDemo()
		end
	end
end

-- Saved settings: [1-4] position, [5] timers, [6] lock, [7] style name, [8] icons, [9-10] minimap button direction,
-- [11] scale, [12] height, [13] total number, [14] potions and items, [15] only in combat, [16] icons (since v21b; [8] is no longer read),
-- [17] timer (since v24, off by default; [5] is no longer read), [18] stack direction (since v25: down, up, right, left).
local function Save()
	ShieldsUpDB = ShieldsUpDB or {}
	ShieldsUpDB[5] = nil
	ShieldsUpDB[17] = showTimer
	ShieldsUpDB[6] = locked
	ShieldsUpDB[7] = STYLES[styleIndex].name
	ShieldsUpDB[16] = showIcons
	ShieldsUpDB[9] = minimapX
	ShieldsUpDB[10] = minimapY
	ShieldsUpDB[11] = scalePct
	ShieldsUpDB[12] = heightPx
	ShieldsUpDB[13] = showNumber
	ShieldsUpDB[14] = showItems
	ShieldsUpDB[15] = combatOnly
	ShieldsUpDB[18] = SD.dir
end

-- The corner of the bar that stays in place: the first bar's corner, so new bars grow away from it.
local function AnchorPoint()
	if SD.dir == "up" then
		return "BOTTOMLEFT"
	elseif SD.dir == "left" then
		return "TOPRIGHT"
	end
	return "TOPLEFT"
end

-- Pins the bar on the screen by that corner, at the spot it is now, and saves it.
local function Pin()
	local p = AnchorPoint()
	local x = bar:GetLeft()
	local y = bar:GetTop()
	if p == "TOPRIGHT" then
		x = bar:GetRight()
	elseif p == "BOTTOMLEFT" then
		y = bar:GetBottom()
	end
	if not x or not y then
		return
	end
	bar:ClearAllPoints()
	bar:SetPoint(p, UIParent, "BOTTOMLEFT", x, y)
	ShieldsUpDB = ShieldsUpDB or {}
	ShieldsUpDB[1] = p
	ShieldsUpDB[2] = "BOTTOMLEFT"
	ShieldsUpDB[3] = x
	ShieldsUpDB[4] = y
end

bar:SetScript("OnDragStart", function()
	this:StartMoving()
end)

bar:SetScript("OnDragStop", function()
	this:StopMovingOrSizing()
	-- Saved by the first bar's corner, so the bars grow away from it.
	Save()
	Pin()
end)

-- Settings window ------------------------------------------------------------------
-- One tall screen: the bar style pictures on top, then Scale and Height, then the switches.

local ACCENT = { 0.31, 0.72, 0.94 }
local TXT = { 0.9, 0.91, 0.94 }
local DIM = { 0.6, 0.63, 0.7 }
local LINE = { 0.17, 0.2, 0.25 }

local function Solid(parent, layer, r, g, b, a)
	local t = parent:CreateTexture(nil, layer)
	t:SetTexture(r, g, b, a or 1)
	return t
end

local function Label(parent, size, c)
	local f = parent:CreateFontString(nil, "OVERLAY")
	f:SetFont(FONT, size)
	f:SetTextColor(c[1], c[2], c[3])
	return f
end

-- Frame of four textures around a frame, w pixels thick.
local function Outline(parent, layer, c, w)
	local t = {}
	for k = 1, 4 do
		t[k] = Solid(parent, layer, c[1], c[2], c[3])
	end
	t[1]:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
	t[1]:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
	t[1]:SetHeight(w)
	t[2]:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
	t[2]:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
	t[2]:SetHeight(w)
	t[3]:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
	t[3]:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
	t[3]:SetWidth(w)
	t[4]:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
	t[4]:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
	t[4]:SetWidth(w)
	return t
end

local win = CreateFrame("Frame", "ShieldsUpSettings", UIParent)
win:SetWidth(785)
win:SetHeight(398)
-- Near the top of the screen, so the bar (by default below the center) stays visible as a live preview.
win:SetPoint("TOP", UIParent, "TOP", 0, -60)
win:SetFrameStrata("DIALOG")
win:SetMovable(true)
win:EnableMouse(true)
win:RegisterForDrag("LeftButton")
win:SetScript("OnDragStart", function() this:StartMoving() end)
win:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
win:Hide()
-- Escape closes the window.
table.insert(UISpecialFrames, "ShieldsUpSettings")

local winBg = Solid(win, "BACKGROUND", 0.094, 0.11, 0.15, 0.97)
winBg:SetAllPoints(win)
Outline(win, "BORDER", LINE, 1)
local header = Solid(win, "BORDER", 0.067, 0.078, 0.11)
header:SetPoint("TOPLEFT", win, "TOPLEFT", 1, -1)
header:SetPoint("TOPRIGHT", win, "TOPRIGHT", -1, -1)
header:SetHeight(36)
local title = Label(win, 16, { 1, 1, 1 })
title:SetPoint("LEFT", win, "TOPLEFT", 16, -19)
title:SetText("ShieldsUp")

-- Close button (X).
local close = CreateFrame("Button", nil, win)
close:SetWidth(24)
close:SetHeight(24)
close:SetPoint("RIGHT", win, "TOPRIGHT", -8, -19)
local closeText = Label(close, 15, { 0.75, 0.77, 0.82 })
closeText:SetPoint("CENTER", close, "CENTER", 0, 0)
closeText:SetText("X")
close:SetScript("OnEnter", function() closeText:SetTextColor(1, 1, 1) end)
close:SetScript("OnLeave", function() closeText:SetTextColor(0.75, 0.77, 0.82) end)
close:SetScript("OnClick", function() win:Hide() end)

-- Every control has a Refresh that shows the current setting; all are refreshed when the window opens.
local switches = {}

local function RefreshAll()
	for i = 1, table.getn(switches) do
		switches[i].Refresh()
	end
end

-- On/off switch with its label on the right.
local function Switch(x, y, label, get, set)
	local b = CreateFrame("Button", nil, win)
	b:SetHeight(20)
	b:SetWidth(190)
	b:SetPoint("TOPLEFT", win, "TOPLEFT", x, y)
	b.knob = b:CreateTexture(nil, "ARTWORK")
	b.knob:SetWidth(28)
	b.knob:SetHeight(14)
	b.knob:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.label = Label(b, 12, TXT)
	b.label:SetPoint("LEFT", b.knob, "RIGHT", 8, 0)
	b.label:SetText(label)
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

-- Slider: label and value above a track with a filled part and a knob.
-- Press anywhere on it and drag; the value follows the cursor in whole steps.
local function Slider(x, y, label, minV, maxV, unit, get, set)
	local w = 364
	local l = Label(win, 12, TXT)
	l:SetPoint("TOPLEFT", win, "TOPLEFT", x, y - 3)
	l:SetText(label)
	local v = Label(win, 12, DIM)
	v:SetPoint("TOPRIGHT", win, "TOPLEFT", x + w, y - 3)
	local s = CreateFrame("Button", nil, win)
	s:SetWidth(w)
	s:SetHeight(14)
	s:SetPoint("TOPLEFT", win, "TOPLEFT", x, y - 20)
	local track = Solid(s, "BACKGROUND", 0.2, 0.23, 0.3)
	track:SetPoint("LEFT", s, "LEFT", 0, 0)
	track:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	track:SetHeight(4)
	local fill = Solid(s, "BORDER", ACCENT[1], ACCENT[2], ACCENT[3])
	fill:SetPoint("LEFT", s, "LEFT", 0, 0)
	fill:SetHeight(4)
	local knob = Solid(s, "ARTWORK", 1, 1, 1)
	knob:SetWidth(8)
	knob:SetHeight(14)
	s.Refresh = function()
		local f = (get() - minV) / (maxV - minV)
		fill:SetWidth(w * f + 0.01)
		knob:ClearAllPoints()
		knob:SetPoint("CENTER", s, "LEFT", w * f, 0)
		v:SetText(get() .. unit)
	end
	local function Follow()
		local cx = GetCursorPosition()
		local f = (cx / s:GetEffectiveScale() - s:GetLeft()) / w
		if f < 0 then
			f = 0
		elseif f > 1 then
			f = 1
		end
		local value = minV + floor((maxV - minV) * f + 0.5)
		if value ~= get() then
			set(value)
			s.Refresh()
		end
	end
	s:SetScript("OnMouseDown", function()
		this:SetScript("OnUpdate", Follow)
	end)
	s:SetScript("OnMouseUp", function()
		this:SetScript("OnUpdate", nil)
		Save()
	end)
	table.insert(switches, s)
	return s
end

-- Plain button.
local function Button(x, y, w, text, onClick)
	local b = CreateFrame("Button", nil, win)
	b:SetWidth(w)
	b:SetHeight(24)
	b:SetPoint("TOPLEFT", win, "TOPLEFT", x, y)
	local bg2 = Solid(b, "BACKGROUND", 0.15, 0.17, 0.23)
	bg2:SetAllPoints(b)
	b.bg2 = bg2
	Outline(b, "BORDER", { 0.3, 0.33, 0.4 }, 1)
	local t = Label(b, 12, { 1, 1, 1 })
	t:SetPoint("CENTER", b, "CENTER", 0, 0)
	t:SetText(text)
	b:SetScript("OnEnter", function() bg2:SetTexture(0.2, 0.23, 0.3) end)
	b:SetScript("OnLeave", function() bg2:SetTexture(0.15, 0.17, 0.23) end)
	b:SetScript("OnClick", onClick)
	return b
end

-- Style cards: only a picture of the style, all cards the same size. Click = use that style now.
-- The chosen card has a blue frame.
for i = 1, table.getn(STYLES) do
	local c = CreateFrame("Button", nil, win)
	c:SetWidth(380)
	c:SetHeight(56)
	c:SetPoint("TOPLEFT", win, "TOPLEFT", 12 + math.mod(i - 1, 2) * 381, -48 - floor((i - 1) / 2) * 57)
	if i > 2 then
		local d = Solid(win, "ARTWORK", LINE[1], LINE[2], LINE[3])
		d:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 1)
		d:SetWidth(380)
		d:SetHeight(1)
	end
	local pic = c:CreateTexture(nil, "BACKGROUND")
	pic:SetTexture(PATH .. "pick" .. i)
	pic:SetTexCoord(0, 760 / 1024, 0, 112 / 128)
	pic:SetAllPoints(c)
	c.border = Outline(c, "OVERLAY", ACCENT, 2)
	c.index = i
	c:SetScript("OnClick", function()
		SetStyle(this.index)
		Save()
		ApplyStyle()
		RefreshAll()
	end)
	c.Refresh = function()
		for k = 1, 4 do
			if styleIndex == c.index then
				c.border[k]:Show()
			else
				c.border[k]:Hide()
			end
		end
	end
	table.insert(switches, c)
end

-- Line between the two card columns.
local cdiv = Solid(win, "ARTWORK", LINE[1], LINE[2], LINE[3])
cdiv:SetPoint("TOPLEFT", win, "TOPLEFT", 392, -48)
cdiv:SetWidth(1)
cdiv:SetHeight(170)

local function Rule(y)
	local l = Solid(win, "ARTWORK", LINE[1], LINE[2], LINE[3])
	l:SetPoint("TOPLEFT", win, "TOPLEFT", 12, y)
	l:SetPoint("TOPRIGHT", win, "TOPRIGHT", -12, y)
	l:SetHeight(1)
end

Rule(-228)
Slider(12, -238, "Bar scale", 50, 200, "%",
	function() return scalePct end,
	function(v)
		-- The bar keeps its place on the screen: its pinned corner is moved for the new scale.
		local p = AnchorPoint()
		local x = bar:GetLeft()
		local y = bar:GetTop()
		if p == "TOPRIGHT" then
			x = bar:GetRight()
		elseif p == "BOTTOMLEFT" then
			y = bar:GetBottom()
		end
		x = x * scalePct / v
		y = y * scalePct / v
		scalePct = v
		bar:SetScale(scalePct / 100)
		bar:ClearAllPoints()
		bar:SetPoint(p, UIParent, "BOTTOMLEFT", x, y)
		ShieldsUpDB = ShieldsUpDB or {}
		ShieldsUpDB[1] = p
		ShieldsUpDB[2] = "BOTTOMLEFT"
		ShieldsUpDB[3] = x
		ShieldsUpDB[4] = y
	end)
Slider(12, -278, "Bar height", 4, 30, " px",
	function() return heightPx end,
	function(v)
		heightPx = v
		SetStyle(styleIndex)
		ApplyStyle()
	end)

Switch(409, -238, "Shield timers",
	function() return showTimer end,
	function(v)
		showTimer = v
		Update()
	end)
Switch(409, -262, "Show items and consumables",
	function() return showItems end,
	function(v)
		showItems = v
		Update()
	end)

Switch(409, -286, "Lock position",
	function() return locked end,
	function(v)
		locked = v
		bar:EnableMouse(not locked)
		if not locked then
			bar:Show()
		end
		Update()
	end)
Switch(409, -310, "Hide out of combat",
	function() return combatOnly end,
	function(v)
		combatOnly = v
		Update()
	end)
Button(12, -318, 364, "Reset bar position", function()
	bar:ClearAllPoints()
	bar:SetPoint("CENTER", UIParent, "CENTER", 0, -150)
	ShieldsUpDB = ShieldsUpDB or {}
	ShieldsUpDB[1] = nil
	ShieldsUpDB[2] = nil
	ShieldsUpDB[3] = nil
	ShieldsUpDB[4] = nil
end)

-- Stack direction: 4 buttons, the chosen one blue.
Rule(-354)
local dirLabel = Label(win, 12, TXT)
dirLabel:SetPoint("TOPLEFT", win, "TOPLEFT", 12, -369)
dirLabel:SetText("Stack bars")
local DIRS = { { "down", "Down" }, { "up", "Up" }, { "right", "Right" }, { "left", "Left" } }
local dirButtons = {}
local function RefreshDirs()
	for i = 1, 4 do
		if DIRS[i][1] == SD.dir then
			dirButtons[i].bg:SetTexture(ACCENT[1] * 0.55, ACCENT[2] * 0.55, ACCENT[3] * 0.55)
		else
			dirButtons[i].bg:SetTexture(0.15, 0.17, 0.23)
		end
	end
end
for i = 1, 4 do
	local d = DIRS[i][1]
	local b = Button(98 + (i - 1) * 169, -362, 163, DIRS[i][2], function()
		SD.dir = d
		Pin()
		Save()
		RefreshDirs()
		ApplyStyle()
	end)
	b.bg = b.bg2
	dirButtons[i] = b
	b:SetScript("OnLeave", function() RefreshDirs() end)
end
table.insert(switches, { Refresh = RefreshDirs })

-- While the window is open the bar shows example shields when no shield is up.
win:SetScript("OnShow", function()
	demoOn = true
	RefreshAll()
	StartDemo()
	Update()
end)
win:SetScript("OnHide", function()
	demoOn = false
	StopDemo()
	Update()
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
-- logging in, reloading and zoning (to pick up shields that are already on you)
bar:RegisterEvent("PLAYER_ENTERING_WORLD")
-- entering and leaving combat (for "Only in combat")
bar:RegisterEvent("PLAYER_REGEN_DISABLED")
bar:RegisterEvent("PLAYER_REGEN_ENABLED")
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
		DEFAULT_CHAT_FRAME:AddMessage("ShieldsUp: /su to open up the menu")
		-- nampower 4.5.0 and later sends melee hits to addons that register AUTO_ATTACK_OTHER,
		-- so ShieldsUp leaves nampower's settings (NP_EnableAutoAttackEvents) alone.
		if ShieldsUpDB then
			if ShieldsUpDB[1] then
				bar:ClearAllPoints()
				bar:SetPoint(ShieldsUpDB[1], UIParent, ShieldsUpDB[2], ShieldsUpDB[3], ShieldsUpDB[4])
			end
			if ShieldsUpDB[17] ~= nil then
				showTimer = ShieldsUpDB[17]
			end
			if ShieldsUpDB[18] then
				SD.dir = ShieldsUpDB[18]
			end
			if ShieldsUpDB[6] ~= nil then
				locked = ShieldsUpDB[6]
			end
			-- The style is saved by name; a style that was removed falls back to the first one.
			for i = 1, table.getn(STYLES) do
				if STYLES[i].name == ShieldsUpDB[7] then
					styleIndex = i
				end
			end
			if ShieldsUpDB[9] then
				minimapX = ShieldsUpDB[9]
				minimapY = ShieldsUpDB[10]
			end
			if ShieldsUpDB[11] then
				scalePct = ShieldsUpDB[11]
			end
			if ShieldsUpDB[12] then
				heightPx = ShieldsUpDB[12]
			end
			if ShieldsUpDB[14] ~= nil then
				showItems = ShieldsUpDB[14]
			end
			if ShieldsUpDB[15] ~= nil then
				combatOnly = ShieldsUpDB[15]
			end
		end
		SetStyle(styleIndex)
		bar:SetScale(scalePct / 100)
		miniIcon:SetTexture(GetSpellIconTexture(GetSpellRecField(11426, "spellIconID")))
		PlaceMinimapButton()
		bar:EnableMouse(not locked)
		if not locked then
			bar:Show()
		end
		ApplyStyle()
	elseif event == "PLAYER_ENTERING_WORLD" then
		-- Shields already on you (after a login or /reload no "buff added" event comes for them).
		-- nampower: GetPlayerAuraDuration(slot) gives spell id and time left; auraLevels gives the caster level.
		-- Shields the bar already shows are left alone (this event also comes on every zone change).
		local levels = GetUnitField("player", "auraLevels")
		for slot = 0, 31 do
			local id, remainingMs = GetPlayerAuraDuration(slot)
			if id and id > 0 and not active[id] and ReadShield(id) then
				StartShield(id, levels[slot + 1], remainingMs)
			end
		end
	elseif event == "PLAYER_REGEN_DISABLED" then
		inCombat = true
		Update()
	elseif event == "PLAYER_REGEN_ENABLED" then
		inCombat = false
		Update()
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
