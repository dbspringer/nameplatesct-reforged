local _, ns = ...

---------------
-- LIBRARIES --
---------------
local AceAddon = LibStub("AceAddon-3.0")
local LibEasing = LibStub("LibEasing-1.0")
local SharedMedia = LibStub("LibSharedMedia-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("NameplateSCT_Reforged")
local MSQ = LibStub("Masque", true)

local NameplateSCT = AceAddon:NewAddon("NameplateSCT_Reforged", "AceConsole-3.0", "AceEvent-3.0")
NameplateSCT.frame = CreateFrame("Frame", nil, UIParent)

-------------------
-- COMPATIBILITY --
-------------------

local spellTexture = C_Spell and C_Spell.GetSpellTexture or GetSpellTexture
-- Spells that show another spell's icon: a Brand Proc's damage spell shows
-- the icon of the Demonic Brand debuff, the one players see on the mob
-- (4226151; the damage spell's own is 135827, checked in game 2026-11-22).
local ICON_OF = { [1293697] = 1293696 }
-- A Shield Spike's damage spell has only a placeholder icon (136235), so it
-- shows its item's.
local ITEM_ICON_OF = { [9784] = 6042, [9782] = 7967, [16624] = 12645 }
-- One value only: Forever's C_Spell.GetSpellTexture also gives the original
-- icon, which a list of textures would take as a second icon.
local function GetSpellTexture(spellID)
	if ITEM_ICON_OF[spellID] then
		return (C_Item.GetItemIconByID(ITEM_ICON_OF[spellID]))
	end
	return (spellTexture(ICON_OF[spellID] or spellID))
end
local GetSpellName = C_Spell and C_Spell.GetSpellName or GetSpellInfo
-- The spell whose icon the player's swing shows. The pet's swing shows the
-- pet Attack button's icon, PET_ATTACK_TEXTURE.
local AUTO_ATTACK = 6603
-- The wand's slot: 18 on Forever (tested in game, 2026-11-09).
local RANGED_SLOT = GetInventorySlotInfo("RangedSlot")
-- Forever has only the _v2 names of the Blizzard Target Text CVars.
local blizzardCvar = "floatingCombatTextCombatDamage_v2"

------------
-- LOCALS --
------------

local _
local optionsMenuName
local animating = {}
local randomX = {}
local randomY = {}

local isTrue = ns.Events.IsTrue

local function rgbToHex(r, g, b)
	return string.format("%02x%02x%02x", math.floor(255 * r), math.floor(255 * g), math.floor(255 * b))
end

local function hexToRGB(hex)
	return tonumber(hex:sub(1,2), 16)/255, tonumber(hex:sub(3,4), 16)/255, tonumber(hex:sub(5,6), 16)/255, 1
end

local animationValues = {
	["verticalUp"] = L["Vertical Up"],
	["verticalDown"] = L["Vertical Down"],
	["fountain"] = L["Fountain"],
	["rainfall"] = L["Rainfall"],
	["fireworks"] = L["Fireworks"],
	["disabled"] = L["Disabled"]
}

local fontFlags = {
	[""] = L["None"],
	["OUTLINE"] = L["Outline"],
	["THICKOUTLINE"] = L["Thick Outline"],
	["nil, MONOCHROME"] = L["Monochrome"],
	["OUTLINE , MONOCHROME"] = L["Monochrome Outline"],
	["THICKOUTLINE , MONOCHROME"] = L["Monochrome Thick Outline"]
}

local stratas = {
	[1] = L["Background"],
	[2] = L["Low"],
	[3] = L["Medium"],
	[4] = L["High"],
	[5] = L["Dialog"],
	[6] = L["Tooltip"]
}

local positionValues = {
	["TOP"] = L["Top"],
	["RIGHT"] = L["Right"],
	["BOTTOM"] = L["Bottom"],
	["LEFT"] = L["Left"],
	["TOPRIGHT"] = L["Top Right"],
	["TOPLEFT"] = L["Top Left"],
	["BOTTOMRIGHT"] = L["Bottom Right"],
	["BOTTOMLEFT"] = L["Bottom Left"],
	["CENTER"]  = L["Center"]
}

local truncateMethod = {
	['NONE'] = L["Do Not Truncate"],
	['WESTERN'] = L["Western"],
	['EASTASIA'] = L["East Asia"],
}

local inversePositions = {
	["BOTTOM"] = "TOP",
	["LEFT"] = "RIGHT",
	["TOP"] = "BOTTOM",
	["RIGHT"] = "LEFT",
	["TOPLEFT"] = "BOTTOMRIGHT",
	["TOPRIGHT"] = "BOTTOMLEFT",
	["BOTTOMLEFT"] = "TOPRIGHT",
	["BOTTOMRIGHT"] = "TOPLEFT",
	["CENTER"]  = "CENTER"
}

-- A stack of Possible Spells' icons: each next icon goes behind the one
-- before it, STACK_STEP of the icon size further from the number and across.
-- By icon Position: { away x, away y, across x, across y }. Center has no
-- side, so it steps as Right does.
local STACK_STEP = 1 / 3
local STACK_DIRECTIONS = {
	LEFT = { -1, 0, 0, 1 },
	TOPLEFT = { -1, 0, 0, 1 },
	BOTTOMLEFT = { -1, 0, 0, 1 },
	RIGHT = { 1, 0, 0, 1 },
	TOPRIGHT = { 1, 0, 0, 1 },
	BOTTOMRIGHT = { 1, 0, 0, 1 },
	CENTER = { 1, 0, 0, 1 },
	TOP = { 0, 1, 1, 0 },
	BOTTOM = { 0, -1, 1, 0 },
}

--------
-- DB --
--------
if MSQ then
    NameplateSCT.frame.MSQGroup = MSQ:Group("NameplateSCT Reforged")
end

local defaultFont = "Friz Quadrata TT"
if (SharedMedia:IsValid("font", "Bazooka")) then
	defaultFont = "Bazooka"
end

local defaults = {
	global = {
		enabled = true,
		hideTargetText = true,
		xOffset = 0,
		yOffset = 0,

		modOffTargetStrata = false,
		-- Indexes into STRATAS.
		strata = {
			target = 4,
			offTarget = 3,
		},

		font = defaultFont,
		fontFlag = "OUTLINE",
		textShadow = false,
		damageColor = true,
		defaultColor = "ffff00",
		useCritColor = false,
		critColor = "ffff00",
		useMissColor = false,
		missColor = "ffffff",

		showIcon = true,
		showSwingIcon = true,
		showPossibleIcons = false,
		enableMSQ = true,
		iconScale = 1,
		iconPosition = "RIGHT",
		xOffsetIcon = 0,
		yOffsetIcon = 0,
		xVariance = 0,
		yVariance = 0,

		truncateMethod = 'WESTERN',
		truncateLetter = true,
		commaSeperate = true,

		sizing = {
			crits = true,
			critsScale = 1.5,

			miss = false,
			missScale = 1.5,

			autoattackcritsizing = true,
		},

		animations = {
			ability = "fountain",
			crit = "verticalUp",
			miss = "verticalUp",
			autoattack = "fountain",
			autoattackcrit = "verticalUp",
			animationspeed = 1,
			fireworksRadius = 100,
			fireworksDuration = 1,
			preventOverlap = false,
			lineGap = 4,
		},

		formatting = {
			size = 20,
			alpha = 1,
		},

		useOffTargetAppearance = true,
		displayOffTargetText = true,
		offTargetFormatting = {
			size = 15,
			alpha = 0.5,
		},
		filterEnabled = false,
		-- The selected NPC Types (see Filter.NpcShows). Unlike a spell list,
		-- they fit every class, so all characters share them.
		npcTypes = { boss = false, rare = false, elite = false, normal = false, minor = false },
		inverseNPCTypes = false,
	},
	-- A spell list is for one class, so each character has its own.
	char = {
		spellFilter = "",
		inverseSpellFilter = false,
	},
}

-- The Spell Filter, read from the character's text (see Filter.ReadSpells).
-- It starts empty, so Plate Text still shows if OnInitialize fails before it
-- reads the saved text.
local spellFilter = ns.Filter.ReadSpells("", GetSpellName)

function NameplateSCT:SetSpellFilter(text)
	self.db.char.spellFilter = text
	spellFilter = ns.Filter.ReadSpells(text, GetSpellName)
end

---------------------
-- LOCAL CONSTANTS --
---------------------

local ANIMATION_VERTICAL_DISTANCE = 75

local ANIMATION_ARC_X_MIN = 50
local ANIMATION_ARC_X_MAX = 150
local ANIMATION_ARC_Y_TOP_MIN = 10
local ANIMATION_ARC_Y_TOP_MAX = 50
local ANIMATION_ARC_Y_BOTTOM_MIN = 10
local ANIMATION_ARC_Y_BOTTOM_MAX = 50

local ANIMATION_RAINFALL_X_MAX = 75
local ANIMATION_RAINFALL_Y_MIN = 50
local ANIMATION_RAINFALL_Y_MAX = 100
local ANIMATION_RAINFALL_Y_START_MIN = 5
local ANIMATION_RAINFALL_Y_START_MAX = 15

local SCHOOL_MASK_PHYSICAL, SCHOOL_MASK_HOLY, SCHOOL_MASK_FIRE, SCHOOL_MASK_NATURE = 1, 2, 4, 8
local SCHOOL_MASK_FROST, SCHOOL_MASK_SHADOW, SCHOOL_MASK_ARCANE = 16, 32, 64

-- With damage colours on, a swing takes the colour of who swung, not its
-- school's: white for the player, NameplateSCT's pet orange for the pet.
local SWING_COLORS = { player = "FFFFFF", pet = "CC8400" }

local DAMAGE_TYPE_COLORS = {
	[SCHOOL_MASK_PHYSICAL] = "FFFF00",
	[SCHOOL_MASK_HOLY] = "FFE680",
	[SCHOOL_MASK_FIRE] = "FF8000",
	[SCHOOL_MASK_NATURE] = "4DFF4D",
	[SCHOOL_MASK_FROST] = "80FFFF",
	[SCHOOL_MASK_SHADOW] = "8080FF",
	[SCHOOL_MASK_ARCANE] = "FF80FF",
	[SCHOOL_MASK_HOLY + SCHOOL_MASK_PHYSICAL] = "FFF240", -- Holystrike
	[SCHOOL_MASK_FIRE + SCHOOL_MASK_PHYSICAL] = "FFB900", -- Flamestrike
	[SCHOOL_MASK_FIRE + SCHOOL_MASK_HOLY] = "FFD266", -- Radiant
	[SCHOOL_MASK_NATURE + SCHOOL_MASK_PHYSICAL] = "AFFF23", -- Stormstrike
	[SCHOOL_MASK_HOLY + SCHOOL_MASK_NATURE] = "C1EF6E", -- Holystorm
	[SCHOOL_MASK_NATURE + SCHOOL_MASK_FIRE] = "AFB923", -- Volcanic
	[SCHOOL_MASK_FROST + SCHOOL_MASK_PHYSICAL] = "B3FF99", -- Froststrike
	[SCHOOL_MASK_HOLY + SCHOOL_MASK_FROST] = "CCF0B3", -- Holyfrost
	[SCHOOL_MASK_FROST + SCHOOL_MASK_FIRE] = "C0C080", -- Frostfire
	[SCHOOL_MASK_FROST + SCHOOL_MASK_NATURE] = "69FFAF", -- Froststorm
	[SCHOOL_MASK_SHADOW + SCHOOL_MASK_PHYSICAL] = "C6C673", -- Shadowstrike
	[SCHOOL_MASK_HOLY + SCHOOL_MASK_SHADOW] = "D3C2AC", -- Twilight
	[SCHOOL_MASK_SHADOW + SCHOOL_MASK_FIRE] = "B38099", -- Shadowflame
	[SCHOOL_MASK_SHADOW + SCHOOL_MASK_NATURE] = "6CB3B8", -- Plague
	[SCHOOL_MASK_SHADOW + SCHOOL_MASK_FROST] = "80C6FF", -- Shadowfrost
	[SCHOOL_MASK_ARCANE + SCHOOL_MASK_PHYSICAL] = "FFCC66", -- Spellstrike
	[SCHOOL_MASK_ARCANE + SCHOOL_MASK_HOLY] = "FFCC66", -- Divine
	[SCHOOL_MASK_ARCANE + SCHOOL_MASK_FIRE] = "FF808C", -- Spellfire
	[SCHOOL_MASK_ARCANE + SCHOOL_MASK_NATURE] = "AFB9AF", -- Astral
	[SCHOOL_MASK_ARCANE + SCHOOL_MASK_FROST] = "C0C0FF", -- Spellfrost
	[SCHOOL_MASK_ARCANE + SCHOOL_MASK_SHADOW] = "B980FF", -- Spellshadow
	[SCHOOL_MASK_FIRE + SCHOOL_MASK_FROST + SCHOOL_MASK_NATURE] = "0070DE", -- Elemental
	[SCHOOL_MASK_FIRE + SCHOOL_MASK_FROST + SCHOOL_MASK_ARCANE + SCHOOL_MASK_NATURE + SCHOOL_MASK_SHADOW] = "C0C0C0", -- Chromatic
	[SCHOOL_MASK_FIRE + SCHOOL_MASK_FROST + SCHOOL_MASK_ARCANE + SCHOOL_MASK_NATURE + SCHOOL_MASK_SHADOW + SCHOOL_MASK_HOLY] = "1111FF", -- Magic
	[SCHOOL_MASK_PHYSICAL + SCHOOL_MASK_FIRE + SCHOOL_MASK_FROST + SCHOOL_MASK_ARCANE + SCHOOL_MASK_NATURE + SCHOOL_MASK_SHADOW + SCHOOL_MASK_HOLY] = "FF1111", -- Chaos
}

local MISS_EVENT_STRINGS = {
	["ABSORB"] = L["Absorbed"],
	["BLOCK"] = L["Blocked"],
	["DEFLECT"] = L["Deflected"],
	["DODGE"] = L["Dodged"],
	["EVADE"] = L["Evaded"],
	["IMMUNE"] = L["Immune"],
	["MISS"] = L["Missed"],
	["PARRY"] = L["Parried"],
	["REFLECT"] = L["Reflected"],
	["RESIST"] = L["Resisted"],
}

local STRATAS = {
	"BACKGROUND",
	"LOW",
	"MEDIUM",
	"HIGH",
	"DIALOG",
	"TOOLTIP"
}

----------------
-- FONTSTRING --
----------------
local function getFontPath(fontName)
	local fontPath = SharedMedia:Fetch("font", fontName)
	if (fontPath == nil) then
		fontPath = "Fonts\\FRIZQT__.TTF"
	end
	return fontPath
end

local function applyFont(fontString, size)
	fontString:SetFont(getFontPath(NameplateSCT.db.global.font), size, NameplateSCT.db.global.fontFlag)
	if NameplateSCT.db.global.textShadow then fontString:SetShadowOffset(1,-1) else fontString:SetShadowOffset(0, 0) end
end

-- The on-target or off-target formatting for a font string's text.
local function formattingFor(isTarget)
	local global = NameplateSCT.db.global
	return (global.useOffTargetAppearance and not isTarget) and global.offTargetFormatting or global.formatting
end

local fontStringCache = {}
local frameCounter = 0
local function getFontString()
	local fontString
	local fontStringFrame
	if (next(fontStringCache)) then
		fontString = table.remove(fontStringCache)
	else
		frameCounter = frameCounter + 1
		fontStringFrame = CreateFrame("Frame", nil, UIParent)
		fontStringFrame:SetFrameStrata(STRATAS[NameplateSCT.db.global.strata.target])
		fontStringFrame:SetFrameLevel(frameCounter)
		fontString = fontStringFrame:CreateFontString()
		fontString:SetParent(fontStringFrame)
	end

	applyFont(fontString, 15)
	fontString:SetAlpha(1)
	fontString:SetDrawLayer("OVERLAY")
	fontString:SetText("")
	fontString:Show()

	if NameplateSCT.db.global.showIcon then
		local frame = fontString:GetParent()
		if not fontString.icon then
			fontString.icon = frame:CreateTexture(nil, "OVERLAY")
		end
		fontString.icon:SetAlpha(1)
		fontString.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		if NameplateSCT.db.global.removeBorder then
			fontString.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		else
			fontString.icon:SetTexCoord(0, 1, 0, 1)
		end
		fontString.icon:Hide()

		if MSQ and NameplateSCT.db.global.enableMSQ then
			if not fontString.icon.button then
				local button = CreateFrame("Button", nil, frame)
				button:EnableMouse(false)
				button:Disable()
				button:Hide()
				fontString.icon.button = button
			end
			local buttonData = {
				Icon = fontString.icon
			}
			NameplateSCT.frame.MSQGroup:AddButton(fontString.icon.button, buttonData)
			fontString.icon.skinned = true
		end
		if fontString.icon.button then
			fontString.icon.button:Show()
		end
	end
	return fontString
end

local function recycleFontString(fontString)
	fontString:SetAlpha(0)
	fontString:Hide()

	animating[fontString] = nil
	randomX[fontString] = nil
	randomY[fontString] = nil

	fontString.distance = nil
	fontString.arcTop = nil
	fontString.arcBottom = nil
	fontString.arcXDist = nil
	fontString.animation = nil
	fontString.animatingDuration = nil
	fontString.animatingStartTime = nil
	fontString.anchorFrame = nil
	fontString.push = nil
	fontString.pushTarget = nil

	fontString.unit = nil
	fontString.wasTarget = nil

	fontString.pow = nil
	fontString.startHeight = nil
	fontString.NSCTFontSize = nil

	if fontString.icon then
		fontString.icon:ClearAllPoints()
		fontString.icon:SetAlpha(0)
		fontString.icon:Hide()
		if fontString.icon.button then
			NameplateSCT.frame.MSQGroup:RemoveButton(fontString.icon.button)
			fontString.icon.skinned = nil
			fontString.icon.button:Hide()
			fontString.icon.button:ClearAllPoints()
		end
	end
	if fontString.stackIcons then
		for _, icon in pairs(fontString.stackIcons) do
			icon:ClearAllPoints()
			icon:Hide()
			if icon.skinned then
				NameplateSCT.frame.MSQGroup:RemoveButton(icon.button)
				icon.skinned = nil
			end
			if icon.button then
				icon.button:Hide()
				icon.button:ClearAllPoints()
			end
		end
	end
	fontString.iconCount = nil

	fontString:ClearAllPoints()

	table.insert(fontStringCache, fontString)
end

----------------
-- NAMEPLATES --
----------------

local function adjustStrata()
	local strata = NameplateSCT.db.global.strata
	if not NameplateSCT.db.global.modOffTargetStrata then
		strata.offTarget = math.max(strata.target - 1, 1)
	end
end

----------
-- CORE --
----------

function NameplateSCT:ConvertDB()
	-- Made here, not in OnEnable: OnInitialize can Disable the addon, which
	-- skips OnEnable, and /nsctr forget still wipes this table.
	if type(NameplateSCT.db.global.spellFacts) ~= "table" then
		NameplateSCT.db.global.spellFacts = {}
	end
end

function NameplateSCT:OnInitialize()
	-- setup db
	self.db = LibStub("AceDB-3.0"):New("NameplateSCTReforgedDB", defaults, true)

	-- Adjust anything that was edited in the db to be correct
	self:ConvertDB()

	-- setup chat commands
	self:RegisterChatCommand("nsctr", "ChatCommand")

	-- setup menu
	self:RegisterMenu()

	self:SetSpellFilter(self.db.char.spellFilter)

	-- if the addon is turned off in db, turn it off
	if (self.db.global.enabled == false) then
		self:Disable()
	end
end

-- The player's own Blizzard Target Text setting, kept while the addon hides
-- that text, so it comes back when the option goes off, when the addon is
-- disabled, and at logout. A crash leaves the player's setting as it was
-- (tested: after a force-quit, the CVar read 1 at the next login).
local savedTargetText

local function hideTargetText()
	if savedTargetText == nil then
		savedTargetText = GetCVar(blizzardCvar)
	end
	SetCVar(blizzardCvar, 0)
end

-- A value other than the addon's 0 is a newer choice, from Blizzard's options
-- or another addon, so it stays.
local function restoreTargetText()
	if savedTargetText ~= nil and GetCVar(blizzardCvar) == "0" then
		SetCVar(blizzardCvar, savedTargetText)
	end
	savedTargetText = nil
end

local noPlateNoticeShown = false

-- Your Hit on a unit with no Nameplate shows nothing. When enemy nameplates
-- are off, that is every Hit, so the player gets one notice each time the UI
-- loads (at login or /reload). It names the player's own key for enemy
-- nameplates, as the key binding window shows it.
function NameplateSCT:NoPlate()
	if noPlateNoticeShown or GetCVar("nameplateShowEnemies") == "1" then
		return
	end
	noPlateNoticeShown = true
	local key = GetBindingKey("NAMEPLATES")
	if key then
		ns.Say(L["Your hit has no enemy nameplate to show on. Press %s to turn on enemy nameplates."]:format(GetBindingText(key)))
	else
		ns.Say(L["Your hit has no enemy nameplate to show on. Turn on enemy nameplates in the game's options."])
	end
end

function NameplateSCT:OnEnable()
	self:RegisterEvent("NAME_PLATE_UNIT_ADDED")
	self:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
	self:RegisterEvent("PLAYER_LOGOUT", restoreTargetText)
	if self.db.global.hideTargetText then
		hideTargetText()
	end
	ns.LogFilterWindow.Start()
	self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
	self:CheckRangedItem()
	ns.Events.Start(function(hit, spellID, late, swinger, _, _, possible)
		self:ShowHit(hit, spellID, late, swinger, possible)
	end, function()
		self:NoPlate()
	end, self.db.global.spellFacts)

	self.db.global.enabled = true
end

function NameplateSCT:OnDisable()
	-- First, so an error below cannot leave Blizzard Target Text off.
	restoreTargetText()
	self:UnregisterAllEvents()
	ns.Events.Stop()
	ns.LogFilterWindow.Stop()

	for fontString, _ in pairs(animating) do
		recycleFontString(fontString)
	end

	self.db.global.enabled = false
end


---------------
-- ANIMATION --
---------------
local function verticalPath(elapsed, duration, distance)
	return 0, LibEasing.InQuad(elapsed, 0, distance, duration)
end

local function arcPath(elapsed, duration, xDist, yStart, yTop, yBottom)
	local x, y
	local progress = elapsed/duration

	x = progress * xDist

	-- progress 0 to 1
	-- at progress 0, y = yStart
	-- at progress 0.5 y = yTop
	-- at progress 1 y = yBottom

	-- -0.25a + .5b + yStart = yTop
	-- -a + b + yStart = yBottom

	-- -0.25a + .5b + yStart = yTop
	-- .5b + yStart - yTop = 0.25a
	-- 2b + 4yStart - 4yTop = a

	-- -(2b + 4yStart - 4yTop) + b + yStart = yBottom
	-- -2b - 4yStart + 4yTop + b + yStart = yBottom
	-- -b - 3yStart + 4yTop = yBottom

	-- -3yStart + 4yTop - yBottom = b

	-- 2(-3yStart + 4yTop - yBottom) + 4yStart - 4yTop = a
	-- -6yStart + 8yTop - 2yBottom + 4yStart - 4yTop = a
	-- -2yStart + 4yTop - 2yBottom = a

	-- -3yStart + 4yTop - yBottom = b
	-- -2yStart + 4yTop - 2yBottom = a

	local a = -2 * yStart + 4 * yTop - 2 * yBottom
	local b = -3 * yStart + 4 * yTop - yBottom

	y = -a * math.pow(progress, 2) + b * progress + yStart

	return x, y
end

local function powSizing(elapsed, duration, start, middle, finish)
	if (elapsed/duration < 0.5) then
		return LibEasing.OutQuint(elapsed, start, middle - start, duration/2)
	end
	return LibEasing.InQuint(elapsed - elapsed/2, middle, finish - middle, duration/2)
end

-- The region that sets an icon's size and place: the Masque button when skinned.
-- An icon stays skinned or not until its Hit ends, so a change to Enable Masque
-- takes effect from the next Hit.
local function iconRegion(icon)
	return icon.skinned and icon.button or icon
end

-- The font string's icon at place i of its stack, ready to show: the first
-- is its own icon, and each next one, made when first needed, draws behind
-- the one before it. Masque skins each one, as it does the first.
local function stackIcon(fontString, i)
	if i == 1 then
		return fontString.icon
	end
	fontString.stackIcons = fontString.stackIcons or {}
	local icon = fontString.stackIcons[i]
	local frame = fontString:GetParent()
	if not icon then
		icon = frame:CreateTexture(nil, "OVERLAY", nil, 1 - i)
		fontString.stackIcons[i] = icon
	end
	local global = NameplateSCT.db.global
	if global.removeBorder then
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	else
		icon:SetTexCoord(0, 1, 0, 1)
	end
	if MSQ and global.enableMSQ and not icon.skinned then
		if not icon.button then
			local button = CreateFrame("Button", nil, frame)
			button:EnableMouse(false)
			button:Disable()
			icon.button = button
		end
		local first = fontString.icon.button
		icon.button:SetFrameLevel(math.max(0, (first and first:GetFrameLevel() or frame:GetFrameLevel()) - i + 1))
		NameplateSCT.frame.MSQGroup:AddButton(icon.button, { Icon = icon })
		icon.skinned = true
	end
	return icon
end

-- Sizes and places the font string's icons for a text of this size. One
-- icon goes at its Position. A stack goes away from the number one step per
-- icon, and its middle across is where one icon goes.
local function placeIcons(fontString, size)
	local global = NameplateSCT.db.global
	local iconSize = size * global.iconScale
	local step = iconSize * STACK_STEP
	local direction = STACK_DIRECTIONS[global.iconPosition] or STACK_DIRECTIONS.RIGHT
	local count = fontString.iconCount
	for i = 1, count do
		local away, across = i - 1, i - 1 - (count - 1) / 2
		local icon = i == 1 and fontString.icon or fontString.stackIcons[i]
		local region = iconRegion(icon)
		region:SetSize(iconSize, iconSize)
		-- Masque sizes a skinned icon from its button's size, but on a Nameplate
		-- in combat that size is secret, so Masque would keep an older one, from
		-- an earlier Hit. Older Masque has no SetFrameSize.
		local group = NameplateSCT.frame.MSQGroup
		if icon.skinned and group.SetFrameSize then
			group:SetFrameSize(iconSize, iconSize, icon.button)
		end
		region:SetPoint(inversePositions[global.iconPosition], fontString, global.iconPosition,
			global.xOffsetIcon + (direction[1] * away + direction[3] * across) * step,
			global.yOffsetIcon + (direction[2] * away + direction[4] * across) * step)
	end
end

-- CSS linear() points
local linearPoints = {
	{0, 0},
	{0.036, 0.21},
	{0.074, 0.402},
	{0.113, 0.568},
	{0.153, 0.711},
	{0.173, 0.772},
	{0.194, 0.83},
	{0.215, 0.882},
	{0.237, 0.929},
	{0.259, 0.97},
	{0.282, 1.008},
	{0.306, 1.04},
	{0.33, 1.067},
	{0.349, 1.084},
	{0.369, 1.099},
	{0.389, 1.111},
	{0.41, 1.12},
	{0.432, 1.127},
	{0.454, 1.13},
	{0.477, 1.132},
	{0.501, 1.13},
	{0.54, 1.124},
	{0.585, 1.111},
	{0.629, 1.095},
	{0.755, 1.044},
	{0.795, 1.03},
	{0.832, 1.019},
	{0.873, 1.01},
	{0.913, 1.004},
	{0.954, 1.001},
	{1, 1}
}

local function GetLinearEasing(p)
	if p <= 0 then return linearPoints[1][2] end
	if p >= 1 then return linearPoints[#linearPoints][2] end

	for i = 1, #linearPoints - 1 do
		local p1 = linearPoints[i]
		local p2 = linearPoints[i+1]
		if p >= p1[1] and p < p2[1] then
			local percent = (p - p1[1]) / (p2[1] - p1[1])
			return p1[2] + (p2[2] - p1[2]) * percent
		end
	end
	return linearPoints[#linearPoints][2]
end

-- The Grace Period: when a Nameplate hides, its Plate Text finishes its
-- animation there, so a killing blow is not lost. No addon can measure a
-- Nameplate on Forever ("Can't measure restricted regions"), but a hidden
-- Nameplate frame stays where its unit was, so the text stays anchored to it.
-- The text lets go of the token, which can soon name another unit, and ends
-- when the frame shows another unit (see NAME_PLATE_UNIT_ADDED).
local function startGracePeriod(fontString)
	fontString.unit = nil
end

-- Where a text's path puts it after elapsed seconds, as x and y offsets
-- from its Nameplate, before the global offset, Y Variance, and push.
local function pathOffsets(fontString, elapsed, global)
	local xOffset, yOffset = 0, 0
	if (fontString.animation == "verticalUp") then
		xOffset, yOffset = verticalPath(elapsed, fontString.animatingDuration, fontString.distance)
	elseif (fontString.animation == "verticalDown") then
		xOffset, yOffset = verticalPath(elapsed, fontString.animatingDuration, -fontString.distance)
	elseif (fontString.animation == "fountain") then
		xOffset, yOffset = arcPath(elapsed, fontString.animatingDuration, fontString.arcXDist, 0, fontString.arcTop, fontString.arcBottom)
	elseif (fontString.animation == "rainfall") then
		_, yOffset = verticalPath(elapsed, fontString.animatingDuration, -fontString.distance)
		xOffset = fontString.rainfallX
		yOffset = yOffset + fontString.rainfallStartY
	elseif (fontString.animation == "fireworks") then
		-- Fireworks effect: radiates outward from the configured starting radius circle
		local angle = fontString.fireworksAngle
		local progress = elapsed / fontString.animatingDuration
		-- Use custom linear() easing function
		local easedProgress = GetLinearEasing(progress)
		local distance = fontString.fireworksDistance * easedProgress

		 -- Get the configured starting radius
		local startRadius = global.animations.fireworksRadius
		xOffset = (startRadius + distance) * math.cos(angle)
		yOffset = (startRadius + distance) * math.sin(angle)
	end
	return xOffset, yOffset
end

local function AnimationOnUpdate(_, frameElapsed)
	if (next(animating)) then
		local now, global = GetTime(), NameplateSCT.db.global
		for fontString, _ in pairs(animating) do
			local elapsed = now - fontString.animatingStartTime
			if (elapsed > fontString.animatingDuration) then
				-- the animation is over
				recycleFontString(fontString)
			else
				-- Plate Text in its Grace Period keeps the look it had on its Nameplate.
				local isTarget = fontString.wasTarget
				if fontString.unit then
					isTarget = isTrue(UnitIsUnit(fontString.unit, "target"))
					fontString.wasTarget = isTarget
				end

				-- frame level; each font string has its own parent frame, which keeps
				-- its strata through a recycle
				local strataRequired = STRATAS[isTarget and global.strata.target or global.strata.offTarget]
				if fontString.NSCTStrata ~= strataRequired then
					fontString.NSCTStrata = strataRequired
					fontString:GetParent():SetFrameStrata(strataRequired)
				end

				-- alpha
				local startAlpha = formattingFor(isTarget).alpha

				local alpha = LibEasing.InExpo(elapsed, startAlpha, -startAlpha, fontString.animatingDuration)
				if alpha > 1 then alpha = 1 elseif alpha < 0 then alpha = 0 end -- avoid rare occurences of eg: 1.0003 from the Lib being used to set Alpha
				fontString:SetAlpha(alpha)

				-- sizing
				if (fontString.pow) then
					local height = fontString.startHeight
					local size = height
					if (elapsed < fontString.animatingDuration/6) then
						fontString:SetText(fontString.NSCTText)
						size = powSizing(elapsed, fontString.animatingDuration/6, height/2, height*2, height)
						fontString:SetTextHeight(size)
					else
						fontString.pow = nil
						fontString:SetTextHeight(height)
						applyFont(fontString, fontString.NSCTFontSize)
						fontString:SetText(fontString.NSCTText)
					end
					if fontString.iconCount then
						placeIcons(fontString, size)
					end
				end

				-- position
				local xOffset, yOffset = pathOffsets(fontString, elapsed, global)

				-- Prevent Overlap: the text glides to where newer text pushed it.
				if fontString.push ~= fontString.pushTarget then
					fontString.push = ns.Overlap.Glide(fontString.push, fontString.pushTarget, frameElapsed)
				end
				yOffset = yOffset + fontString.push

				if fontString.unit and not fontString.anchorFrame:IsShown() then
					startGracePeriod(fontString)
				end

				if fontString.animation == "fireworks" then
					-- -- Fireworks effect ignores global offset and random jitter, always relative to center
					fontString:SetPoint("CENTER", fontString.anchorFrame, "CENTER", xOffset, yOffset)
				else
					fontString:SetPoint("CENTER", fontString.anchorFrame, "CENTER", global.xOffset + xOffset + randomX[fontString], global.yOffset + yOffset + randomY[fontString])
				end
			end
		end
		if MSQ and global.enableMSQ then
			NameplateSCT.frame.MSQGroup:ReSkin()
		end
	else
		-- nothing in the animation list, so just kill the onupdate
		NameplateSCT.frame:SetScript("OnUpdate", nil)
	end
end

local arcDirection = 1
function NameplateSCT:Animate(fontString, anchorFrame, duration, animation)
	animation = animation or "verticalUp"

	fontString.animation = animation
	fontString.animatingDuration = duration
	fontString.animatingStartTime = GetTime()
	fontString.anchorFrame = anchorFrame
	fontString.push = 0
	fontString.pushTarget = 0

	if (animation == "verticalUp" or animation == "verticalDown") then
		fontString.distance = ANIMATION_VERTICAL_DISTANCE
	elseif (animation == "fountain") then
		fontString.arcTop = math.random(ANIMATION_ARC_Y_TOP_MIN, ANIMATION_ARC_Y_TOP_MAX)
		fontString.arcBottom = -math.random(ANIMATION_ARC_Y_BOTTOM_MIN, ANIMATION_ARC_Y_BOTTOM_MAX)
		fontString.arcXDist = arcDirection * math.random(ANIMATION_ARC_X_MIN, ANIMATION_ARC_X_MAX)

		arcDirection = arcDirection * -1
	elseif (animation == "rainfall") then
		fontString.distance = math.random(ANIMATION_RAINFALL_Y_MIN, ANIMATION_RAINFALL_Y_MAX)
		fontString.rainfallX = math.random(-ANIMATION_RAINFALL_X_MAX, ANIMATION_RAINFALL_X_MAX)
		fontString.rainfallStartY = -math.random(ANIMATION_RAINFALL_Y_START_MIN, ANIMATION_RAINFALL_Y_START_MAX)
	elseif (animation == "fireworks") then
		fontString.fireworksAngle = math.random() * 2 * math.pi
		fontString.fireworksDistance = math.random(80, 150)
	end

	animating[fontString] = true
	randomX[fontString] = NameplateSCT.db.global.xVariance > 0 and math.random(-NameplateSCT.db.global.xVariance, NameplateSCT.db.global.xVariance) or 0
	randomY[fontString] = NameplateSCT.db.global.yVariance > 0 and math.random(-NameplateSCT.db.global.yVariance, NameplateSCT.db.global.yVariance) or 0

	-- start onupdate if it's not already running
	if (NameplateSCT.frame:GetScript("OnUpdate") == nil) then
		NameplateSCT.frame:SetScript("OnUpdate", AnimationOnUpdate)
	end
end


------------
-- EVENTS --
------------

function NameplateSCT:NAME_PLATE_UNIT_REMOVED(event, unitID)
	for fontString, _ in pairs(animating) do
		if fontString.unit == unitID then
			startGracePeriod(fontString)
		end
	end
end

-- The game gives hidden Nameplate frames to new units. Any text on this frame
-- belongs to an earlier unit, even text that started after that unit's
-- Nameplate hid (a late Hit), so it ends before it can show on the new unit.
function NameplateSCT:NAME_PLATE_UNIT_ADDED(event, unitID)
	local plate = C_NamePlate.GetNamePlateForUnit(unitID)
	for fontString, _ in pairs(animating) do
		if fontString.anchorFrame == plate then
			recycleFontString(fontString)
		end
	end
end

-------------
-- DISPLAY --
-------------

local eastAsiaLetter = L["Truncate Letter East Asia"]

-- swinger is whose swing the text looks like, "player" or "pet", or nil for
-- a Hit that looks like no swing. textures is the list of icon textures, or
-- nil for none.
function NameplateSCT:DamageEvent(where, swinger, amount, school, crit, textures)
	if not issecretvalue(amount) then
		amount = amount or 0
	end

	local text, color, animation
	local pow = crit

	-- select an animation
	if (swinger and crit) then
		animation = self.db.global.animations.autoattackcrit
	elseif (swinger) then
		animation = self.db.global.animations.autoattack
	elseif (crit) then
		animation = self.db.global.animations.crit
	else
		animation = self.db.global.animations.ability
	end

	-- skip if this damage event is disabled
	if (animation == "disabled") then
		return
	end

	local isTarget = where.isTarget

	if (not isTarget and not self.db.global.displayOffTargetText) then
		return
	end

	local size = formattingFor(isTarget).size

	-- Icon only draws just the icons, so a Hit shows its number when it would
	-- have no icon: icons are off, or its texture is not known.
	local iconOnly = NameplateSCT.db.global.showIconOnly and NameplateSCT.db.global.showIcon and textures ~= nil
    if not iconOnly then
        -- truncate
        text = ns.Amount.Format(amount, self.db.global, eastAsiaLetter)
        color = self:TextColor(school, swinger, crit)
    end

	-- embiggen crit's size
	if (self.db.global.sizing.crits and crit) then
		if (swinger and not self.db.global.sizing.autoattackcritsizing) then
			-- don't embiggen autoattacks
			pow = false
		else
			size = size * self.db.global.sizing.critsScale
		end
	end

	-- make sure that size is larger than 5
	if (size < 5) then
		size = 5
	end

    if iconOnly then
        self:DisplayIconWithoutText(where, size, animation, textures, pow)
    else
        self:DisplayText(where, text, color, size, animation, textures, pow)
    end
end

function NameplateSCT:MissEvent(where, missType, textures)
	local animation = self.db.global.animations.miss
	local color = self.db.global.useMissColor and self.db.global.missColor or defaults.global.missColor

	-- No animation set, cancel out
	if (animation == "disabled") then return end

	local size = formattingFor(where.isTarget).size

	-- embiggen miss size
	if self.db.global.sizing.miss then
		size = size * self.db.global.sizing.missScale
	end

	self:DisplayText(where, MISS_EVENT_STRINGS[missType], color, size, animation, textures, true)
end

-- fn of each spell ID, or nil when fn gives none for one of them.
local function allOf(spellIDs, fn)
	local values = {}
	for i, spellID in ipairs(spellIDs) do
		values[i] = fn(spellID)
		if values[i] == nil then
			return nil
		end
	end
	return values
end

-- Plate Text for Your Hit on an enemy Nameplate. A swing gets the autoattack
-- animation, the colour of who swung, and its Swing Icon unless the player
-- turned that off: swinger is "player", "pet", or nil for a Hit that is no
-- swing. A Physical Shot looks like the player's swing, with its own icon,
-- which the same option hides; the Spell Filter's melee key word still
-- leaves it out. spellID, from Spell Identity, gives the
-- icon, and is nil when the spell is not known. possible, the Hit's Possible
-- Spells or nil, gives a stack of their icons when the player turned that on,
-- and the Spell Filter reads it either way.
-- late is the Nameplate as it hid, for a late Hit (see Flow.New).
function NameplateSCT:ShowHit(hit, spellID, late, swinger, possible)
	-- Where the text goes. A late Hit's token can name another unit by now,
	-- so its text has no unit: it starts in the Grace Period on the frame its
	-- Nameplate hid with, and keeps the look it had then.
	local where
	if late then
		where = { frame = late.frame, isTarget = late.wasTarget == true }
	else
		where = { unit = hit.unit, frame = C_NamePlate.GetNamePlateForUnit(hit.unit),
			isTarget = isTrue(UnitIsUnit(hit.unit, "target")) }
	end
	if self.db.global.filterEnabled then
		local name = spellID and GetSpellName(spellID)
		-- A spell with no name cannot be listed.
		local possibleNames = possible and allOf(possible, GetSpellName)
		if not ns.Filter.SpellShows(spellFilter, self.db.char.inverseSpellFilter, name, hit.action, swinger ~= nil,
			possibleNames) then
			return
		end
		local npcType
		if late then
			npcType = ns.Filter.NpcType(late.classification, late.isBoss, late.isPlayer)
		else
			local unit = hit.unit
			npcType = ns.Filter.NpcType(UnitClassification(unit), UnitIsBossMob(unit), UnitIsPlayer(unit))
		end
		if not ns.Filter.NpcShows(self.db.global.npcTypes, self.db.global.inverseNPCTypes, npcType) then
			return
		end
	end
	-- A shot whose spell is not sure is still a Physical Shot when each of its
	-- Possible Spells is one.
	local physicalShot
	if spellID then
		physicalShot = ns.IsPhysicalShot(spellID)
	elseif possible then
		physicalShot = allOf(possible, function(possibleID)
			return ns.IsPhysicalShot(possibleID) or nil
		end) ~= nil
	end
	local textures
	if self.db.global.showIcon and not (physicalShot and not self.db.global.showSwingIcon) then
		-- A missing texture shows no icon, and a stack shows only when each of
		-- its spells has one.
		if spellID then
			textures = allOf({ spellID }, GetSpellTexture)
		elseif possible and self.db.global.showPossibleIcons then
			textures = allOf(possible, GetSpellTexture)
		elseif swinger and self.db.global.showSwingIcon then
			textures = swinger == "pet" and { PET_ATTACK_TEXTURE } or allOf({ AUTO_ATTACK }, GetSpellTexture)
		end
	end
	if hit.action == "WOUND" then
		local school = not issecretvalue(hit.school) and hit.school or nil
		local crit = not issecretvalue(hit.descriptor) and hit.descriptor == "CRITICAL"
		local looksLike = swinger or physicalShot and "player" or nil
		self:DamageEvent(where, looksLike, hit.amount, school, crit, textures)
	elseif MISS_EVENT_STRINGS[hit.action] then
		self:MissEvent(where, hit.action, textures)
	end
end

-- Clears the Spell Facts in place, as Spell Identity holds the same table.
function NameplateSCT:ForgetSpellFacts()
	wipe(self.db.global.spellFacts)
	ns.Say(L["Forgot your wand's school. Shoot's icon comes back from your second hit with it."])
end

-- The wand sets Shoot's school, so the Spell Facts belong to the ranged item
-- that taught them. Another ranged item clears them: Pairing prefers Hits of
-- the learned school, so a stale school lets other players' Hits take the
-- new wand's shot lines and teach the old school again. The facts are
-- account-wide, so this also covers a character with another wand. With no
-- ranged item they stay, so a wand taken off and on keeps its school.
function NameplateSCT:CheckRangedItem()
	local itemID = GetInventoryItemID("player", RANGED_SLOT)
	if not itemID or issecretvalue(itemID) then
		return
	end
	local global = self.db.global
	if global.spellFactsItem ~= itemID then
		wipe(global.spellFacts)
		global.spellFactsItem = itemID
	end
end

function NameplateSCT:PLAYER_EQUIPMENT_CHANGED(_, slot)
	if slot == RANGED_SLOT then
		self:CheckRangedItem()
	end
end

-- Shows a font string's icons, when it has some, and starts its animation on
-- the Nameplate. textures is the list of their textures, or nil.
local function startPlateText(fontString, where, size, animation, textures)
	-- A late Hit's text is in the Grace Period from the start, and other text
	-- can enter it before its first update, so wasTarget is set here.
	fontString.unit = where.unit
	fontString.wasTarget = where.isTarget

	local global = NameplateSCT.db.global
	local icon = fontString.icon
	local skinned = MSQ and global.enableMSQ
	if global.showIcon and textures then
		fontString.iconCount = #textures
		for i, texture in ipairs(textures) do
			local shown = stackIcon(fontString, i)
			shown:Show()
			shown:SetTexture(texture)
			if skinned then
				shown.button:Show()
			end
		end
		placeIcons(fontString, size)
	elseif icon then
		icon:Hide()
		if skinned then
			icon.button:Hide()
		end
	end

	local duration = global.animations.animationspeed
	if animation == "fireworks" then
		duration = global.animations.fireworksDuration
	end
	NameplateSCT:Animate(fontString, where.frame, duration, animation)
	if global.animations.preventOverlap then
		local iconSize = global.showIcon and textures and size * global.iconScale or nil
		local now = GetTime()
		ns.Overlap.Push(animating, fontString, ns.Overlap.Line(size, iconSize, global.animations.lineGap), function(text, dt)
			local elapsed = now + dt - text.animatingStartTime
			if elapsed > text.animatingDuration then
				return nil
			end
			local _, y = pathOffsets(text, elapsed, global)
			return y + randomY[text]
		end)
	end
end

-- The text takes its colour from SetTextColor, not from a colour code joined
-- to it: a Secret Amount's text is a secret, and a join with one is not known
-- to work.
function NameplateSCT:DisplayText(where, text, color, size, animation, textures, pow)
	if (not where.frame) then
		return
	end

	local fontString = getFontString()
	fontString.NSCTText = text
	fontString:SetText(text)
	fontString:SetTextColor(hexToRGB(color))

	fontString.NSCTFontSize = size
	applyFont(fontString, size)
	fontString.startHeight = fontString:GetStringHeight()
	fontString.pow = pow

	-- A font string that shows a secret can give a secret height (unverified).
	if (issecretvalue(fontString.startHeight)) then
		fontString.startHeight = size
	elseif (fontString.startHeight <= 0) then
		fontString.startHeight = 5
	end

	startPlateText(fontString, where, size, animation, textures)
end

-- DamageEvent keeps size at 5 or more, so it serves as the start height.
function NameplateSCT:DisplayIconWithoutText(where, size, animation, textures, pow)
	if (not where.frame) then
		return
	end

	local fontString = getFontString()
	fontString.NSCTText = ""
	fontString.NSCTFontSize = size
	fontString.startHeight = size
	fontString.pow = pow

	startPlateText(fontString, where, size, animation, textures)
end

-- The hex colour of a damage text. swinger is as in DamageEvent.
function NameplateSCT:TextColor(school, swinger, crit)
	if crit and self.db.global.useCritColor then
		return self.db.global.critColor
	elseif self.db.global.damageColor and swinger then
		-- Before the school: a swing's school is Physical, whose yellow
		-- physical abilities share.
		return SWING_COLORS[swinger]
	elseif self.db.global.damageColor and school and DAMAGE_TYPE_COLORS[school] then
		return DAMAGE_TYPE_COLORS[school]
	end
	return self.db.global.defaultColor
end

-------------
-- OPTIONS --
-------------

local menu = {
	name = L["NameplateSCT Reforged"],
	handler = NameplateSCT,
	type = 'group',
	args = {
		nameplatesEnabled = {
			type = 'description',
			name = "|cFFFF0000"..L["YOUR ENEMY NAMEPLATES ARE DISABLED, NAMEPLATESCT WILL NOT WORK!!"].."|r",
			hidden = function() return GetCVar("nameplateShowEnemies") == "1" end,
			order = 1,
			width = "full",
		},
		enable = {
			type = 'toggle',
			name = L["Enable"],
			desc = L["If the addon is enabled."],
			get = "IsEnabled",
			set = function(_, newValue) if (not newValue) then NameplateSCT:Disable() else NameplateSCT:Enable() end end,
			order = 4,
			width = "full",
		},

		hideTargetText = {
			type = 'toggle',
			name = L["Hide Blizzard Target Text"],
			desc = L["Hide the damage numbers that the game draws over the unit you hit. Turn this off, or the addon, to get them back the way you had them."],
			get = function() return NameplateSCT.db.global.hideTargetText end,
			set = function(_, newValue)
				NameplateSCT.db.global.hideTargetText = newValue
				if not NameplateSCT:IsEnabled() then
					return
				end
				if newValue then
					hideTargetText()
				else
					restoreTargetText()
				end
			end,
			order = 5,
			width = "full",
		},

		animations = {
			type = 'group',
			name = L["Animations"],
			order = 30,
			inline = true,
			disabled = function() return not NameplateSCT.db.global.enabled end,
			args = {
				speed = {
					type = 'range',
					name = L["Text Duration"],
					desc = L["Seconds that text stays on screen. Default: 1. Fireworks has its own duration."],
					min = 0.5,
					max = 2,
					step = .1,
					get = function() return NameplateSCT.db.global.animations.animationspeed end,
					set = function(_, newValue) NameplateSCT.db.global.animations.animationspeed = newValue end,
					order = 1,
					width = "full",
				},
				preventOverlap = {
					type = 'toggle',
					name = L["Prevent Overlap"],
					desc = L["New text on a nameplate moves older text with the same animation out of its way. Fountain and Fireworks keep their own spread."],
					get = function() return NameplateSCT.db.global.animations.preventOverlap end,
					set = function(_, newValue) NameplateSCT.db.global.animations.preventOverlap = newValue end,
					order = 1.05,
					width = "full",
				},
				lineGap = {
					type = 'range',
					name = L["Line Gap"],
					desc = L["Pixels of space between text that Prevent Overlap moves apart. Below 0, text moves closer together, and icons can overlap. Default: 4."],
					min = -5,
					max = 20,
					step = 1,
					hidden = function() return not NameplateSCT.db.global.animations.preventOverlap end,
					get = function() return NameplateSCT.db.global.animations.lineGap end,
					set = function(_, newValue) NameplateSCT.db.global.animations.lineGap = newValue end,
					order = 1.1,
					width = "full",
				},
				fireworksSettings = {
					type = 'header',
					name = L["Fireworks Settings"],
					order = 1.2,
				},
				fireworksRadius = {
					type = 'range',
					name = L["Fireworks Radius"],
					desc = L["Start radius for fireworks animation"],
					min = 0,
					max = 200,
					step = 20,
					get = function() return NameplateSCT.db.global.animations.fireworksRadius end,
					set = function(_, newValue) NameplateSCT.db.global.animations.fireworksRadius = newValue end,
					order = 1.3,
					width = "normal",
				},
				fireworksDuration = {
					type = 'range',
					name = L["Fireworks Duration"],
					desc = L["Duration of the fireworks animation"],
					min = 0.5,
					max = 3,
					step = 0.5,
					get = function() return NameplateSCT.db.global.animations.fireworksDuration end,
					set = function(_, newValue) NameplateSCT.db.global.animations.fireworksDuration = newValue end,
					order = 1.4,
					width = "normal",
				},
				fireworksSpacer = {
					type = 'description',
					name = "",
					order = 1.5,
					width = "full",
				},
				ability = {
					type = 'select',
					name = L["Abilities"],
					desc = "",
					get = function() return NameplateSCT.db.global.animations.ability end,
					set = function(_, newValue) NameplateSCT.db.global.animations.ability = newValue end,
					values = animationValues,
					order = 2,
				},
				crit = {
					type = 'select',
					name = L["Criticals"],
					desc = "",
					get = function() return NameplateSCT.db.global.animations.crit end,
					set = function(_, newValue) NameplateSCT.db.global.animations.crit = newValue end,
					values = animationValues,
					order = 3,
				},
				miss = {
					type = 'select',
					name = L["Miss/Parry/Dodge/etc"],
					desc = "",
					get = function() return NameplateSCT.db.global.animations.miss end,
					set = function(_, newValue) NameplateSCT.db.global.animations.miss = newValue end,
					values = animationValues,
					order = 4,
				},
				autoattack = {
					type = 'select',
					name = L["Auto Attacks"],
					desc = "",
					get = function() return NameplateSCT.db.global.animations.autoattack end,
					set = function(_, newValue) NameplateSCT.db.global.animations.autoattack = newValue end,
					values = animationValues,
					order = 5,
				},
				autoattackcrit = {
					type = 'select',
					name = L["Criticals"],
					desc = L["Auto attacks that are critical hits"],
					get = function() return NameplateSCT.db.global.animations.autoattackcrit end,
					set = function(_, newValue) NameplateSCT.db.global.animations.autoattackcrit = newValue end,
					values = animationValues,
					order = 6,
				},
				autoattackcritsizing = {
					type = 'toggle',
					name = L["Embiggen Crits"],
					desc = L["Embiggen critical auto attacks"],
					get = function() return NameplateSCT.db.global.sizing.autoattackcritsizing end,
					set = function(_, newValue) NameplateSCT.db.global.sizing.autoattackcritsizing = newValue end,
					order = 7,
				},
			},
		},
		appearance = {
			type = 'group',
			name = L["Appearance/Offsets"],
			order = 50,
			inline = true,
			disabled = function() return not NameplateSCT.db.global.enabled end,
			args = {
				font = {
					type = "select",
					dialogControl = "LSM30_Font",
					name = L["Font"],
					order = 1,
					values = AceGUIWidgetLSMlists.font,
					get = function() return NameplateSCT.db.global.font end,
					set = function(_, newValue) NameplateSCT.db.global.font = newValue end,
				},
				fontFlag = {
					type = 'select',
					name = L["Font Flags"],
					desc = "",
					get = function() return NameplateSCT.db.global.fontFlag end,
					set = function(_, newValue) NameplateSCT.db.global.fontFlag = newValue end,
					values = fontFlags,
					order = 2,
				},
				textShadow = {
					type = 'toggle',
					name = L["Text Shadow"],
					get = function() return NameplateSCT.db.global.textShadow end,
					set = function(_, newValue) NameplateSCT.db.global.textShadow = newValue end,
					order = 3,
				},
				damageColor = {
					type = 'toggle',
					name = L["Use Damage Type Color"],
					desc = "",
					get = function() return NameplateSCT.db.global.damageColor end,
					set = function(_, newValue) NameplateSCT.db.global.damageColor = newValue end,
					order = 4,
				},
				defaultColor = {
					type = 'color',
					name = L["Default Color"],
					desc = "",
					disabled = function() return NameplateSCT.db.global.damageColor end,
					hasAlpha = false,
					set = function(_, r, g, b) NameplateSCT.db.global.defaultColor = rgbToHex(r, g, b) end,
					get = function() return hexToRGB(NameplateSCT.db.global.defaultColor) end,
					order = 5,
				},
				critColorNewLine = {
					type = 'description',
					name = "",
					desc = "",
					order = 6,
				},
				useCritColor = {
					type = 'toggle',
					name = L["Use Crit Color"],
					desc = "",
					get = function() return NameplateSCT.db.global.useCritColor end,
					set = function(_, newValue) NameplateSCT.db.global.useCritColor = newValue end,
					order = 7,
				},
				critColor = {
					type = 'color',
					name = L["Crit Color"],
					desc = "",
					disabled = function() return not NameplateSCT.db.global.useCritColor end,
					hasAlpha = false,
					set = function(_, r, g, b) NameplateSCT.db.global.critColor = rgbToHex(r, g, b) end,
					get = function() return hexToRGB(NameplateSCT.db.global.critColor) end,
					order = 8,
				},
				missColorNewLine = {
					type = 'description',
					name = "",
					desc = "",
					order = 9,
				},
				useMissColor = {
					type = 'toggle',
					name = L["Custom Miss Color"],
					desc = "",
					get = function() return NameplateSCT.db.global.useMissColor end,
					set = function(_, newValue) NameplateSCT.db.global.useMissColor = newValue end,
					order = 10,
				},
				missColor = {
					type = 'color',
					name = L["Miss Color"],
					desc = "",
					disabled = function() return not NameplateSCT.db.global.useMissColor end,
					hasAlpha = false,
					set = function(_, r, g, b) NameplateSCT.db.global.missColor = rgbToHex(r, g, b) end,
					get = function() return hexToRGB(NameplateSCT.db.global.missColor) end,
					order = 11,
				},
				offsetNewLine = {
					type = 'description',
					name = "",
					desc = "",
					order = 12,
				},
				targetStrata = {
					type = 'select',
					name = L["Target Strata"],
					desc = "",
					get = function() return NameplateSCT.db.global.strata.target end,
					set = function(_, newValue)
						NameplateSCT.db.global.strata.target = newValue
						adjustStrata()
					end,
					values = stratas,
					order = 20,
				},
				modOffTargetStrata = {
					type = 'toggle',
					name = L["Use Separate Off-Target Strata"],
					desc = "",
					get = function() return NameplateSCT.db.global.modOffTargetStrata end,
					set = function(_, newValue) NameplateSCT.db.global.modOffTargetStrata = newValue end,
					order = 21,
				},
				offTargetStrata = {
					type = 'select',
					name = L["Off-Target Strata"],
					desc = "",
					disabled = function() return not NameplateSCT.db.global.modOffTargetStrata end,
					get = function() return NameplateSCT.db.global.strata.offTarget end,
					set = function(_, newValue) NameplateSCT.db.global.strata.offTarget = newValue end,
					values = stratas,
					order = 22,
				},
				xOffset = {
					type = 'range',
					name = L["X Offset"],
					desc = L["Has soft max/min, you can type whatever you'd like into the editbox"],
					softMin = -75,
					softMax = 75,
					step = 1,
					get = function() return NameplateSCT.db.global.xOffset end,
					set = function(_, newValue) NameplateSCT.db.global.xOffset = newValue end,
					order = 23,
					width = 1.5,
				},
				yOffset = {
					type = 'range',
					name = L["Y Offset"],
					desc = L["Has soft max/min, you can type whatever you'd like into the editbox"],
					softMin = -75,
					softMax = 75,
					step = 1,
					get = function() return NameplateSCT.db.global.yOffset end,
					set = function(_, newValue) NameplateSCT.db.global.yOffset = newValue end,
					order = 24,
					width = 1.5,
				},
				xVariance = {
					type = 'range',
					name = L["X Variance"],
					desc = L["Randomly varies the starting horizontal position of each damage number."],
					min = 0,
					softMax = 50,
					step = 1,
					get = function() return NameplateSCT.db.global.xVariance end,
					set = function(_, newValue) NameplateSCT.db.global.xVariance = newValue end,
					order = 25,
					width = 1.5,
				},
				yVariance = {
					type = 'range',
					name = L["Y Variance"],
					desc = L["Randomly varies the starting vertical position of each damage number."],
					min = 0,
					softMax = 50,
					step = 1,
					get = function() return NameplateSCT.db.global.yVariance end,
					set = function(_, newValue) NameplateSCT.db.global.yVariance = newValue end,
					order = 26,
					width = 1.5,
				},
				iconAppearance = {
					type = 'group',
					name = L["Icons"],
					order = 60,
					inline = true,
					args = {
						showIcon = {
							type = 'toggle',
							name = L["Display Icon"],
							desc = "",
							get = function() return NameplateSCT.db.global.showIcon end,
							set = function(_, newValue) NameplateSCT.db.global.showIcon = newValue end,
							order = 1,
							width = "Half"
						},
						showSwingIcon = {
							type = 'toggle',
							name = L["Display Auto Attacks"],
							desc = L["Show an icon on your auto attacks and your pet's: the Auto Attack icon on your swings, the spell's icon on your shots (not a wand's), the pet Attack icon on your pet's swings."],
							get = function() return NameplateSCT.db.global.showSwingIcon end,
							set = function(_, newValue) NameplateSCT.db.global.showSwingIcon = newValue end,
							order = 2,
							width = "Half"
						},
						iconOnly = {
							type = 'toggle',
							name = L["Display Icon Only"],
							desc = L["Display only the icon for damage.\nWill not change Miss, Dodge, Parry, etc displays"],
							get = function() return NameplateSCT.db.global.showIconOnly end,
							set = function(_, newValue) NameplateSCT.db.global.showIconOnly = newValue end,
							order = 3,
							width = "Half"
						},
						showPossibleIcons = {
							type = 'toggle',
							name = L["Display Possible Icons"],
							desc = L["When two or three of your spells could have made a number, show all of their icons. One of them is right."],
							hidden = function() return not NameplateSCT.db.global.showIcon end,
							get = function() return NameplateSCT.db.global.showPossibleIcons end,
							set = function(_, newValue) NameplateSCT.db.global.showPossibleIcons = newValue end,
							order = 3.5,
							width = "Half"
						},
						removeBorders = {
							type = 'toggle',
							name = L["Remove Icon borders"],
							desc = L["Zoom a bit into the icon to remove default blizzard border"],
							get = function() return NameplateSCT.db.global.removeBorder end,
							set = function(_, newValue) NameplateSCT.db.global.removeBorder = newValue end,
							order = 4,
							width = "Half"
						},
						enableMSQ = {
							type = 'toggle',
							name = L["Enable Masque"],
							desc = L["Let Masque skin the icons"],
							hidden = function() return not NameplateSCT.db.global.showIcon end,
							get = function() return NameplateSCT.db.global.enableMSQ end,
							set = function(_, newValue) NameplateSCT.db.global.enableMSQ = newValue end,
							order = 5,
							width = "Half"
						},
						iconScale = {
							type = 'range',
							name = L["Icon Scale"],
							desc = L["Scale of the spell icon"],
							softMin = 0.5,
							softMax = 2,
							isPercent = true,
							step = 0.01,
							hidden = function() return not NameplateSCT.db.global.showIcon end,
							get = function() return NameplateSCT.db.global.iconScale end,
							set = function(_, newValue) NameplateSCT.db.global.iconScale = newValue end,
							order = 6,
							width = "Half"
						},
						iconPosition = {
							type = 'select',
							name = L["Position"],
							desc = "",
							hidden = function() return not NameplateSCT.db.global.showIcon end,
							get = function() return NameplateSCT.db.global.iconPosition end,
							set = function(_, newValue) NameplateSCT.db.global.iconPosition = newValue end,
							values = positionValues,
							order = 7,
						},
						xOffsetIcon = {
							type = 'range',
							name = L["Icon X Offset"],
							hidden = function() return not NameplateSCT.db.global.showIcon end,
							softMin = -30,
							softMax = 30,
							step = 1,
							get = function() return NameplateSCT.db.global.xOffsetIcon end,
							set = function(_, newValue) NameplateSCT.db.global.xOffsetIcon = newValue end,
							order = 8,
							width = "Half",
						},
						yOffsetIcon = {
							type = 'range',
							name = L["Icon Y Offset"],
							hidden = function() return not NameplateSCT.db.global.showIcon end,
							softMin = -30,
							softMax = 30,
							step = 1,
							get = function() return NameplateSCT.db.global.yOffsetIcon end,
							set = function(_, newValue) NameplateSCT.db.global.yOffsetIcon = newValue end,
							order = 9,
							width = "Half",
						},
						forgetSpellFacts = {
							type = 'execute',
							name = L["Forget learned spells"],
							desc = L["Forget the school the addon learned for your wand's Shoot. It learns it again from your next shots."],
							func = function() NameplateSCT:ForgetSpellFacts() end,
							order = 10,
						},
					},
				},
			},
		},

		formatting = {
			type = 'group',
			name = L["Text Formatting"],
			order = 90,
			inline = true,
			disabled = function() return not NameplateSCT.db.global.enabled end,
			args = {
				truncateMethod = {
					type = 'select',
					name = L["Truncate Number"],
					desc = L["Truncate Method:\n\nWestern:\n  1000=>1K,\n  1000K=>1M\nAsia East:\n  10000=>1w"],
					get = function() return NameplateSCT.db.global.truncateMethod end,
					set = function(_, newValue) NameplateSCT.db.global.truncateMethod = newValue end,
					values = truncateMethod,
					order = 1,
				},
				truncateLetter = {
					type = 'toggle',
					name = L["Show Truncated Letter"],
					desc = "",
					hidden = function () return NameplateSCT.db.global.truncateMethod == 'NONE' end,
					get = function() return NameplateSCT.db.global.truncateLetter end,
					set = function(_, newValue) NameplateSCT.db.global.truncateLetter = newValue end,
					order = 2,
				},
				commaSeperate = {
					type = 'toggle',
					name = L["Comma Separate"],
					desc = "100000 -> 100,000",
					hidden = function() return NameplateSCT.db.global.truncateMethod ~= 'NONE' end,
					get = function() return NameplateSCT.db.global.commaSeperate end,
					set = function(_, newValue) NameplateSCT.db.global.commaSeperate = newValue end,
					order = 3,
				},
				divider = {
					type = 'description',
					name = "",
					order = 50,
					width = "full",
				},
				size = {
					type = 'range',
					name = L["Size"],
					desc = "",
					min = 5,
					max = 72,
					step = 1,
					get = function() return NameplateSCT.db.global.formatting.size end,
					set = function(_, newValue) NameplateSCT.db.global.formatting.size = newValue end,
					order = 52,
				},
				alpha = {
					type = 'range',
					name = L["Alpha"],
					desc = "",
					min = 0.1,
					max = 1,
					step = .01,
					get = function() return NameplateSCT.db.global.formatting.alpha end,
					set = function(_, newValue) NameplateSCT.db.global.formatting.alpha = newValue end,
					order = 53,
				},

				displayOffTargetText = {
					type = 'toggle',
					name = L['Display Off-Target Text'],
					desc = "",
					get = function() return NameplateSCT.db.global.displayOffTargetText end,
					set = function(_, newValue) NameplateSCT.db.global.displayOffTargetText = newValue end,
					order = 99,
					width = "full",
				},

				useOffTargetAppearance = {
					type = 'toggle',
					name = L["Use Separate Off-Target Text Appearance"],
					desc = "",
					disabled = function() return not NameplateSCT.db.global.displayOffTargetText end,
					get = function() return NameplateSCT.db.global.useOffTargetAppearance end,
					set = function(_, newValue) NameplateSCT.db.global.useOffTargetAppearance = newValue end,
					order = 100,
					width = "full",
				},
				offTarget = {
					type = 'group',
					name = L["Off-Target Text Appearance"],
					disabled = function() return not NameplateSCT.db.global.useOffTargetAppearance or not NameplateSCT.db.global.displayOffTargetText end,
					order = 101,
					inline = true,
					args = {
						size = {
							type = 'range',
							name = L["Size"],
							desc = "",
							min = 5,
							max = 72,
							step = 1,
							get = function() return NameplateSCT.db.global.offTargetFormatting.size end,
							set = function(_, newValue) NameplateSCT.db.global.offTargetFormatting.size = newValue end,
							order = 2,
						},
						alpha = {
							type = 'range',
							name = L["Alpha"],
							desc = "",
							min = 0.1,
							max = 1,
							step = .01,
							get = function() return NameplateSCT.db.global.offTargetFormatting.alpha end,
							set = function(_, newValue) NameplateSCT.db.global.offTargetFormatting.alpha = newValue end,
							order = 3,
						},
					},
				},
			},
		},
		sizing = {
			type = 'group',
			name = L["Sizing Modifiers"],
			order = 100,
			inline = true,
			disabled = function() return not NameplateSCT.db.global.enabled end,
			args = {
				crits = {
					type = 'toggle',
					name = L["Embiggen Crits"],
					desc = "",
					get = function() return NameplateSCT.db.global.sizing.crits end,
					set = function(_, newValue) NameplateSCT.db.global.sizing.crits = newValue end,
					order = 1,
				},
				critsScale = {
					type = 'range',
					name = L["Embiggen Crits Scale"],
					desc = "",
					disabled = function() return not NameplateSCT.db.global.enabled or not NameplateSCT.db.global.sizing.crits end,
					min = 1,
					max = 3,
					step = .01,
					get = function() return NameplateSCT.db.global.sizing.critsScale end,
					set = function(_, newValue) NameplateSCT.db.global.sizing.critsScale = newValue end,
					order = 2,
					width = "double",
				},

				miss = {
					type = 'toggle',
					name = L["Embiggen Miss/Parry/Dodge/etc"],
					desc = "",
					get = function() return NameplateSCT.db.global.sizing.miss end,
					set = function(_, newValue) NameplateSCT.db.global.sizing.miss = newValue end,
					order = 10,
				},
				missScale = {
					type = 'range',
					name = L["Embiggen Miss/Parry/Dodge/etc Scale"],
					desc = "",
					disabled = function() return not NameplateSCT.db.global.enabled or not NameplateSCT.db.global.sizing.miss end,
					min = 1,
					max = 3,
					step = .01,
					get = function() return NameplateSCT.db.global.sizing.missScale end,
					set = function(_, newValue) NameplateSCT.db.global.sizing.missScale = newValue end,
					order = 11,
					width = "double",
				},

			},
		},

		credits = {
			type = 'description',
			name = L["Based on NameplateSCT by mpstark and Justwait. MIT License."],
			order = 200,
			width = "full",
		},
	},
}

local filters = {
	name = L["Filters"],
	type = 'group',
	args = {
		enable = {
			type = "toggle",
			name = L["Enable"],
			desc = "",
			get = function() return NameplateSCT.db.global.filterEnabled end,
			set = function(_, newValue) NameplateSCT.db.global.filterEnabled = newValue end,
			order = 1,
			width = 1,
		},
		inverseSpellFilter = {
			type = "toggle",
			name = L["Inverse Spell Filter"],
			desc = L["Inverse the logic and only show the spells in the list instead of filtering them away."],
			get = function() return NameplateSCT.db.char.inverseSpellFilter end,
			set = function(_, newValue) NameplateSCT.db.char.inverseSpellFilter = newValue end,
			order = 1.5,
			width = 1,
		},
		inverseNPCTypes = {
			type = "toggle",
			name = L["Inverse NPC Filter"],
			desc = L["Inverse the logic and only show numbers on the NPC types you check instead of hiding them."],
			get = function() return NameplateSCT.db.global.inverseNPCTypes end,
			set = function(_, newValue) NameplateSCT.db.global.inverseNPCTypes = newValue end,
			order = 1.6,
			width = 1,
		},
		header = {
			type = "header",
			name = "",
			order = 2,
		},
		spellList = {
			type = "input",
			name = L["Spells"],
			multiline = 20,
			desc = L["One spell name or spell ID on each line. A spell means all of its ranks. Each character has its own list.\n\nKey words:\nmelee = your and your pet's melee hits and misses\nmissed = every miss, dodge, parry, and so on\nunknown = hits whose spell the addon is not sure of, such as procs\n\nWhen two or three of your spells could have made a number, it counts as listed only when all of them are on the list."],
			order = 3,
			width = 1,
			get = function() return NameplateSCT.db.char.spellFilter end,
			set = function(_, newValue) NameplateSCT:SetSpellFilter(newValue) end,
		},
		npcTypes = {
			type = "multiselect",
			name = L["NPC Types"],
			desc = L["Hide numbers on the kinds of enemies you check. A boss counts as Boss even when it is elite, and a rare elite as Rare. Minor covers totems and critters. Your choices count for all your characters."],
			-- AceConfig lists a multiselect's boxes by key, so number keys, in
			-- the order of Filter.NPC_TYPES, keep the highest rank first.
			values = { L["Boss"], L["Rare"], L["Elite"], L["Normal"], L["Minor"] },
			get = function(_, index) return NameplateSCT.db.global.npcTypes[ns.Filter.NPC_TYPES[index]] end,
			set = function(_, index, value) NameplateSCT.db.global.npcTypes[ns.Filter.NPC_TYPES[index]] = value end,
			order = 4,
			width = 1,
		},
	},
}

-- The game blocks the settings panel in combat, so it opens when combat ends.
function NameplateSCT:OpenMenu()
	if InCombatLockdown() then
		ns.Say(L["The options open when combat ends."])
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	Settings.OpenToCategory(optionsMenuName)
end

function NameplateSCT:PLAYER_REGEN_ENABLED()
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	self:OpenMenu()
end

function NameplateSCT:ChatCommand(input)
	local command, argument, extra = self:GetArgs(input, 3)
	if command == "record" then
		ns.Recorder.Command(argument, extra)
	elseif command == "forget" then
		self:ForgetSpellFacts()
	else
		self:OpenMenu()
	end
end

function NameplateSCT:RegisterMenu()
	LibStub("AceConfigRegistry-3.0"):RegisterOptionsTable("NameplateSCT_Reforged", menu)
	_, optionsMenuName = LibStub("AceConfigDialog-3.0"):AddToBlizOptions("NameplateSCT_Reforged", L["NameplateSCT Reforged"])
	LibStub("AceConfigRegistry-3.0"):RegisterOptionsTable("NameplateSCT_Reforged_Filters", filters)
	LibStub("AceConfigDialog-3.0"):AddToBlizOptions("NameplateSCT_Reforged_Filters", L["Filters"], L["NameplateSCT Reforged"])
end
