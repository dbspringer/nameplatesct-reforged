local _, ns = ...

local Adapter = {}
ns.Adapter = Adapter

-- Enemy tokens that can report a unit with no nameplate. With no plate to tell
-- units apart, their reports in one frame are taken to name one unit, so they
-- merge like the repeats on a plate. The Hit is named by the first token here.
local ENEMY_TOKEN_RANK = { target = 1, softenemy = 2, softinteract = 3 }
local NO_PLATE = "<no plate>"

-- How long after a Nameplate hides a report on its unit can still come. A
-- melee Hit comes one Swing Delay after its Log Line, and the kill can hide the
-- Nameplate first (Warrior Trace: hide at 0.267 s, Hit at 0.300 s, on
-- softinteract only). A Weapon Proc's Hit can come later than a swing's, so this
-- is the longer of the two delays.
local LATE_REPORT_WINDOW = ns.LineKind.LONGEST_PROC_DELAY
-- How long a SENT's target waits for its SUCCEEDED: longer than any cast
-- time, which is 2.0 s for Immolate in the Traces. A cast that fails never
-- succeeds, so its SENT goes after this.
local SENT_TARGET_AGE = 10
-- How long a hidden unit keeps its unit key (see Adapter.New): as long as any
-- DoT can run, so a DoT that ran at the hide keeps its Tick Rhythms, and after
-- that no DoT from before the hide can tick.
local UNIT_KEY_AGE = ns.LONGEST_DOT

-- Hits on the player and the pet stay, so Pairing can give the Log Lines for
-- heals and self-damage to them, not to an enemy's Hit. Events.lua records
-- `own` on any report that names one of them; Traces from before that field
-- name them only by these tokens.
local OWN_UNITS = { player = true, pet = true }
Adapter.OWN_UNITS = OWN_UNITS

-- The cast events, and the stage of each. UNIT_SPELLCAST_SENT has its own
-- branch in Push, since its arguments differ.
local CAST_STAGES = {
	UNIT_SPELLCAST_SENT = "SENT",
	UNIT_SPELLCAST_START = "START",
	UNIT_SPELLCAST_SUCCEEDED = "SUCCEEDED",
	UNIT_SPELLCAST_INTERRUPTED = "INTERRUPTED",
	UNIT_SPELLCAST_CHANNEL_START = "CHANNEL_START",
	UNIT_SPELLCAST_CHANNEL_STOP = "CHANNEL_STOP",
}
Adapter.CAST_STAGES = CAST_STAGES

-- The unit a report names: player or pet, or else the nameplate token that
-- Events.lua recorded with it. Returns nil for a token whose reports only
-- repeat others, such as targettarget, and for a nameplate that Events.lua
-- never saw added: in a dungeon a friendly plate reports combat without
-- NAME_PLATE_UNIT_ADDED, and Plate Text is for enemies only. Also nil for a
-- unit the player cannot attack, such as a friendly player that a mob hits
-- in the open world, so its Hit cannot take the player's Log Line; Traces
-- from before canAttack keep every such Hit.
local function unitOf(entry)
	local token = entry[3]
	if entry.own then
		return entry.own
	end
	if entry.canAttack == false then
		return nil
	end
	if OWN_UNITS[token] then
		return token
	end
	if entry.plate then
		return entry.plate
	end
	if ENEMY_TOKEN_RANK[token] then
		return NO_PLATE
	end
end

-- When a chat frame opens, the game sends old lines again to fill it; they are
-- not new combat. A secret order cannot be compared, so such a line is kept.
local function isRefill(order)
	local orders = Enum and Enum.CombatLogMessageOrder
	return orders ~= nil and not issecretvalue(order) and order == orders.Oldest
end

local function byEntry(a, b)
	return a.entry < b.entry
end

local RANGED_SWING = 2 -- Enum.PlayerSwingType.Ranged
Adapter.RANGED_SWING = RANGED_SWING

-- PLAYER_SWING comes for the player's own swings only, in the frame of the
-- swing's Log Line (each of the player's 20 swing lines in the Warlock Traces
-- had one in its frame; none of the pet's 114 did). So a melee Log Line in a
-- frame with no main-hand or off-hand swing is the pet's, and gets pet. A
-- wand's swing does not count, as a pet swing could come in its frame (not
-- seen in the Traces). When the player and the pet swing in one frame, which
-- line is whose is not known, so all of them stay the player's. So does a
-- line that came while the player had no pet: PLAYER_SWING is tested only on
-- a Warlock's main hand, and a melee class's extra attack or off-hand swing
-- could come without one. A Trace from before Events.lua recorded hasPet
-- counts as having a pet.
local function markPetSwings(records)
	for _, record in ipairs(records) do
		if record.kind == "swing" and record.swingType ~= RANGED_SWING then
			return
		end
	end
	for _, record in ipairs(records) do
		if record.kind == "line" and ns.LineKind.IsMelee(record.lineKind) and record.hasPet ~= false then
			record.pet = true
		end
	end
end

-- The pet, or a guardian, can attack another mob than the player's target, so
-- a melee line keeps its targetLife only when it is surely the player's. It
-- needs the player's swing in its frame: a guardian's swings are in the
-- player's log too, though UnitExists("pet") is false (warlock-strat, 59
-- swings). It must also be the frame's only melee line. Pairing does the same
-- for a Next-Swing Ability, whose swing has no melee line.
local function dropUnsureTargets(records)
	local playerSwings, meleeLines = false, 0
	for _, record in ipairs(records) do
		if record.kind == "swing" and record.swingType ~= RANGED_SWING then
			playerSwings = true
		elseif record.kind == "line" and ns.LineKind.IsMelee(record.lineKind) then
			meleeLines = meleeLines + 1
		end
	end
	if playerSwings and meleeLines == 1 then
		return
	end
	for _, record in ipairs(records) do
		if record.kind == "line" and ns.LineKind.IsMelee(record.lineKind) then
			record.targetLife = nil
		end
	end
end

-- The game sends one report of a Hit for each token that names the unit. So,
-- for one unit and action in a frame, the token with the most reports gives
-- the number of Hits, and the Nth report of each token is a repeat of the Nth
-- Hit. A Hit's entry number is that of its earliest repeat. Reports on two
-- plate lives of one token, as when it hides and shows a new unit in one
-- frame, are two units.
local function addHits(reports, records)
	local groups, order = {}, {}
	for _, report in ipairs(reports) do
		local key = report.unit .. "\0" .. report.action .. "\0" .. tostring(report.life)
		local group = groups[key]
		if not group then
			group = { unit = report.unit, life = report.life, byToken = {}, tokens = {} }
			groups[key] = group
			order[#order + 1] = group
		end
		local token = report.token
		if not group.byToken[token] then
			group.byToken[token] = {}
			group.tokens[#group.tokens + 1] = token
		end
		table.insert(group.byToken[token], report)
	end

	for _, group in ipairs(order) do
		local most = group.byToken[group.tokens[1]]
		for _, token in ipairs(group.tokens) do
			if #group.byToken[token] > #most then
				most = group.byToken[token]
			end
		end
		local unit = group.unit
		if unit == NO_PLATE then
			for _, token in ipairs(group.tokens) do
				if unit == NO_PLATE or ENEMY_TOKEN_RANK[token] < ENEMY_TOKEN_RANK[unit] then
					unit = token
				end
			end
		end
		for n, report in ipairs(most) do
			local first = report.index
			for _, token in ipairs(group.tokens) do
				local repeated = group.byToken[token][n]
				if repeated and repeated.index < first then
					first = repeated.index
				end
			end
			records[#records + 1] = {
				kind = "hit",
				time = report.time,
				entry = first,
				unit = unit,
				life = group.life,
				action = report.action,
				descriptor = report.descriptor,
				amount = report.amount,
				school = report.school,
			}
		end
	end
end

-- Turns raw events, in the shape of Trace entries, into Hits, Log Lines (with
-- the Line Kind that Events.lua read from the line's colour, and pet on the
-- pet's swing lines), casts, and swings. All events of one frame share a
-- GetTime(), so a frame's records leave together through onRecord, in entry
-- order, once a later event or tick shows that the frame is over.
function Adapter.New(onRecord)
	local count = 0
	local frameTime
	local records, reports = {}, {}

	local function closeFrame()
		-- Other records arrive in entry order, so only Hits need a sort.
		if #reports > 0 then
			addHits(reports, records)
			table.sort(records, byEntry)
		end
		markPetSwings(records)
		dropUnsureTargets(records)
		local closed = records
		records, reports, frameTime = {}, {}, nil
		for _, record in ipairs(closed) do
			onRecord(record)
		end
	end

	-- Each Nameplate token's current plate life: one unit's time on the token.
	-- A Hit keeps the life that its reports came in, so Flow knows whether its
	-- Nameplate hid, and which one, however often the token moves on before
	-- Pairing decides the Hit. At the hide, hid is the Nameplate as it hid
	-- (see Flow.New); reused says that its frame has shown a unit since. shownAt
	-- and hidAt are when it showed and hid, so Identity knows whether two plate
	-- lives can be one unit's; shownAt is nil when it showed before the first
	-- event.
	-- unitKey is what all plate lives of one unit share, so Identity keeps the
	-- unit's Tick Rhythms and casts when its Nameplate hides and shows again.
	-- A plate life whose unit's GUID is secret or not known has none.
	local lives, lifeOnFrame = {}, {}
	-- The unit key of each unit by its public GUID. A secret GUID cannot be
	-- compared, so such a unit is not here. A key's hid is the Nameplate as it
	-- last hid, and hiddenAt when, both nil while the unit shows: Identity
	-- reads hid to know that a unit can be on no Nameplate. A key goes when its
	-- unit has been hidden for UNIT_KEY_AGE.
	local unitKeys = {}

	local function unitKeyOf(entry)
		local time, guid = entry[1], entry.guid
		for known, key in pairs(unitKeys) do
			if key.hiddenAt and time - key.hiddenAt > UNIT_KEY_AGE then
				unitKeys[known] = nil
			end
		end
		if guid == nil or issecretvalue(guid) then
			return nil
		end
		local key = unitKeys[guid] or {}
		unitKeys[guid] = key
		key.hid, key.hiddenAt = nil, nil
		return key
	end

	-- The unit keys of the units that are hidden now, or nil when there is none.
	local function hiddenUnitKeys()
		local hidden
		for _, key in pairs(unitKeys) do
			if key.hiddenAt then
				hidden = hidden or {}
				hidden[#hidden + 1] = key
			end
		end
		return hidden
	end

	-- Nameplates that hid within LATE_REPORT_WINDOW, by their unit's public GUID.
	-- A secret GUID cannot be compared, so such a Nameplate is not here, and a
	-- late report on its unit stays with no Nameplate (unverified how often this
	-- happens in dungeons).
	local hiddenByGuid = {}

	local function rememberHidden(entry, life)
		local time, guid = entry[1], entry.guid
		for known, hidden in pairs(hiddenByGuid) do
			if time - hidden.time > LATE_REPORT_WINDOW then
				hiddenByGuid[known] = nil
			end
		end
		if guid ~= nil and not issecretvalue(guid) then
			hiddenByGuid[guid] = { time = time, token = entry[3], life = life }
		end
	end

	local function hiddenFor(entry)
		local guid = entry.guid
		if guid == nil or issecretvalue(guid) then
			return nil
		end
		local hidden = hiddenByGuid[guid]
		if hidden and entry[1] - hidden.time <= LATE_REPORT_WINDOW then
			return hidden
		end
	end

	-- A token that showed before the first event, as after a /reload, starts
	-- its life when the adapter first sees it.
	local function lifeOf(token)
		lives[token] = lives[token] or {}
		return lives[token]
	end

	-- The plate life of the player's target at a Log Line or a swing, or nil. A
	-- Trace's targetPlate can also be a word for no Nameplate, such as "none"
	-- (see Events.lua), which has no life.
	local function targetLifeOf(entry)
		return entry.targetPlate and lives[entry.targetPlate] or nil
	end

	-- The plate life of the player's target at each recent SENT, by its public
	-- cast GUID, or false when there was none. A SUCCEEDED takes it as its
	-- startTargetLife: for a cast with a cast time, the player's target at its
	-- end can be another mob than the one the spell went to (11 Immolates in
	-- warlock-rfk and warlock-bfd-group). A cast whose SENT is not here, as its
	-- cast GUID is secret, gets none, as its own target can be that other mob.
	local sentTargets = {}

	local function rememberSent(entry)
		local time, castGUID = entry[1], entry[5]
		for known, sent in pairs(sentTargets) do
			if time - sent.time > SENT_TARGET_AGE then
				sentTargets[known] = nil
			end
		end
		if castGUID ~= nil and not issecretvalue(castGUID) then
			sentTargets[castGUID] = { time = time, life = entry.target and lifeOf(entry.target) or false }
		end
	end

	-- The plate life of the player's target when this cast started, or nil.
	local function startTargetLife(entry)
		local castGUID = entry[4]
		local sent = castGUID ~= nil and not issecretvalue(castGUID) and sentTargets[castGUID]
		if not sent then
			return nil
		end
		sentTargets[castGUID] = nil
		return sent.life or nil
	end

	local function add(entry, record)
		record.time = entry[1]
		record.entry = count
		records[#records + 1] = record
	end

	local adapter = {}

	-- Entry numbers count every pushed event, so they match the Trace. Returns
	-- the entry's number.
	function adapter.Push(entry)
		count = count + 1
		local time, event = entry[1], entry[2]
		if frameTime and time ~= frameTime then
			closeFrame()
		end
		frameTime = time

		if event == "NAME_PLATE_UNIT_ADDED" then
			local life = { unitKey = unitKeyOf(entry), shownAt = time }
			lives[entry[3]] = life
			if entry.frame then
				if lifeOnFrame[entry.frame] then
					lifeOnFrame[entry.frame].reused = true
				end
				lifeOnFrame[entry.frame] = life
			end
		elseif event == "NAME_PLATE_UNIT_REMOVED" then
			local life = lifeOf(entry[3])
			life.hid = { frame = entry.frame, wasTarget = entry.wasTarget, classification = entry.classification,
				isBoss = entry.isBoss, isPlayer = entry.isPlayer }
			life.hidAt = time
			if entry.frame then
				lifeOnFrame[entry.frame] = life
			end
			if life.unitKey then
				life.unitKey.hid, life.unitKey.hiddenAt = life.hid, time
			end
			lives[entry[3]] = nil
			rememberHidden(entry, life)
			add(entry, { kind = "hide" })
		elseif event == "UNIT_COMBAT" then
			local unit = unitOf(entry)
			if unit then
				local hidden = unit == NO_PLATE and hiddenFor(entry) or nil
				reports[#reports + 1] = {
					index = count,
					unit = hidden and hidden.token or unit,
					life = hidden and hidden.life or (unit == entry.plate and lifeOf(unit)) or nil,
					token = entry[3],
					time = time,
					action = entry[4],
					descriptor = entry[5],
					amount = entry[6],
					school = entry[7],
				}
			end
		elseif event == "COMBAT_LOG_MESSAGE" then
			if not isRefill(entry[7]) then
				add(entry, { kind = "line", lineKind = entry.lineKind, hasPet = entry.hasPet,
					spike = entry.spike, targetLife = targetLifeOf(entry) })
			end
		elseif event == "UNIT_SPELLCAST_SENT" then
			-- entry[4] is the target's name, which can be secret.
			rememberSent(entry)
			add(entry, { kind = "cast", stage = "SENT", unit = entry[3], spellID = entry[6] })
		elseif CAST_STAGES[event] then
			-- A cast whose target has no known plate life can be on a hidden unit,
			-- so it takes the hidden units as they are now: Identity gets the cast
			-- later, when a unit can already show again.
			local succeeded = event == "UNIT_SPELLCAST_SUCCEEDED"
			local startLife = succeeded and startTargetLife(entry) or nil
			add(entry, { kind = "cast", stage = CAST_STAGES[event], unit = entry[3], spellID = entry[5],
				target = entry.target, targetLife = entry.target and lifeOf(entry.target) or nil,
				startTargetLife = startLife, hiddenUnits = succeeded and not startLife and hiddenUnitKeys() or nil })
		elseif event == "PLAYER_SWING" then
			add(entry, { kind = "swing", swingType = entry[4], targetLife = targetLifeOf(entry) })
		end
		return count
	end

	function adapter.Tick(now)
		if frameTime and now > frameTime then
			closeFrame()
		end
	end

	return adapter
end
