-- Replay specs read fields that the Recorder saves in a Trace, so they cannot
-- see a field that a live entry lacks. These specs send game events through
-- Events with no recording on, and the real Flow behind it.
_G.issecretvalue = function(value)
	return value == "<secret>"
end
_G.Enum = { CombatLogMessageOrder = { Newest = 0, Oldest = 1 } }
_G.wipe = function(t)
	for key in pairs(t) do
		t[key] = nil
	end
end

local now = 1
local guids = {}
local onEvent, onUpdate

_G.GetTime = function() return now end
_G.CreateFrame = function()
	return {
		SetScript = function(_, name, handler)
			if name == "OnEvent" then
				onEvent = handler
			elseif name == "OnUpdate" then
				onUpdate = handler
			end
		end,
		RegisterEvent = function() end,
		RegisterUnitEvent = function() end,
		UnregisterAllEvents = function() end,
	}
end
_G.C_CombatLog = { AreFilteredEventsEnabled = function() return true end }
_G.C_Timer = { NewTicker = function() return { Cancel = function() end } end }
_G.C_NamePlate = { GetNamePlateForUnit = function(unit) return { token = unit } end }
_G.UnitExists = function(unit) return unit == "nameplate1" end
_G.UnitIsUnit = function(a, b)
	return a == b or (a == "target" and b == "nameplate1") or (a == "nameplate1" and b == "target")
end
_G.UnitCanAttack = function() return true end
_G.UnitGUID = function(unit) return guids[unit] end
_G.UnitClassification = function() return "normal" end
_G.UnitClass = function() return "Warlock", "WARLOCK" end
_G.UnitIsBossMob = function() return false end
_G.UnitIsPlayer = function() return false end
_G.GetInventoryItemLink = function() return nil end

local recording, recorded = false, {}
local ns = { Recorder = {
	IsRecording = function() return recording end,
	Record = function(_, event, extra) recorded[event] = extra end,
} }
for _, file in ipairs({ "src/LineKind.lua", "src/TickSpells.lua", "src/Adapter.lua", "src/Pairing.lua",
	"src/DirectSpells.lua", "src/Identity.lua", "src/Flow.lua", "src/Events.lua", "src/LogFilter.lua" }) do
	assert(loadfile(file))("NameplateSCT_Reforged", ns)
end

-- Blizzard_CombatLog_Filters with the fix's "My actions" picked.
local function fixedFilters()
	local saved = { currentFilter = 1, filters = { { name = "My actions", filters = { {} } } } }
	assert(ns.LogFilter.Fix(saved, "My actions"))
	return saved
end

local function start()
	local shown = {}
	now = 1
	ns.Events.Stop()
	ns.Events.Start(function(hit, spellID, late, _, how, lineKind)
		shown[#shown + 1] = { hit = hit, how = how, spellID = spellID, lineKind = lineKind, late = late }
	end, nil, {})
	return shown
end

local function fire(event, ...)
	onEvent(nil, event, ...)
end

-- Closes the open frame and ends the holds.
local function finish()
	now = now + 10
	onUpdate()
end

describe("Events, with no recording on", function()
	it("shows the real Hit of a Next-Swing Ability, not its Empty Report", function()
		local shown = start()
		fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 78)
		fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 1)
		fire("PLAYER_SWING", 2.9, 0)
		fire("COMBAT_LOG_MESSAGE", "|Ky1|k", 1, 0.85, 0.25, 0)
		fire("UNIT_COMBAT", "nameplate1", "WOUND", "CRITICAL", "<secret>", 1)
		finish()
		assert.are.equal(1, #shown)
		assert.are.equal("CRITICAL", shown[1].hit.descriptor)
	end)

	it("shows a swing's Hit on the player's target, and none on another mob", function()
		_G.Blizzard_CombatLog_Filters = fixedFilters()
		finally(function() _G.Blizzard_CombatLog_Filters = nil end)
		local colour = ns.LineKind.EventColours().SWING_DAMAGE
		local shown = start()
		fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
		fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
		now = 2
		fire("PLAYER_SWING", 2.45, 0)
		fire("COMBAT_LOG_MESSAGE", "|Ky1|k", colour.r, colour.g, colour.b, 0)
		now = 2.4
		fire("UNIT_COMBAT", "nameplate2", "WOUND", "", "<secret>", 1)
		now = 2.45
		fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 1)
		finish()
		assert.are.equal(1, #shown)
		assert.are.equal("nameplate1", shown[1].hit.unit)
	end)

	it("shows a Weapon Proc's Hit on the swing's target when the player changes target before its line", function()
		_G.Blizzard_CombatLog_Filters = fixedFilters()
		local isUnit, target = _G.UnitIsUnit, "nameplate1"
		_G.UnitIsUnit = function(a, b) return a == b or (a == "target" and b == target) end
		finally(function() _G.Blizzard_CombatLog_Filters, _G.UnitIsUnit = nil, isUnit end)
		local colour = ns.LineKind.EventColours().SPELL_DAMAGE
		local shown = start()
		fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
		fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
		now = 2
		fire("PLAYER_SWING", 2.45, 0)
		now, target = 2.1, "nameplate2"
		fire("COMBAT_LOG_MESSAGE", "|Ky1|k", colour.r, colour.g, colour.b, 0)
		now = 2.3
		fire("UNIT_COMBAT", "nameplate2", "WOUND", "", "<secret>", 1)
		now = 2.5
		fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 1)
		finish()
		assert.are.equal(1, #shown)
		assert.are.equal("nameplate1", shown[1].hit.unit)
	end)

	it("shows a wand's Hit 0.283 s after its shot line, on the shot's target", function()
		_G.Blizzard_CombatLog_Filters = fixedFilters()
		local shown = start()
		fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 5019)
		now = 2.5
		fire("COMBAT_LOG_MESSAGE", "|Ky1|k", 0.9, 0.7, 0.45, 0)
		now = 2.783
		fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 64)
		finish()
		_G.Blizzard_CombatLog_Filters = nil
		assert.are.equal(1, #shown)
		assert.are.equal("shot", shown[1].lineKind)
	end)

	describe("under a Log Filter that colours lines by kind", function()
		before_each(function()
			_G.Blizzard_CombatLog_Filters = fixedFilters()
		end)
		after_each(function()
			_G.Blizzard_CombatLog_Filters = nil
		end)

		it("gives a Seal Proc the Active Seal's spell", function()
			local shown = start()
			fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 20154)
			now = 5
			fire("PLAYER_SWING", 2.9, 0)
			fire("COMBAT_LOG_MESSAGE", "|Ky1|k", 0.85, 0.85, 0.85, 0)
			fire("COMBAT_LOG_MESSAGE", "|Ky2|k", 1, 0.85, 0.25, 0)
			fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 2)
			finish()
			assert.are.equal(1, #shown)
			assert.are.equal(20154, shown[1].spellID)
		end)

		it("gives a Judgement's Hit Judgement, and a later Seal Proc the Seal that it did not end", function()
			local shown = start()
			fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 21084)
			now = 5
			fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-2", 20271)
			fire("COMBAT_LOG_MESSAGE", "|Ky1|k", 1, 0.85, 0.25, 0)
			fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 2)
			now = 6
			fire("PLAYER_SWING", 2.9, 0)
			fire("COMBAT_LOG_MESSAGE", "|Ky2|k", 0.85, 0.85, 0.85, 0)
			fire("COMBAT_LOG_MESSAGE", "|Ky3|k", 1, 0.85, 0.25, 0)
			fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 2)
			finish()
			assert.are.equal(2, #shown)
			assert.are.same({ 20271, 21084 }, { shown[1].spellID, shown[2].spellID })
		end)
	end)

	it("shows a melee killing blow whose Hit comes after the Nameplate hid", function()
		guids.nameplate1, guids.softinteract = "Creature-1", "Creature-1"
		local shown = start()
		fire("COMBAT_LOG_MESSAGE", "|Ky1|k", 0.85, 0.85, 0.85, 0)
		fire("PLAYER_SWING", 2.9, 0)
		now = 1.267
		fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
		now = 1.3
		fire("UNIT_COMBAT", "softinteract", "WOUND", "", "<secret>", 1)
		finish()
		assert.are.equal(1, #shown)
		assert.is_table(shown[1].late)
	end)

	it("keeps a unit's Tick Rhythms when its Nameplate hides and shows again on another token", function()
		_G.Blizzard_CombatLog_Filters = fixedFilters()
		guids.nameplate1, guids.nameplate2 = "Creature-2", "Creature-2"
		finally(function()
			_G.Blizzard_CombatLog_Filters = nil
			guids.nameplate1, guids.nameplate2 = nil, nil
		end)
		local function tick(token)
			fire("UNIT_COMBAT", token, "WOUND", "", "<secret>", 32)
			fire("COMBAT_LOG_MESSAGE", "|Ky1|k", 0.75, 0.55, 1, 0)
		end
		local shown = start()
		fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
		fire("UNIT_SPELLCAST_SENT", "player", "<secret>", "Cast-1", 172)
		fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 172)
		now = 4
		tick("nameplate1")
		now = 5
		fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
		now = 6
		fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
		now = 7
		tick("nameplate2")
		finish()
		assert.are.same({ 172, 172 }, { shown[1] and shown[1].spellID, shown[2] and shown[2].spellID })
	end)
end)

describe("Events, with a recording on", function()
	before_each(function()
		recording, recorded = true, {}
		guids.target = "Creature-1"
	end)
	after_each(function()
		recording = false
		_G.UnitCanAttack = function() return true end
	end)

	it("gives a Trace the live entry's fields, with no frame", function()
		start()
		fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
		assert.is_nil(recorded.NAME_PLATE_UNIT_REMOVED.frame)
		assert.are.equal("normal", recorded.NAME_PLATE_UNIT_REMOVED.classification)
	end)

	it("reads a Log Line's Line Kind by the colours of the filter picked as it comes, and keeps it in the Trace", function()
		local saved = fixedFilters()
		saved.filters[2] = dofile("spec/msbt_filter.lua")()
		saved.currentFilter = 2
		_G.Blizzard_CombatLog_Filters = saved
		finally(function()
			_G.Blizzard_CombatLog_Filters = nil
		end)
		start()
		-- MikScrollingBattleText's colour for a swing, as it reaches an addon.
		fire("COMBAT_LOG_MESSAGE", "|Ky1|k", 0.90196, 0.90196, 0.90196, 0)
		assert.are.same({ "kind", "swing" }, { recorded.COMBAT_LOG_MESSAGE.colouring, recorded.COMBAT_LOG_MESSAGE.lineKind })

		saved.currentFilter = 1
		fire("COMBAT_LOG_MESSAGE", "|Ky2|k", 0.90196, 0.90196, 0.90196, 0)
		assert.are.equal("other", recorded.COMBAT_LOG_MESSAGE.lineKind)
	end)

	it("reads the spike on the player's shield at a direct Log Line, for its Hit's icon and for the Trace", function()
		local link
		local noLink = _G.GetInventoryItemLink
		_G.GetInventoryItemLink = function(_, slot)
			return slot == 17 and link or nil
		end
		_G.Blizzard_CombatLog_Filters = fixedFilters()
		finally(function()
			_G.GetInventoryItemLink = noLink
			_G.Blizzard_CombatLog_Filters = nil
		end)
		local colour = ns.LineKind.EventColours().SPELL_DAMAGE
		local function spellWith(itemLink)
			link = itemLink
			local shown = start()
			fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
			fire("COMBAT_LOG_MESSAGE", "|Ky1|k", colour.r, colour.g, colour.b, 0)
			fire("UNIT_COMBAT", "nameplate1", "WOUND", "", 25, 1)
			now = now + 2
			onUpdate()
			return shown[1].spellID or "none", recorded.COMBAT_LOG_MESSAGE.spike or "none"
		end
		assert.are.same({ 16624, 1704 }, { spellWith("|cff0070dd|Hitem:12602:1704::::::60:::::|h[Shield]|h|r") })
		assert.are.same({ "none", "none" }, { spellWith("|cff0070dd|Hitem:12602:::::::60:::::|h[Shield]|h|r") })
		assert.are.same({ "none", "none" }, { spellWith("<secret>") })
		assert.are.same({ "none", "none" }, { spellWith(nil) })
	end)

	it("keeps the plate and the GUID of a report on a unit the player cannot attack", function()
		_G.UnitCanAttack = function() return false end
		start()
		fire("UNIT_COMBAT", "target", "WOUND", "", 29, 1)
		assert.are.same({ plate = "nameplate1", canAttack = false, guid = "Creature-1" }, recorded.UNIT_COMBAT)
	end)

	describe("with target, pet target, and threat answers", function()
		local exists, same, threat, threatCalls
		local saved = {}
		before_each(function()
			saved.UnitExists, saved.UnitIsUnit = _G.UnitExists, _G.UnitIsUnit
			exists, same, threat = {}, {}, {}
			_G.UnitExists = function(unit)
				if exists[unit] == "throw" then
					error("bad unit " .. unit)
				end
				if exists[unit] ~= nil then
					return exists[unit]
				end
				return unit == "nameplate1" or unit == "nameplate2"
			end
			_G.UnitIsUnit = function(a, b)
				local answer = same[a .. "=" .. b]
				if answer == "throw" then
					error("bad unit " .. a)
				end
				if answer ~= nil then
					return answer
				end
				return a == b
			end
			threatCalls = 0
			_G.UnitThreatSituation = function(who, unit)
				threatCalls = threatCalls + 1
				local answer = threat[who]
				if answer == "throw" then
					error("bad unit " .. unit)
				end
				return answer
			end
		end)
		after_each(function()
			_G.UnitExists, _G.UnitIsUnit, _G.UnitThreatSituation = saved.UnitExists, saved.UnitIsUnit, nil
		end)

		-- Shows two Nameplates, so a search can see a secret on one and a match on the other.
		local function startWithPlates()
			start()
			fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
			fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
		end

		it("keeps the plates of target and pettarget on Log Lines, swings, and casts, and tells no unit, no plate, and a secret apart", function()
			exists.target, exists.pettarget, exists.pet = true, true, true
			same["target=nameplate2"] = true
			same["pettarget=nameplate1"] = "<secret>"
			startWithPlates()
			fire("COMBAT_LOG_MESSAGE", "|Ky1|k", 1, 1, 1, 0)
			assert.are.same({ "nameplate2", "<secret>" },
				{ recorded.COMBAT_LOG_MESSAGE.targetPlate, recorded.COMBAT_LOG_MESSAGE.petTargetPlate })

			exists.target, same["pettarget=nameplate1"] = false, nil
			fire("PLAYER_SWING", 2.6, 1)
			assert.are.same({ "none", "noPlate" }, { recorded.PLAYER_SWING.targetPlate, recorded.PLAYER_SWING.petTargetPlate })

			-- A cast keeps its live target; only the pet's target is new.
			exists.pettarget = "<secret>"
			fire("UNIT_SPELLCAST_SUCCEEDED", "pet", "Cast-1", 3110)
			assert.are.same({ "<secret>", nil },
				{ recorded.UNIT_SPELLCAST_SUCCEEDED.petTargetPlate, recorded.UNIT_SPELLCAST_SUCCEEDED.targetPlate })
		end)

		it("keeps the player's and the pet's threat on a report on an enemy, and none on a report on the player", function()
			exists.pet = true
			threat.player, threat.pet = 3, nil
			startWithPlates()
			fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 1)
			assert.are.same({ 3, "off" }, { recorded.UNIT_COMBAT.playerThreat, recorded.UNIT_COMBAT.petThreat })

			threat.player, threat.pet = "<secret>", "throw"
			fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 1)
			assert.are.same({ "<secret>", "error" }, { recorded.UNIT_COMBAT.playerThreat, recorded.UNIT_COMBAT.petThreat })

			threat.pet = false
			fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 1)
			assert.are.equal(false, recorded.UNIT_COMBAT.petThreat)

			exists.pet = false
			fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 1)
			assert.are.equal("none", recorded.UNIT_COMBAT.petThreat)

			fire("UNIT_COMBAT", "player", "WOUND", "", "<secret>", 1)
			assert.are.same({ nil, nil }, { recorded.UNIT_COMBAT.playerThreat, recorded.UNIT_COMBAT.petThreat })
		end)

		-- Flow behind Events, replaced with one that keeps the entries it gets.
		local function catchFlow()
			local pushed = {}
			local new = ns.Flow.New
			ns.Flow.New = function()
				return { Push = function(entry) pushed[#pushed + 1] = entry end, Tick = function() end }
			end
			finally(function()
				ns.Flow.New = new
			end)
			return pushed
		end

		it("still gives Flow the event when a recording's query fails", function()
			exists.pet, exists.pettarget = "throw", "throw"
			local pushed = catchFlow()
			startWithPlates()
			fire("PLAYER_SWING", 2.6, 0)
			assert.are.equal("error", recorded.PLAYER_SWING.petTargetPlate)
			fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 1)
			assert.are.equal("error", recorded.UNIT_COMBAT.petThreat)
			assert.are.same({ "PLAYER_SWING", "UNIT_COMBAT" }, { pushed[3][2], pushed[4][2] })
		end)

		it("gives Flow none of the fields that are for a Trace only, and asks for no threat with no recording", function()
			exists.target, exists.pettarget, exists.pet = true, true, true
			threat.player = 3
			local pushed = catchFlow()
			for _, on in ipairs({ true, false }) do
				recording = on
				threatCalls = 0
				startWithPlates()
				fire("COMBAT_LOG_MESSAGE", "|Ky1|k", 1, 1, 1, 0)
				fire("PLAYER_SWING", 2.6, 0)
				fire("UNIT_COMBAT", "nameplate1", "WOUND", "", "<secret>", 1)
			end
			assert.are.equal(0, threatCalls)
			assert.are.equal(10, #pushed)
			for _, entry in ipairs(pushed) do
				for _, key in ipairs({ "petTargetPlate", "playerThreat", "petThreat" }) do
					assert.is_nil(entry[key])
				end
			end
		end)
	end)
end)
