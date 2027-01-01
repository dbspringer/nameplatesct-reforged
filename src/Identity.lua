local _, ns = ...

local School = ns.School

local Identity = {}
ns.Identity = Identity

-- Spell Identity: which spell made Your Hit, from the player's casts, the
-- Hit's time and school, and its Log Line's Line Kind. A tick takes its spell
-- from the table of spells that tick (TickSpells.lua): whole intervals after
-- the spell's cast on that unit or its landing there, then on its Tick
-- Rhythm there, from the mean of its ticks (see rhythmSource and rhythmOf),
-- or with its channel's stop (see
-- stopTickOf). At a Tick Tie each tied spell keeps every rhythm that can be
-- its own (see ofTick). A direct
-- hit or a shot takes the one cast that fits it of a spell that can make it
-- (see canHit), from that table or the table of spells that hit
-- (DirectSpells.lua), with the school the table gives or, for a wand's Shoot,
-- that Spell Facts have learned (ADR 0004). On Forever an area spell's ticks
-- come as direct hits, so a direct hit can also take an area spell, each
-- interval after its cast, the first up to DIRECT_WINDOW later for one that
-- travels (see areaOf). A Seal Proc, a Rogue's Poison Procs and a Warlock's
-- Brand Proc have no cast: a Seal Proc goes by the Active Seal and a landed
-- swing, a poison by its school and a landed melee hit, a Brand Proc by its
-- school and the pet's landed swing line (see newSealTracker,
-- newPoisonTracker and newBrandTracker). A Warrior's Deep Wounds has no cast
-- either, and goes by its rhythm (see newDeepWoundsTracker), and a
-- Consecration tick by its grid of whole seconds after the cast (see
-- GroundSpell). A Hunter's Trap
-- Hit comes long after the trap's cast, and goes by its school and the traps
-- that can still do damage (see newTrapTracker). A Spike Hit goes by its
-- school and the spike on the player's shield, which comes with its Log Line
-- (see Events.lua). Each of these Castless Hits'
-- sources, with Consecration's and Flamestrike's grounds, is one row of
-- castlessRows, which says how a cast that fits changes its claim. A Shield
-- Hit has a Line Kind of its own, so no cast fits it, and goes by its school.
-- When it is not sure, it gives none. A Hit that gets none can still get its
-- Possible Spells, when one of two or three known spells surely made it (see
-- ofTick and possibleOfCasts).

-- How long after its cast a spell can land (see Pairing).
local DIRECT_WINDOW = ns.Pairing.DIRECT_WINDOW
-- A ranged attack can fly longer.
local SHOT_FLIGHT = ns.Pairing.SHOT_FLIGHT
-- How much later than its time a Hit can be decided, with a margin. Casts stay
-- this much longer.
local DECIDE_LATE = ns.Pairing.LATEST_DECISION + 0.1
-- How far a tick can be from its Tick Rhythm (see Pairing).
local TICK_TOLERANCE = ns.Pairing.TICK_TOLERANCE
-- How near another DoT's due tick keeps a Stop Tick unsure: twice the
-- rhythm's tolerance, as a killing tick can come a little off its rhythm.
local STOP_RIVAL = 2 * TICK_TOLERANCE
-- DoTs that the tick table leaves out but whose tick can still kill the mob
-- in a channel's stop frame, so they count against a Stop Tick: Curse of Doom
-- (Bane of Doom on Forever), one Shadow tick at 60 s (Classic IDs, unverified
-- on Forever).
local RIVAL_ONLY = {}
for _, spellID in ipairs({ 603, 30910 }) do
	RIVAL_ONLY[spellID] = { interval = 60, duration = 60, school = ns.School.SHADOW }
end
-- How long any DoT can run, for a cast whose spell ID is secret.
local LONGEST_DOT = ns.LONGEST_DOT
-- A school counts once this many Hits agree on it.
local AGREEING_HITS = 2
-- How long after its cast the miss of a spell's application can come, for
-- a spell that does not travel: the Warlock Traces show these misses at the
-- cast's own time.
local MISS_WINDOW = 0.1
-- How soon after the swing that landed it a Seal Proc comes (see Pairing).
local SEAL_PROC_WINDOW = ns.Pairing.SEAL_PROC_WINDOW
-- How long a Seal's aura lasts (see Pairing).
local SEAL_DURATION = ns.Pairing.SEAL_DURATION
-- Other players' Consecration ticked up to 8.1 s after its cast in the Traces.
local CONSECRATION_DURATION = 8.2
-- Consecration's ticks, on every unit at once, come at its cast plus whole
-- seconds: other Paladins' 5924 ticks in four Combat Log Files came 1 to 8 s
-- after the cast, plus 0.008 to 0.06 s (p1 to p99), with no drift, and the
-- player's own area spells' first tick Hit came one interval after the
-- client's cast event, within 0.02 s (p5 to p95; Paladin Icons Research).
-- A tick on this grid is told from a Seal Proc, which comes just after a
-- swing; a wider tolerance lets more Procs and Holy Shield hits fit it.
local CONSECRATION_TICKS = 8
local CONSECRATION_GRID_TOLERANCE = 0.06
-- How long Flamestrike's ground can still make a Hit after its cast: its last
-- ground damage came 8.034 s after the cast in the Combat Log Files, and
-- Pairing lets a direct line come up to 0.125 s before its Hit.
local FLAMESTRIKE_GROUND = 8.3
-- How long a Seal change stays for a Hit decided late: an early Hit's wait on a
-- melee line is the longest, and this is well past it.
local SEAL_CHANGE_AGE = 2
-- A Poison Proc's spells, by their first rank's damage spell ID, so that each
-- rank shows one icon and name: Instant Poison's direct hit and Deadly
-- Poison's tick (Forever's spell data, build 1.60.1.70888).
local INSTANT_POISON, DEADLY_POISON = 8680, 2818
-- Instant Poison comes just after the melee hit that landed it: 339 of 341 of
-- a party Rogue's in warlock-rfk came 1 to 100 ms after one of their swings
-- or strikes in the Combat Log File, on the same target. The same window as a
-- Seal Proc's.
local POISON_PROC_WINDOW = 0.15
-- A Brand Proc's spell: the damage spell of a Warlock's Demonic Brand
-- (Forever), which the pet's Hits set off. An Imp's is another spell, Fire
-- (warlock-maraudon: 159 in the Combat Log File, against 98 Shadow ones).
local DEMONIC_BRAND, IMP_BRAND = 1293697, 1293698
-- How soon after the pet's landed swing line a Brand Proc's line comes (see
-- Pairing).
local BRAND_PROC_WINDOW = ns.Pairing.BRAND_PROC_WINDOW
-- How long a set trap waits for a mob: 60 s for every trap, by a Forever
-- source, as its cast's duration index in the spell data gives.
local TRAP_LIFE = 60

-- How long a cast can explain a Hit: a direct hit until DIRECT_WINDOW, a shot
-- until SHOT_FLIGHT, a first tick until one interval after it lands, an area
-- spell's ticks until its duration ends.
local CAST_AGE = SHOT_FLIGHT + DECIDE_LATE + TICK_TOLERANCE
for _, spell in pairs(ns.TickSpells) do
	local lasts = spell.area and spell.duration or spell.interval + DIRECT_WINDOW
	CAST_AGE = math.max(CAST_AGE, lasts + DECIDE_LATE + TICK_TOLERANCE)
end

local function isMiss(lineKind)
	return ns.LineKind.Reports(lineKind) == "miss"
end

-- Drops saved Spell Facts of spells that do not learn their school, and
-- facts that do not have the shape below, such as ones edited by hand or
-- kept by group before release 1, so that a bad entry costs its icon and
-- nothing more.
local function clean(saved)
	for spellID, facts in pairs(saved) do
		local direct = ns.DirectSpells[spellID]
		if not (direct and direct.learns) or type(facts) ~= "table" or type(facts.school) ~= "number"
			or type(facts.hits) ~= "number" then
			saved[spellID] = nil
		end
	end
end

-- Whether a tick comes one interval after from, with extra time for a spell
-- that travels. tolerance defaults to TICK_TOLERANCE.
local function firstTickFits(hit, spell, from, extra, tolerance)
	tolerance = tolerance or TICK_TOLERANCE
	local since = hit.time - from
	return since >= spell.interval - tolerance and since <= spell.interval + tolerance + extra
end

-- Whether a channel stopped before this Hit: its last tick can come with the
-- stop.
local function stoppedBefore(cast, hit)
	return cast.stopped ~= nil and hit.time > cast.stopped + TICK_TOLERANCE
end

-- How many whole intervals, one or more, a tick comes after from, or nil when
-- it comes more than tolerance (by default TICK_TOLERANCE) off them. A
-- quickened DoT also ticks half-way, so its count can end in a half.
local function intervalsAfter(hit, spell, from, tolerance, quickened)
	local since = hit.time - from
	local step = quickened and 0.5 or 1
	local steps = math.floor(since / (spell.interval * step) + 0.5) * step
	if steps >= step and math.abs(since - steps * spell.interval) <= (tolerance or TICK_TOLERANCE) then
		return steps
	end
end

-- Whether a cast came before a Hit: by time, and in one frame by entry number,
-- as they share a time.
local function cameBefore(record, hit)
	if record.time ~= hit.time then
		return record.time < hit.time
	end
	return not record.entry or not hit.entry or record.entry < hit.entry
end

-- The key of a plate life's unit for its Tick Rhythms and the casts on it: the
-- unit key that all plate lives of the unit share, or, when its GUID is secret,
-- the plate life itself (see Adapter.New).
local function keyOfLife(life)
	return life and life.unitKey or life
end

-- The key of a Hit's unit for its Tick Rhythms: its plate life's key, as one
-- token shows other units over time, or the unit.
local function plateOf(hit)
	return keyOfLife(hit.life) or hit.unit
end

-- Whether two tick decisions can be the same spell's: the same time on the
-- same unit, and the same school or a secret one.
local function sameTick(a, b)
	if plateOf(a.hit) ~= plateOf(b.hit) or a.hit.time ~= b.hit.time then
		return false
	end
	local schoolA, schoolB = a.hit.school, b.hit.school
	return issecretvalue(schoolA) or issecretvalue(schoolB) or schoolA == schoolB
end

-- The most Possible Spells a Hit can have: a stack of more icons tells the
-- player little.
local MAX_POSSIBLE = 3

local function firstRankOf(spellID)
	local spell = ns.TickSpells[spellID] or ns.DirectSpells[spellID] or ns.Traps[spellID]
	return spell and spell.firstRank or spellID
end

-- The Possible Spells from these spell IDs: each spell once, in the order of
-- its first rank, so a given set always shows the same stack. nil for fewer
-- than two spells, or more than MAX_POSSIBLE.
local function possibleOf(spellIDs)
	local seen, list = {}, {}
	for _, spellID in ipairs(spellIDs) do
		local first = firstRankOf(spellID)
		if not seen[first] then
			seen[first] = true
			list[#list + 1] = spellID
		end
	end
	if #list < 2 or #list > MAX_POSSIBLE then
		return nil
	end
	table.sort(list, function(a, b)
		return firstRankOf(a) < firstRankOf(b)
	end)
	return list
end

-- The recent landed Hits or lines that can set off a Proc with no cast, each
-- with its time and, when given, its plate. Each is kept while a Hit decided
-- up to DECIDE_LATE late can still need it.
local function newTriggers(window)
	local list = {}
	local triggers = {}

	function triggers.Add(time, plate, school)
		while list[1] and time - list[1].time > window + DECIDE_LATE do
			table.remove(list, 1)
		end
		list[#list + 1] = { time = time, plate = plate, school = school }
	end

	-- Whether one came at most window before time, or at it, and passes
	-- accept(trigger, since) when that is given.
	function triggers.Before(time, accept)
		for _, trigger in ipairs(list) do
			local since = time - trigger.time
			if since >= 0 and since <= window and (not accept or accept(trigger, since)) then
				return true
			end
		end
		return false
	end

	return triggers
end

-- Follows the player's Active Seal, Consecration, and landed swings, which are
-- all that tie a Seal Proc or a Judgement to the player, as a proc has no cast.
local function newSealTracker()
	-- The changes of the Active Seal, from the player's casts, oldest first:
	-- { time, entry, spellID }, with no spellID when none is active or its Seal
	-- Proc gets no icon. A Hit can be decided after a later cast (Flow gives a
	-- frame's casts to Identity before its Hits), so a Hit looks up the Seal of
	-- its own moment.
	local sealChanges = {}
	-- The player's recent casts of Consecration, or ones that could be (secret),
	-- oldest first: { time, entry, spellID, secret }. A late Hit can need an
	-- older one than the latest.
	local consecrations = {}
	-- The player's latest swing lines that landed.
	local swingLines = newTriggers(SEAL_PROC_WINDOW)

	-- Keeps the changes of the Active Seal, which a late Hit can still need, and
	-- the change that was in force before them.
	local function changeSeal(record, spellID)
		while sealChanges[2] and record.time - sealChanges[2].time > SEAL_CHANGE_AGE do
			table.remove(sealChanges, 1)
		end
		sealChanges[#sealChanges + 1] = { time = record.time, entry = record.entry, spellID = spellID }
	end

	local function noteConsecration(record, secret)
		while consecrations[1] and record.time - consecrations[1].time > CONSECRATION_DURATION + SEAL_CHANGE_AGE do
			table.remove(consecrations, 1)
		end
		consecrations[#consecrations + 1] = { time = record.time, entry = record.entry,
			spellID = not secret and record.spellID or nil, secret = secret == true }
	end

	local tracker = {}

	-- Takes a cast of the player. A cast whose spell ID is secret could be another
	-- Seal or Consecration, so it counts as both. Judgement does not end a Seal on
	-- Forever: 26 of 77 Judgements in the Traces had a proc of the same Seal after
	-- them with no recast.
	function tracker.Cast(record, secret)
		if secret then
			changeSeal(record, nil)
			noteConsecration(record, true)
			return
		end
		local spellID = record.spellID
		local proc = ns.Seals[spellID]
		if proc ~= nil then
			changeSeal(record, proc and spellID or nil)
		elseif ns.ConsecrationSpells[spellID] then
			noteConsecration(record)
		end
	end

	-- A pet's swing line has no Seal Proc, and a swing that missed lands none.
	function tracker.Line(record)
		if record.lineKind ~= "swing" or record.pet then
			return
		end
		swingLines.Add(record.time)
	end

	-- Whether Consecration could be ticking at this Hit's moment. Its ticks are
	-- direct Holy Hits with no cast, so they look like a Seal Proc or a Judgement.
	function tracker.Consecrated(hit)
		for _, cast in ipairs(consecrations) do
			if cameBefore(cast, hit) and hit.time - cast.time <= CONSECRATION_DURATION then
				return true
			end
		end
		return false
	end

	-- Whether a cast whose spell ID is secret could be a Consecration ticking at
	-- this Hit's moment. Its grid is not known, so it ties no tick.
	function tracker.SecretConsecrated(hit)
		for _, cast in ipairs(consecrations) do
			if cast.secret and cameBefore(cast, hit) and hit.time - cast.time <= CONSECRATION_DURATION then
				return true
			end
		end
		return false
	end

	-- The spell of the player's Consecration whose grid this Hit's moment is on
	-- (see CONSECRATION_GRID_TOLERANCE), or nil.
	function tracker.GroundSpell(hit)
		for _, cast in ipairs(consecrations) do
			if not cast.secret and cameBefore(cast, hit) then
				local since = hit.time - cast.time
				local steps = math.floor(since + 0.5)
				if steps >= 1 and steps <= CONSECRATION_TICKS
					and math.abs(since - steps) <= CONSECRATION_GRID_TOLERANCE then
					return cast.spellID
				end
			end
		end
		return nil
	end

	-- The Active Seal's spell if this direct Hit could be its Seal Proc, or nil: a
	-- proc has no cast and no Tick Rhythm, so only the Seal being on the player and
	-- a landed swing just before tie it to the Seal. A miss has no school, and
	-- another on-hit proc's miss looks the same (Touch of the Grave's 21 and
	-- Windfury's 4 to Seal of Command's 4 in the Traces), so it gets none. A
	-- Consecration tick on its grid can also be just after a swing (see the
	-- Seal Proc row), and one from a secret cast at any time.
	function tracker.ProcSpell(hit, school)
		if school ~= School.HOLY then
			return nil
		end
		local seal
		for _, change in ipairs(sealChanges) do
			if not cameBefore(change, hit) then
				break
			end
			seal = change
		end
		if not seal or not seal.spellID or hit.time - seal.time > SEAL_DURATION then
			return nil
		end
		if tracker.SecretConsecrated(hit) then
			return nil
		end
		return swingLines.Before(hit.time) and seal.spellID or nil
	end

	return tracker
end

-- Follows the player's landed melee hits, which are all that tie Instant
-- Poison's Hit to the player, as a proc has no cast. A Rogue has no Nature
-- spell, so a Nature Hit with no cast is a poison's, or a rare item proc's,
-- which then shows a poison's icon: the poison on a weapon is not checked
-- (ADR 0004).
local function newPoisonTracker()
	-- The player's latest landed swing lines and strike Hits.
	local landed = newTriggers(POISON_PROC_WINDOW)

	local tracker = {}

	-- A pet's swing line lands no poison, and a swing that missed lands none.
	function tracker.Line(record)
		if record.lineKind == "swing" and not record.pet then
			landed.Add(record.time)
		end
	end

	-- A strike's Hit: a Physical direct Hit of the player's.
	function tracker.Strike(hit)
		landed.Add(hit.time)
	end

	-- Instant Poison if this Nature direct Hit comes just after a landed melee
	-- hit, or nil.
	function tracker.ProcSpell(hit)
		return landed.Before(hit.time) and INSTANT_POISON or nil
	end

	return tracker
end

-- Follows the lines of the pet's landed swings and spell Hits, which are all
-- that tie a Brand Proc to the player, as a proc has no cast. A Brand Proc is
-- Shadow, so a Warlock's Shadow Hit just after such a line is one, unless a
-- cast fits it that could be the pet's: the pet's Lash of Pain also comes just
-- after its swing line at times (ADR 0004).
local function newBrandTracker()
	-- The latest lines of the pet's landed swings, and of its spell Hits, each
	-- with its time and, for a spell Hit, its plate.
	local swings, spells = newTriggers(BRAND_PROC_WINDOW), newTriggers(BRAND_PROC_WINDOW)

	local tracker = {}

	-- A swing that missed sets off no Brand Proc (none in warlock-zf).
	function tracker.Line(record)
		if record.lineKind == "swing" and record.pet then
			swings.Add(record.time)
		end
	end

	-- The line of a Hit that is surely the pet's spell's, and not a miss, the
	-- Hit's plate, and the spell's school.
	function tracker.PetSpell(line, plate, school)
		if line.time then
			spells.Add(line.time, plate, school)
		end
	end

	-- Demonic Brand if this direct Hit's Log Line came just after a landed
	-- pet swing line, or after the line of the pet's spell Hit on its plate,
	-- or nil. A Brand Proc hits the mob whose Brand the pet's Hit used. A line
	-- in the spell Hit's own frame does not count: in warlock-zf, 39 Brand
	-- Procs came 0.008 to 0.040 s after a Lash of Pain line, and the one Shadow
	-- line of the player's in that window came in its frame (hit 8342). A Fire
	-- Hit is the Imp's Brand Proc, which comes only after its Fire spell's
	-- Hit (warlock-maraudon: 159 of 159, 0 to 38 ms after a Firebolt line),
	-- as an Imp makes no swing.
	function tracker.ProcSpell(line, plate, school)
		if not line.time then
			return nil
		end
		-- Whether the line of the pet's spell Hit of a Fire spell, or of
		-- another, came just before on this plate.
		local function afterSpell(fire)
			return spells.Before(line.time, function(spell, since)
				return spell.plate == plate and since > 0 and (spell.school == School.FIRE) == fire
			end)
		end
		if school ~= School.FIRE and (swings.Before(line.time) or afterSpell(false)) then
			return DEMONIC_BRAND
		end
		return school ~= School.SHADOW and afterSpell(true) and IMP_BRAND or nil
	end

	return tracker
end

-- Deep Wounds' talent, whose icon and name its Hits show, and its bleed's
-- tick interval (Forever's 412609: every 3 s for 12 s). On Forever the bleed
-- is a dummy aura with a separate damage spell (412613), so its Hits can come
-- on tick or direct lines (unverified); its tooltip says a crit sets it off.
local DEEP_WOUNDS, DEEP_WOUNDS_INTERVAL = 12834, 3
-- Sweeping Strikes' cast, and how long its extra Hits can come after it:
-- Classic's 10 s (unverified on Forever). Its extra Hits on a second unit have
-- no cast of their own either, and a weapon of about 3 s speed puts them on
-- Deep Wounds' rhythm.
local SWEEPING_STRIKES, SWEEPING_STRIKES_DURATION = 12292, 10

-- Follows a Warrior's Physical Hits with no cast, which are all that tie a
-- Follows the traps that the player set, which are all that tie a Trap Hit to
-- the player: a mob sets the trap off at a time that nothing tells, and its
-- damage has no cast. A Hunter has no Fire spell but its traps, and a pet's
-- Fire spell has a cast, so a Fire Hit that no cast fits is a trap's while one
-- can still do damage, or a rare item proc's, which then shows a trap's icon
-- (ADR 0004).
local function newTrapTracker()
	-- The player's recent trap casts, oldest first.
	local set = {}

	local tracker = {}

	-- A cast whose spell ID is secret sets no trap: a Trap Hit then gets none.
	function tracker.Cast(record, secret)
		local trap = not secret and ns.Traps[record.spellID]
		if not trap then
			return
		end
		while set[1] and record.time - set[1].time > TRAP_LIFE + ns.Traps[set[1].spellID].damage + DECIDE_LATE do
			table.remove(set, 1)
		end
		set[#set + 1] = { time = record.time, entry = record.entry, spellID = record.spellID }
	end

	-- The trap of this Fire Hit, or nil and both traps as its Possible
	-- Spells when both can still do damage. direct says it came on a direct
	-- line, which only Explosive Trap's damage can.
	function tracker.Of(hit, direct)
		local byTrap, spellIDs = {}, {}
		for _, cast in ipairs(set) do
			local trap = ns.Traps[cast.spellID]
			if cameBefore(cast, hit) and hit.time - cast.time <= TRAP_LIFE + trap.damage + TICK_TOLERANCE
				and (trap.direct or not direct) then
				if not byTrap[trap.firstRank] then
					spellIDs[#spellIDs + 1] = trap.firstRank
				end
				byTrap[trap.firstRank] = cast.spellID
			end
		end
		for i, first in ipairs(spellIDs) do
			spellIDs[i] = byTrap[first]
		end
		if #spellIDs == 1 then
			return spellIDs[1]
		end
		return nil, possibleOf(spellIDs)
	end

	return tracker
end

-- Deep Wounds tick to the player. Deep Wounds has no cast and its first tick
-- no anchor, since the crit that sets it off can be secret, so the first
-- such Hit on a unit starts a rhythm and gets none, and one an interval after
-- the unit's latest such Hit gets Deep Wounds: a Weapon Proc pairs as melee
-- and never comes here, and another castless Hit almost never lands on that
-- rhythm. Sweeping Strikes' extra Hits can, so a direct Hit gets none while
-- they can come.
local function newDeepWoundsTracker()
	-- By plate, the time of the latest Physical Hit with no cast.
	local lastBleed = setmetatable({}, { __mode = "k" })
	-- By plate, the times of each such Hit in the last interval, for a player
	-- with a Shield Spike, whose Hits come between Deep Wounds' ticks.
	local recentBleeds = setmetatable({}, { __mode = "k" })
	-- The times of the player's recent casts that can be Sweeping Strikes: its
	-- own, or one whose spell ID is secret. A held Hit is decided up to
	-- DECIDE_LATE late, so a later cast must not replace an older one.
	local sweepings = {}

	local function onRhythm(hit, from)
		return math.abs(hit.time - from - DEEP_WOUNDS_INTERVAL) <= TICK_TOLERANCE
	end

	-- Whether the Hit is one interval after any recent one on its plate, which
	-- it then joins.
	local function onRecentRhythm(hit, plate)
		local fits, kept = false, { hit.time }
		for _, time in ipairs(recentBleeds[plate] or {}) do
			fits = fits or onRhythm(hit, time)
			if hit.time - time <= DEEP_WOUNDS_INTERVAL + TICK_TOLERANCE then
				kept[#kept + 1] = time
			end
		end
		recentBleeds[plate] = kept
		return fits
	end

	local tracker = {}

	-- record is the cast record, with its time and entry.
	function tracker.Cast(record, secret)
		if secret or record.spellID == SWEEPING_STRIKES then
			while sweepings[1] and record.time - sweepings[1].time > SWEEPING_STRIKES_DURATION + DECIDE_LATE do
				table.remove(sweepings, 1)
			end
			sweepings[#sweepings + 1] = { time = record.time, entry = record.entry }
		end
	end

	-- A cast in the Hit's frame that came after it, as Flow can give a cast
	-- before it decides an earlier Hit, does not count.
	local function sweepingAt(hit)
		for _, cast in ipairs(sweepings) do
			if cameBefore(cast, hit) and hit.time - cast.time <= SWEEPING_STRIKES_DURATION then
				return true
			end
		end
		return false
	end

	-- Deep Wounds for a Physical Hit with no cast on this plate, or nil.
	-- direct says it came on a direct line, as Sweeping Strikes' Hits do, and
	-- startedAt is when Identity started: a Sweeping Strikes cast before it,
	-- as before a /reload, is unseen. blocked says another source could have
	-- made it: it keeps the rhythm going, but gets none. spiked says the
	-- player's shield has a spike. The second value says that Sweeping Strikes
	-- could have made the Hit.
	function tracker.ProcSpell(hit, plate, direct, startedAt, blocked, spiked)
		local sweeping = direct and (hit.time - startedAt <= SWEEPING_STRIKES_DURATION or sweepingAt(hit))
		-- A held Hit decided after a newer one on its plate keeps the rhythm
		-- on the newer one, and gets none.
		local last = lastBleed[plate]
		if last and hit.time < last then
			return nil, sweeping
		end
		lastBleed[plate] = hit.time
		local recent = spiked and onRecentRhythm(hit, plate)
		if blocked then
			return nil
		end
		if sweeping then
			return nil, true
		end
		if recent or last and onRhythm(hit, last) then
			return DEEP_WOUNDS
		end
	end

	return tracker
end

-- saved holds the Spell Facts by spell ID, and changes in place, so the
-- caller can keep it in SavedVariables: { [spellID] = { school, hits } }.
-- Only a ranged attack learns, so its facts are always for shots.
-- Cast(record) takes the adapter's cast records, and Line(record) its Log
-- Lines. Of(hit, line, together, sure) gives two values for Your Hit on an
-- enemy: its spell ID or nil, and, when that is nil, its Possible Spells (a
-- list of spell IDs) or nil. Hits come in about the
-- order of their time, a held Hit up to DECIDE_LATE late. together, for a
-- tick, is how many ticks that could be the same spell's came at that time on
-- that unit, this one included, and sure how many of them surely have its
-- school; nil means 1. SchoolOf(spellID) gives the school of a spell's hits, from a
-- table or from the Spell Facts that count, or nil. class is the player's
-- class token from UnitClass, which turns on the Poison Procs for a Rogue,
-- the Brand Procs for a Warlock, Deep Wounds for a Warrior, and the Trap Hits
-- for a Hunter. startedAt is
-- when the addon started, or nil for the first record's time, as in a
-- Trace's replay.
function Identity.New(saved, class, startedAt)
	clean(saved)
	-- Recent casts of the player and the pet: { time, spellID, unit, used,
	-- hitFrom, hitTo, hitUnits, units, missed, secret, lastTick, stopped,
	-- plate, hidden }. hitFrom and hitTo are the earliest and latest
	-- Hits that took the cast, hitUnits counts them by plate, and units counts
	-- the plates, for a multi-hit spell. A cast whose spell ID is secret
	-- still competes, but never wins. lastTick is an area spell's last tick
	-- on any unit, stopped when its channel stopped, and plate the key of
	-- the player's target when it started (see plateOf), or nil. hidden is the
	-- keys of the units that were hidden at a cast with no plate.
	local casts = {}
	-- The player's casts of spells that tick, of RIVAL_ONLY spells, and of
	-- secret spells, kept while their DoT can run, longer than casts: what
	-- rivalDue reads.
	local dotCasts = {}
	-- For each unit and spell that ticks, the Tick Rhythms it can have there:
	-- one, or after a Tick Tie each one that can be true (see ofTick). A rhythm
	-- is { source, cast, last, anchor, ticks, ends }: source is the time of the
	-- cast or landing that started it, cast that cast, last its last tick (none
	-- yet after a landing), anchor where its grid puts that tick (see
	-- rhythmOf), ticks how many ticks the anchor is the mean of, and ends when
	-- its duration ends. NO_RHYTHM stands for
	-- none yet, which a cast can still start. Weak keys, so a unit's rhythms
	-- go with its key.
	local rhythms = setmetatable({}, { __mode = "k" })
	local NO_RHYTHM = {}
	local seals = newSealTracker()
	-- The player's Flamestrike casts whose ground can still burn.
	local grounds = {}
	local poisons = class == "ROGUE" and newPoisonTracker() or nil
	local brands = class == "WARLOCK" and newBrandTracker() or nil
	local deepWounds = class == "WARRIOR" and newDeepWoundsTracker() or nil
	local traps = class == "HUNTER" and newTrapTracker() or nil
	-- The castless sources, one row for each, and their claim on a Hit (see
	-- castlessRows and castlessClaim).
	local castless, castlessClaim

	-- The school of the spell's hits, from a table or from the Spell Facts
	-- that count, or nil while it is not known.
	local function schoolOf(spellID)
		local spell = ns.TickSpells[spellID] or ns.DirectSpells[spellID]
		if spell and not spell.learns then
			return spell.school
		end
		local facts = saved[spellID]
		return facts and facts.hits >= AGREEING_HITS and facts.school or nil
	end

	-- A Hit teaches its spell's school; one that disagrees starts it again.
	-- A fact that counts starts again only at the second Hit in a row of one
	-- other school (facts.other holds the first): a new wand's Hits all
	-- disagree, but one Hit that does can be another player's that took the
	-- shot's line (warlock-rfk: 4 such Hits in 55 min, each of which cost the
	-- wand's school for 14 s or more).
	local function teach(spellID, school)
		local facts = saved[spellID]
		if facts and facts.school == school then
			facts.hits = facts.hits + 1
			facts.other = nil
		elseif facts and facts.hits >= AGREEING_HITS and facts.other ~= school then
			facts.other = school
		else
			saved[spellID] = { school = school, hits = 1 }
		end
	end

	-- Whether a cast can be the spell of a direct hit or a shot: a spell of
	-- that group in the table of spells that hit (a ranged attack only for a
	-- shot), or, for a direct hit only, a ticking spell whose cast hits. For a
	-- direct miss, any ticking spell, as its application can miss, but within
	-- MISS_WINDOW of its cast unless it travels; an area spell's cast puts
	-- nothing on a target to miss, so its flight does not count (its resisted
	-- ticks are areaOf's). A cast whose spell ID is secret could be any spell.
	local function canHit(cast, group, miss, age)
		if cast.secret then
			return true
		end
		local direct = ns.DirectSpells[cast.spellID]
		if direct then
			return (direct.shot == true) == (group == "shot")
		end
		local ticking = ns.TickSpells[cast.spellID]
		if not ticking or group == "shot" then
			return false
		end
		if miss then
			return (ticking.travels and not ticking.area) or age <= MISS_WINDOW
		end
		return ticking.hits
	end

	-- Whether the cast's spell learns its school, as a wand sets Shoot's.
	local function learns(cast)
		local direct = not cast.secret and ns.DirectSpells[cast.spellID]
		return direct and direct.learns
	end

	-- Whether a castless source could have made this Hit, at one of the
	-- points where one blocks a cast (see the could hooks in castlessRows).
	local function castlessCould(point, hit, school, cast)
		for _, row in ipairs(castless) do
			local could = row.could and row.could[point]
			if could and could(hit, school, cast) then
				return true
			end
		end
		return false
	end

	-- Whether a cast can still explain this Hit: one that no Hit used up, or
	-- a multi-hit spell's, while its Hits with this one span no more than its
	-- spread, and it has units and Hits on this unit left. The span counts
	-- from the earliest Hit, as a held Hit is decided late. Its later Hits fit
	-- by nearness alone, so it fits none that a castless ground or a castless
	-- proc's miss (a miss has no school) could have made. This holds for its
	-- Possible Spells too. hasRoom says whether a used cast still has room
	-- for this Hit, by its spread, units, and Hits on this unit.
	local function hasRoom(cast, hit)
		local direct = not cast.secret and ns.DirectSpells[cast.spellID]
		local multi = direct and direct.multi
		if not multi then
			return false
		end
		local onUnit = cast.hitUnits[plateOf(hit)] or 0
		if onUnit >= multi.perUnit or onUnit == 0 and multi.units and cast.units >= multi.units then
			return false
		end
		return math.max(cast.hitTo, hit.time) - math.min(cast.hitFrom, hit.time) <= multi.spread
	end

	local function isOpen(cast, hit, school, miss)
		return not cast.used or not miss and hasRoom(cast, hit) and not castlessCould("reuse", hit, school, cast)
	end

	-- The one cast that fits a direct hit or a shot by time and whose school
	-- is not known to differ from the Hit's, how many casts fit, and those
	-- casts. A cast of
	-- a spell that learns its school and that fits alone by time is taken even
	-- with another school, as a new wand changes Shoot's. Shots can overlap, as a
	-- flight can outlast the time between casts, and a shot's Hit can go unpaired.
	-- So when every fitting cast is one ranged attack, the Hit takes the oldest:
	-- the spell is sure, and no cast stays to block the next shot.
	local function castOf(hit, group, school, miss)
		local timely, lastTimely, fitting, lastFitting = 0, nil, 0, nil
		local oldestFitting, oneSpell, fittingCasts = nil, true, {}
		local groupWindow = group == "shot" and SHOT_FLIGHT or DIRECT_WINDOW
		-- A miss that a reused cast could still have made, but may not take,
		-- is unsure: another cast must not win it.
		local unsure = false
		for _, cast in ipairs(casts) do
			local age = hit.time - cast.time
			local direct = not cast.secret and ns.DirectSpells[cast.spellID]
			local window = direct and direct.window or groupWindow
			local inWindow = age >= 0 and age <= window and canHit(cast, group, miss, age)
			if miss and cast.used and inWindow and hasRoom(cast, hit) then
				unsure = true
			end
			if isOpen(cast, hit, school, miss) and inWindow then
				timely, lastTimely = timely + 1, cast
				local known = not cast.secret and schoolOf(cast.spellID)
				if not (school and known and known ~= school) then
					fitting, lastFitting = fitting + 1, cast
					fittingCasts[#fittingCasts + 1] = cast
					if not oldestFitting then
						oldestFitting = cast
					elseif cast.secret or oldestFitting.secret or cast.spellID ~= oldestFitting.spellID then
						oneSpell = false
					end
				end
			end
		end
		-- Its fitting casts leave the reused one out, so they are no Possible
		-- Spells.
		if unsure then
			return nil, fitting + 1, {}
		end
		if timely == 1 and learns(lastTimely) then
			return lastTimely, fitting, fittingCasts
		end
		if group == "shot" and fitting > 1 and oneSpell then
			return oldestFitting, fitting, fittingCasts
		end
		return fitting == 1 and lastFitting or nil, fitting, fittingCasts
	end

	-- The Possible Spells of a direct hit or a shot that these casts fit, or
	-- nil when one of them could be another spell: a cast whose spell ID is
	-- secret, or one of a spell whose school is not known (castOf already
	-- leaves out a cast whose school differs from the Hit's). The pet's casts
	-- count as the player's.
	-- The spell IDs of these casts, after any given first, or nil when one of
	-- them could be another spell: see possibleOfCasts.
	local function spellIDsOf(fittingCasts, first)
		local spellIDs = { first }
		for _, cast in ipairs(fittingCasts) do
			if cast.secret or not schoolOf(cast.spellID) then
				return nil
			end
			spellIDs[#spellIDs + 1] = cast.spellID
		end
		return spellIDs
	end

	local function possibleOfCasts(fittingCasts)
		local spellIDs = #fittingCasts >= 2 and spellIDsOf(fittingCasts)
		return spellIDs and possibleOf(spellIDs) or nil
	end

	-- The casts of the area spell whose tick this direct hit is, nil when none
	-- fits, or false when two area spells fit: one whose tick is due a whole
	-- number of
	-- intervals after the cast's last tick on any unit (zero for the same tick
	-- on another unit), or after the cast before its first, until its
	-- duration ends or its channel stops. Keeping to the last tick is meant
	-- for ticks that drift; the Rain of Fire Trace has two ticks on one unit,
	-- so drift and ticks on several units are untested.
	local function areaOf(hit, school)
		local fitting
		for _, cast in ipairs(casts) do
			local spell = cast.unit == "player" and not cast.secret and ns.TickSpells[cast.spellID]
			if spell and spell.area and (not school or spell.school == school)
				and hit.time - cast.time <= spell.duration + TICK_TOLERANCE
				and not stoppedBefore(cast, hit) then
				local from = cast.lastTick or cast.time
				local steps = math.floor((hit.time - from) / spell.interval + 0.5)
				local fits = (steps >= 1 or (steps == 0 and cast.lastTick))
					and math.abs(hit.time - from - steps * spell.interval) <= TICK_TOLERANCE
				-- A channel's last tick can come in its stop's frame, off the
				-- grid (a Stop Tick), as for the channels that tick.
				if not fits and cast.stopped == hit.time and cast.lastTick and hit.time > cast.lastTick
					and hit.time - cast.lastTick < spell.interval then
					fits = true
				end
				-- One that travels lands up to DIRECT_WINDOW later, so its first
				-- tick can too; later ticks, and a tick still in flight when the
				-- channel stops, get no such allowance.
				if not fits and not cast.lastTick and spell.travels then
					fits = firstTickFits(hit, spell, cast.time, DIRECT_WINDOW)
				end
				if fits then
					if fitting and fitting[1].spellID ~= cast.spellID then
						return false
					end
					fitting = fitting or {}
					fitting[#fitting + 1] = cast
				end
			end
		end
		return fitting
	end

	-- The unused casts that fit this Hit, and whether one of them is the
	-- pet's.
	local function castsFitting(hit, group, school)
		local _, _, fittingCasts = castOf(hit, group, school, false)
		for _, cast in ipairs(fittingCasts) do
			if cast.unit == "pet" then
				return fittingCasts, true
			end
		end
		return fittingCasts, false
	end

	local function ofDirect(hit, group, school, miss, plate)
		local areaCasts
		if group == "direct" then
			areaCasts = areaOf(hit, school)
		end
		if areaCasts == false then
			return nil
		elseif areaCasts then
			-- A Hit of this tick on another unit in this frame makes the tick
			-- sure. A second Hit on the same unit in the frame is not this
			-- tick's.
			local tickTaken = false
			for _, cast in ipairs(areaCasts) do
				if cast.lastTick ~= hit.time then
					cast.tickPlates = {}
				end
				tickTaken = tickTaken or cast.lastTick == hit.time and not cast.tickPlates[plate]
				cast.tickPlates[plate] = true
				cast.lastTick = hit.time
			end
			-- Another cast that fits, such as one that hits or a DoT whose
			-- application can miss, could have made the Hit too, so it gets
			-- none, and that cast stays for its own Hit.
			local _, fitting, fittingCasts = castOf(hit, group, school, miss)
			if fitting == 0 then
				return areaCasts[1].spellID
			end
			-- Unless only the pet's casts of spells that hit one unit fit:
			-- once the tick is sure, this Hit is the tick's too. The tick's
			-- first Hit gets both (warlock-maraudon: an open cast of the Imp's
			-- Firebolt met about half of the area ticks). A cast whose spell
			-- ID is secret can be a spell that hits several.
			local petOnly = fitting == #fittingCasts
			for _, cast in ipairs(fittingCasts) do
				local direct = not cast.secret and ns.DirectSpells[cast.spellID]
				petOnly = petOnly and cast.unit == "pet" and direct and not direct.multi
			end
			if not petOnly then
				return nil
			elseif tickTaken then
				return areaCasts[1].spellID
			end
			local spellIDs = spellIDsOf(fittingCasts, areaCasts[1].spellID)
			return nil, spellIDs and possibleOf(spellIDs)
		end
		local found, fitting, fittingCasts = castOf(hit, group, school, miss)
		if group == "direct" and not miss then
			local decided, spellID, possible = castlessClaim("areas", hit, nil, plate, school, function()
				return fitting > 0
			end)
			if decided then
				return spellID, possible
			end
		end
		if not found then
			-- A castless source could have made the Hit, so the casts that fit
			-- are not all its possible spells.
			if castlessCould("stack", hit, school) then
				return nil
			end
			return nil, possibleOfCasts(fittingCasts)
		end
		-- Judgement fits only by being near its cast, and so does a Consecration
		-- tick on its grid, so there the Hit gets the cast's spell and
		-- Consecration as its Possible Spells, and the cast stays. Other Holy
		-- spells keep their icon: their Hit comes at once, so it takes the cast
		-- before a tick can. A later Hit on the grid could be a tick, so it is
		-- treated the same (see takes in DirectSpells.lua). Off the grid, a
		-- Hit is no tick; after a secret cast that could be Consecration, any
		-- Hit could be one, so it gets none.
		local direct = not found.secret and ns.DirectSpells[found.spellID]
		if direct and (direct.window or direct.takes and hit.time - found.time > direct.takes)
			and castlessCould("near", hit, school) then
			local ground = seals.GroundSpell(hit)
			return nil, ground and possibleOf({ found.spellID, ground }) or nil
		end
		found.used = true
		found.hitFrom = math.min(found.hitFrom or hit.time, hit.time)
		found.hitTo = math.max(found.hitTo or hit.time, hit.time)
		found.hitUnits = found.hitUnits or {}
		if not found.hitUnits[plate] then
			found.units = (found.units or 0) + 1
		end
		found.hitUnits[plate] = (found.hitUnits[plate] or 0) + 1
		found.lastHits = found.lastHits or {}
		found.lastHits[plate] = hit.time
		-- A cast whose spell ID is secret competes but never wins. The pet's
		-- casts win as the player's do, since Your Hit is the pet's too.
		if found.secret then
			return nil
		end
		local spellID = found.spellID
		if school and learns(found) then
			teach(spellID, school)
		end
		local ticking = ns.TickSpells[spellID]
		if ticking and miss then
			-- A missed application gives no ticks.
			found.missed = true
		elseif ticking and ticking.travels and ticking.hits then
			-- The new landing replaces the spell's DoT on this unit, so its old
			-- Tick Rhythm ends; another tick on it, such as an Ignite's, must
			-- not take the spell.
			rhythms[plate] = rhythms[plate] or {}
			rhythms[plate][spellID] = { { source = hit.time } }
		end
		local known = schoolOf(spellID)
		return known and (not school or known == school) and spellID or nil, nil, found.unit == "pet"
	end

	-- Whether this spell can tick half-way between its ticks on this unit at
	-- this Hit: a channel of the player's that quickens DoTs of its school
	-- (Wrack) runs there, or on no known unit. The normal ticks do not move.
	-- last is the spell's last tick, if known: a tick just after it is not
	-- another one of the spell's, but can be the channel's own last tick, which
	-- comes with its stop.
	local function isQuickened(hit, spell, plate, last)
		if last and hit.time - last < spell.interval / 4 then
			return false
		end
		for _, cast in ipairs(casts) do
			local channel = cast.spellID and ns.TickSpells[cast.spellID]
			if channel and channel.quickens and channel ~= spell and channel.school == spell.school
				and cast.unit == "player" and not cast.missed and (cast.plate == nil or cast.plate == plate)
				and cast.time <= hit.time and hit.time - cast.time <= channel.duration + TICK_TOLERANCE
				and not (cast.stopped and hit.time > cast.stopped) then
				return true
			end
		end
		return false
	end

	-- Whether a cast of the spell on this unit after since, and before this
	-- Hit, replaced the ticks from since: a refresh ends the old rhythm, and
	-- the older cast's grid, even before its own first tick fits. A cast with
	-- no target could be on any unit, and one that travels replaces the rhythm
	-- when it lands, so neither replaces anything here, nor does a recast of a
	-- spell that stacks, which keeps its grid (see endOf). But a cast with no
	-- target, made while this unit was hidden, counts as a refresh on it (see
	-- identity.Cast).
	local function refreshed(spellID, spell, plate, since, hit)
		if spell.travels or spell.stacks then
			return false
		end
		for _, cast in ipairs(casts) do
			if cast.spellID == spellID and cast.unit == "player" and not cast.missed
				and (cast.plate == plate or cast.hidden and cast.hidden[plate])
				and cast.time > since and cast.time < hit.time then
				return true
			end
		end
		return false
	end

	-- When the rhythm's duration ends for this Hit. Each recast of a spell that
	-- stacks, on this unit while its ticks still ran, starts the duration again.
	-- ends comes from a tick, which can be a little early.
	local function endOf(spellID, spell, rhythm, plate, hit)
		local ends = rhythm.ends
		if spell.stacks then
			for _, cast in ipairs(casts) do
				if cast.spellID == spellID and cast.unit == "player" and not cast.missed and cast.plate == plate
					and cast.time > rhythm.source and cast.time < hit.time and cast.time <= ends + TICK_TOLERANCE then
					ends = math.max(ends, cast.time + spell.duration)
				end
			end
		end
		return ends
	end

	-- Whether the cast only extends ticks that already ran on this unit, of a
	-- spell that stacks, so that it starts no grid of its own.
	local function extends(cast, spellID, spell, rhythm, plate)
		if not spell.stacks then
			return false
		end
		if rhythm and rhythm.last and cast.time <= endOf(spellID, spell, rhythm, plate, cast) + TICK_TOLERANCE then
			return true
		end
		for _, older in ipairs(casts) do
			if older.spellID == spellID and older.unit == "player" and not older.missed and older.plate == plate
				and older.time < cast.time and cast.time - older.time <= spell.duration then
				return true
			end
		end
		return false
	end

	-- Whether a rhythm can still fit a later tick: it has not run out, its
	-- channel has not stopped, and no recast has replaced it.
	local function stillRuns(spellID, spell, rhythm, plate, hit)
		return rhythm == NO_RHYTHM or not rhythm.last
			or hit.time <= endOf(spellID, spell, rhythm, plate, hit) + TICK_TOLERANCE
			and not (rhythm.cast and stoppedBefore(rhythm.cast, hit))
			and not refreshed(spellID, spell, plate, rhythm.source, hit)
	end

	-- The cast or landing whose Tick Rhythm on this unit this tick starts, and
	-- how many intervals after it the tick comes; nil when none fits. No spell
	-- drifts from its rhythm in the Traces, so a tick whose first tick came late
	-- still fits whole intervals after its source:
	-- - a spell that travels and hits: its landing on this unit;
	-- - another spell: a cast on this unit, the player's target when it started;
	-- - a cast with no target, as in Traces from before targets: its first tick
	--   only, on any unit, as a cast on one mob can fit the ticks of the same
	--   spell on another (warlock-rfk, warlock-bfd-group).
	-- A spell that travels without a hit lands up to DIRECT_WINDOW late, so it
	-- gets that much more time for its first tick and no later one. Each source
	-- starts one rhythm on each unit, and a cast no older than the rhythm's own
	-- source, whose ticks a refresh replaced, starts none. Returns the source's
	-- time, the intervals, and the cast.
	local function rhythmSource(hit, spellID, spell, rhythm, plate)
		if spell.travels and spell.hits then
			local landed = rhythm and not rhythm.last and rhythm.source
			local steps = landed and intervalsAfter(hit, spell, landed)
			if steps and hit.time - landed <= spell.duration + TICK_TOLERANCE then
				return landed, steps
			end
			return nil
		end
		local extra = spell.travels and DIRECT_WINDOW or 0
		local quickened = isQuickened(hit, spell, plate)
		local found, foundSteps
		for _, cast in ipairs(casts) do
			if cast.spellID == spellID and cast.unit == "player" and not cast.missed
				and not (rhythm and cast.time <= rhythm.source) and (cast.plate == nil or cast.plate == plate)
				and not stoppedBefore(cast, hit) and not refreshed(spellID, spell, plate, cast.time, hit)
				and not extends(cast, spellID, spell, rhythm, plate) then
				if firstTickFits(hit, spell, cast.time, extra) then
					found, foundSteps = cast, 1
				elseif cast.plate and not spell.travels and hit.time - cast.time <= spell.duration + TICK_TOLERANCE then
					local steps = intervalsAfter(hit, spell, cast.time, nil, quickened)
					if steps then
						found, foundSteps = cast, steps
					end
				end
			end
		end
		return found and found.time, foundSteps, found
	end

	-- The Tick Rhythm that this tick gives the spell, or nil if it does not
	-- fit. A tick that fits a cast or landing starts a new rhythm and duration,
	-- as a refresh does, even on the old rhythm. Otherwise a rhythm fits whole
	-- intervals after its anchor until its duration ends, so one tick that
	-- came late, or a resisted one, costs only its own icon; one that ran out
	-- fits no more, nor does a channel's after it stopped.
	-- The anchor is the mean of the rhythm's ticks, each moved by whole
	-- intervals onto the last one. A tick comes a little early or late around
	-- a grid that does not drift, so a late tick and an early one after it can
	-- be more than TICK_TOLERANCE apart though each is near the grid. A half-way
	-- tick of a quickened DoT moves the anchor onto the tick before it, so that
	-- whole intervals still fit once the DoT is no longer quickened. Of 707
	-- labelled ticks after a rhythm's first in the checked Traces, 28 came
	-- more than 0.1 s off the last tick, and 18 off the mean.
	local function rhythmOf(hit, spellID, spell, rhythm, plate)
		local source, steps, cast = rhythmSource(hit, spellID, spell, rhythm, plate)
		if source then
			return { source = source, cast = cast, last = hit.time, anchor = hit.time - steps % 1 * spell.interval,
				ticks = 1, ends = hit.time - steps * spell.interval + spell.duration }
		end
		local intervals = rhythm and rhythm.anchor
			and intervalsAfter(hit, spell, rhythm.anchor, nil, isQuickened(hit, spell, plate, rhythm.last))
		if intervals and stillRuns(spellID, spell, rhythm, plate, hit) then
			local onGrid = rhythm.anchor + intervals * spell.interval
			return { source = rhythm.source, cast = rhythm.cast, last = hit.time,
				ends = endOf(spellID, spell, rhythm, plate, hit),
				anchor = onGrid + (hit.time - onGrid) / (rhythm.ticks + 1) - intervals % 1 * spell.interval,
				ticks = rhythm.ticks + 1 }
		end
	end

	-- Whether a tick of another DoT of the school on this unit is due within
	-- STOP_RIVAL of this one, on a running rhythm's anchor, last tick, or
	-- source grid,
	-- or from a cast that no rhythm holds, while its DoT can run: its tick can
	-- kill the mob, which stops the channel in the same frame, and come a
	-- little off time.
	local function rivalDue(hit, school, plateRhythms, channelID, plate)
		local function rival(spellID)
			local spell = ns.TickSpells[spellID] or RIVAL_ONLY[spellID]
			return spellID ~= channelID and spell and not spell.area and (not school or spell.school == school) and spell
		end
		-- GetTime() is large, so a difference exactly STOP_RIVAL away can come
		-- out a hair over it: the window gets a little slack.
		local window = STOP_RIVAL + 1e-6
		local function due(spell, from, extra, quickened)
			return hit.time - from <= spell.duration + window
				and (firstTickFits(hit, spell, from, extra, window)
					or intervalsAfter(hit, spell, from, window, quickened) ~= nil)
		end
		for spellID, candidates in pairs(plateRhythms) do
			local spell = rival(spellID)
			for _, rhythm in ipairs(spell and candidates or {}) do
				if rhythm ~= NO_RHYTHM and not (rhythm.cast and stoppedBefore(rhythm.cast, hit)) then
					local quickened = isQuickened(hit, spell, plate, rhythm.last)
					if rhythm.last and hit.time <= rhythm.ends + window
						and (due(spell, rhythm.anchor, 0, quickened) or due(spell, rhythm.last, 0, quickened))
						or due(spell, rhythm.source, 0, quickened) then
						return true
					end
				end
			end
		end
		for _, cast in ipairs(dotCasts) do
			if cast.secret and hit.time - cast.time <= LONGEST_DOT + window then
				return true
			end
			-- On any unit: a mob whose GUID is secret gets a new key when its
			-- Nameplate shows again, so a cast's plate need not be its tick's.
			-- Half-way ticks count only for a cast on the channel's own unit, and
			-- not for a RIVAL_ONLY spell, which ticks once.
			local spell = not cast.secret and not cast.missed and rival(cast.spellID)
			local list = plateRhythms[cast.spellID]
			local quickened = spell and cast.plate == plate and ns.TickSpells[cast.spellID] ~= nil
				and isQuickened(hit, spell, plate, list and #list == 1 and list[1].last)
			if spell and not stoppedBefore(cast, hit)
				and due(spell, cast.time, spell.travels and DIRECT_WINDOW or 0, quickened) then
				return true
			end
		end
		return false
	end

	-- The channel whose Stop Tick this tick is, and its rhythm: a tick in the
	-- frame of its channel's stop, which can come before the rhythm's next tick
	-- when the channel ends early (warlock-drain-life). It must come less than
	-- one interval after the channel's last tick on this unit: a Hit in the
	-- stop's frame long after it can be one whose kill stopped the channel
	-- (warlock-rfk). Any of the channel's rhythms counts, as its last tick can
	-- have been a Tick Tie. The stop is known in time, as Flow takes a frame's
	-- casts before Pairing decides that frame's Hits.
	local function stopTickOf(hit, school, plateRhythms, plate)
		-- A DoT cast before Identity started, as before a /reload or a Trace's
		-- start, is in no list, so rivalDue cannot see it until it has run out
		-- (warlock-drain-life replayed from entry 3919).
		if hit.time - startedAt <= LONGEST_DOT + STOP_RIVAL then
			return nil
		end
		for spellID, candidates in pairs(plateRhythms) do
			local spell = ns.TickSpells[spellID]
			for _, rhythm in ipairs(candidates) do
				local cast = rhythm.cast
				if spell and not spell.area and (not school or spell.school == school) and cast and cast.stopped == hit.time
					and rhythm.last and hit.time > rhythm.last and hit.time - rhythm.last < spell.interval
					and not rivalDue(hit, school, plateRhythms, spellID, plate) then
					return spellID, rhythm
				end
			end
		end
	end

	-- Whether a player's DoT cast whose spell ID is secret could still be
	-- running at this Hit.
	local function secretDotRuns(hit)
		for _, cast in ipairs(dotCasts) do
			if cast.secret and hit.time - cast.time <= LONGEST_DOT + TICK_TOLERANCE then
				return true
			end
		end
		return false
	end

	-- Whether a DoT of this school that none of the spells in fits can still
	-- run on this Hit's unit from before its Nameplate showed: a unit that is
	-- back under a secret GUID has a new plate life, with none of the old one's
	-- Tick Rhythms, so that DoT's ticks fit no spell. Only a plate life that
	-- showed after the cast's hid, or after a cast on no known one, can be such
	-- a unit's. A unit key has no hidAt, as it stays the same when its unit is
	-- back.
	local function returnedDotRuns(hit, school, fits, plate)
		local shownAt = hit.life and hit.life.shownAt
		if not shownAt then
			return false
		end
		for _, cast in ipairs(dotCasts) do
			local spell = cast.spellID and ns.TickSpells[cast.spellID]
			local leftAt
			if not cast.plate then
				leftAt = cast.time
			elseif cast.plate ~= plate then
				leftAt = cast.plate.hidAt
			end
			if spell and not spell.area and spell.school == school and not cast.missed and not fits[cast.spellID]
				and leftAt and shownAt >= leftAt and hit.time - cast.time <= spell.duration + TICK_TOLERANCE then
				return true
			end
		end
		return false
	end

	-- Whether a RIVAL_ONLY spell's tick, from a cast on any unit as in
	-- rivalDue, is due at this Hit.
	local function rivalOnlyDue(hit, school)
		for _, cast in ipairs(dotCasts) do
			local spell = cast.spellID and RIVAL_ONLY[cast.spellID]
			if spell and not cast.missed and (not school or spell.school == school)
				and math.abs(hit.time - cast.time - spell.interval) <= TICK_TOLERANCE then
				return true
			end
		end
		return false
	end

	-- Rhythms with one source that met the same tick are one rhythm, though
	-- their anchors can differ by a little: keeping both lets the spell fit
	-- more ticks than its own, as a Tick Tie does (warlock-drain-life 4664).
	-- The one rhythm keeps the anchor that is the mean of more ticks (see
	-- addRhythm).
	local function sameRhythm(a, b)
		return a.source == b.source and (a.cast and a.cast.time) == (b.cast and b.cast.time) and a.last == b.last
			and a.ends == b.ends
	end

	local function addRhythm(list, rhythm)
		for i, kept in ipairs(list) do
			if sameRhythm(kept, rhythm) then
				if rhythm.ticks and rhythm.ticks > (kept.ticks or 0) then
					list[i] = rhythm
				end
				return
			end
		end
		list[#list + 1] = rhythm
	end

	local function ofTick(hit, school, together, sure, plate)
		local plateRhythms = rhythms[plate] or {}
		rhythms[plate] = plateRhythms
		local stopSpell, stopRhythm = stopTickOf(hit, school, plateRhythms, plate)
		-- For each spell that fits, the rhythms that this tick continues.
		local tried, moved, fits, found = {}, {}, 0, nil
		local function try(spellID)
			local spell = ns.TickSpells[spellID]
			-- An area spell's ticks come as direct hits.
			if tried[spellID] or not spell or spell.area or (school and spell.school ~= school) then
				return
			end
			tried[spellID] = true
			local list = {}
			for _, old in ipairs(plateRhythms[spellID] or { NO_RHYTHM }) do
				local rhythm = rhythmOf(hit, spellID, spell, old ~= NO_RHYTHM and old or nil, plate)
				if rhythm then
					addRhythm(list, rhythm)
				end
			end
			if #list > 0 then
				moved[spellID] = list
				fits, found = fits + 1, spellID
			end
		end
		for spellID in pairs(plateRhythms) do
			try(spellID)
		end
		for _, cast in ipairs(casts) do
			if cast.unit == "player" and not cast.secret then
				try(cast.spellID)
			end
		end
		-- A Stop Tick that its rhythm does not fit competes like a rhythm. It is
		-- off the rhythm's grid, so it starts a new anchor.
		if stopSpell and not moved[stopSpell] then
			moved[stopSpell] = { { source = stopRhythm.source, cast = stopRhythm.cast, last = hit.time,
				anchor = hit.time, ticks = 1, ends = stopRhythm.ends } }
			fits, found = fits + 1, stopSpell
		end
		-- A due tick of a spell that the tick table leaves out, such as Curse of
		-- Doom's, competes too, but has no rhythm to move or keep.
		local rivalOnly = rivalOnlyDue(hit, school)
		if rivalOnly then
			fits = fits + 1
		end
		-- A tick that fits one spell alone is that spell's, so it keeps only the
		-- rhythms that the tick continues. So does each spell that fits n ticks
		-- of one school at once, when no more than n spells fit: each ticked. A
		-- tick whose school is secret counts in n only for the icon, as it can be
		-- of another school.
		-- A Tick Tie is one spell's tick, but nothing tells which: a rhythm
		-- moved onto it would miss the other spell's own tick, which can come
		-- just after it, and Drain Life's 1 s interval divides the other DoTs',
		-- so a moved rhythm kept meeting its ticks (warlock-drain-life). So each
		-- tied spell keeps its old rhythms and adds the moved ones, until a tick
		-- fits it alone. n ticks that more than n spells fit are a tie too: a
		-- spell that sat out the frame would lose its true rhythm there.
		-- A rhythm that ran out, stopped, or was replaced by a recast becomes
		-- NO_RHYTHM, so that the cast can still give the spell's first tick
		-- (warlock-rfk 2154, 19406). Each spell keeps its true rhythm only while
		-- every tick comes within TICK_TOLERANCE of its anchor's grid.
		-- A spell that still holds rhythms from a tie fits more ticks than its
		-- own. A DoT cast whose spell ID is secret has no rhythm, so such a
		-- spell could be the only one that fits that DoT's tick: while one can
		-- run, that tick gets no icon and, like a tie, narrows no rhythm.
		local unsettled = fits == 1 and #(plateRhythms[found] or {}) > 1
		local secretRival = unsettled and secretDotRuns(hit)
		local tie = fits > (sure or 1) or secretRival
		for spellID, list in pairs(moved) do
			if tie then
				local spell = ns.TickSpells[spellID]
				local kept = {}
				for _, old in ipairs(plateRhythms[spellID] or { NO_RHYTHM }) do
					addRhythm(kept, stillRuns(spellID, spell, old, plate, hit) and old or NO_RHYTHM)
				end
				for _, rhythm in ipairs(list) do
					addRhythm(kept, rhythm)
				end
				plateRhythms[spellID] = kept
			else
				plateRhythms[spellID] = list
			end
		end
		-- Two ticks of one school at one time on one unit cannot be told
		-- apart, such as Fireball's and an Ignite that its crit started.
		if fits == 1 and not together and not secretRival then
			return found, nil, fits
		end
		-- A tick that no spell surely made alone has the spells that fit it as
		-- its Possible Spells, but only when it can be no other spell's: its
		-- school is public, no tick of a spell that the tick table leaves out
		-- is due, at least as many spells fit as ticks came, and no DoT can run
		-- unseen, from a cast whose spell ID is secret, from before Identity
		-- started (as before a /reload), or on a unit that hid and can be back
		-- as this one.
		if not school or rivalOnly or fits < (together or 1) or secretDotRuns(hit)
			or hit.time - startedAt <= LONGEST_DOT + TICK_TOLERANCE or returnedDotRuns(hit, school, moved, plate) then
			return nil, nil, fits
		end
		local spellIDs = {}
		for spellID in pairs(moved) do
			spellIDs[#spellIDs + 1] = spellID
		end
		return nil, possibleOf(spellIDs), fits
	end

	local identity = {}

	-- Starts Identity's clock at this time, unless a start time was given or
	-- a record came first: a replay's first entry.
	function identity.Start(time)
		startedAt = startedAt or time
	end

	function identity.Line(record)
		seals.Line(record)
		if poisons then
			poisons.Line(record)
		end
		if brands then
			brands.Line(record)
		end
	end
	identity.SchoolOf = schoolOf

	function identity.Cast(record)
		startedAt = startedAt or record.time
		if record.stage == "CHANNEL_STOP" and record.unit == "player" and not issecretvalue(record.spellID) then
			-- A channel's ticks end with it. The stop marks the oldest open cast
			-- of the spell, so a recast whose cast comes before the old channel's
			-- stop keeps its own ticks. A long channel's cast can leave casts
			-- before its stop, so the casts that Tick Rhythms hold count too.
			-- Only a cast whose channel can still run counts: a cast whose stop
			-- never came can stay in a Tick Rhythm on another mob (warlock-drain-life).
			local spell = ns.TickSpells[record.spellID]
			local runs = spell and spell.duration + TICK_TOLERANCE or math.huge
			local oldest
			local function consider(cast)
				if cast and cast.unit == "player" and cast.spellID == record.spellID and not cast.stopped
					and record.time - cast.time <= runs and not (oldest and oldest.time <= cast.time) then
					oldest = cast
				end
			end
			for _, cast in ipairs(casts) do
				consider(cast)
			end
			-- Of a spell's rhythms on a unit, only the newest cast counts: an
			-- older one that a Tick Tie kept is the cast of a channel that has
			-- ended, whose stop can have come with a secret spell ID.
			for _, plateRhythms in pairs(rhythms) do
				local newest
				for _, rhythm in ipairs(plateRhythms[record.spellID] or {}) do
					if rhythm.cast and not (newest and newest.time >= rhythm.cast.time) then
						newest = rhythm.cast
					end
				end
				consider(newest)
			end
			if oldest then
				oldest.stopped = record.time
			end
			return
		end
		if record.stage ~= "SUCCEEDED" or not ns.Adapter.OWN_UNITS[record.unit] then
			return
		end
		while casts[1] and record.time - casts[1].time > CAST_AGE do
			table.remove(casts, 1)
		end
		local secret = issecretvalue(record.spellID)
		if record.unit == "player" then
			seals.Cast(record, secret)
			if deepWounds then
				deepWounds.Cast(record, secret)
			end
			if traps then
				traps.Cast(record, secret)
			end
		end
		local cast = { time = record.time, entry = record.entry, spellID = not secret and record.spellID or nil,
			unit = record.unit,
			secret = secret or nil, plate = keyOfLife(record.startTargetLife) }
		casts[#casts + 1] = cast
		-- A cast whose spell ID is secret can be Flamestrike's.
		if record.unit == "player" and (secret or ns.FlamestrikeSpells[cast.spellID]) then
			while grounds[1] and record.time - grounds[1].time > FLAMESTRIKE_GROUND do
				table.remove(grounds, 1)
			end
			grounds[#grounds + 1] = cast
		end
		-- A cast with no known target can be a refresh on a unit that was hidden
		-- then. A refresh moves the spell's ticks off the old rhythm, which
		-- could then fit another spell's tick when the unit shows again. So
		-- such a unit loses the spell's rhythms, and the cast counts as a
		-- refresh there (see refreshed), which also ends an older cast's grid.
		if record.unit == "player" and cast.spellID and not cast.plate and record.hiddenUnits then
			cast.hidden = {}
			for _, key in ipairs(record.hiddenUnits) do
				cast.hidden[key] = true
				local unitRhythms = rhythms[key]
				if unitRhythms then
					unitRhythms[cast.spellID] = nil
				end
			end
		end
		local kept = {}
		for _, old in ipairs(dotCasts) do
			local spell = old.spellID and (ns.TickSpells[old.spellID] or RIVAL_ONLY[old.spellID])
			if record.time - old.time <= (spell and spell.duration or LONGEST_DOT) + DIRECT_WINDOW + STOP_RIVAL then
				kept[#kept + 1] = old
			end
		end
		dotCasts = kept
		local spell = cast.spellID and (ns.TickSpells[cast.spellID] or RIVAL_ONLY[cast.spellID])
		if record.unit == "player" and (secret or spell and not spell.area) then
			dotCasts[#dotCasts + 1] = cast
		end
	end

	-- Whether a Hit on a unit other than this plate took the cast.
	local function hitElsewhere(cast, plate)
		for other in pairs(cast.hitUnits) do
			if other ~= plate then
				return true
			end
		end
		return false
	end

	-- Whether a used cast in its window could still have made this Hit on
	-- this plate: a Hit on another unit took it, or one on this unit in this
	-- frame, which could be the castless one. A castless Hit can take a
	-- strike's cast before the strike lands. A cast's plate is the player's
	-- target as it started, which need not be the unit it hit, so it does
	-- not count.
	local function takenCastCould(hit, group, school, plate)
		for _, cast in ipairs(casts) do
			local age = hit.time - cast.time
			local direct = not cast.secret and ns.DirectSpells[cast.spellID]
			local known = not cast.secret and schoolOf(cast.spellID)
			if cast.used and (hitElsewhere(cast, plate) or cast.lastHits[plate] == hit.time)
				and age >= 0 and age <= (direct and direct.window or DIRECT_WINDOW) and canHit(cast, group, false, age)
				and not (known and known ~= school) then
				return true
			end
		end
		return false
	end

	-- Whether a Physical tick with no Tick Rhythm can still be a DoT's that
	-- the player cast, such as a Rend tick off its rhythm, so it is no Deep
	-- Wounds tick: a Physical DoT's cast, or one whose spell ID is secret,
	-- that can still run, or any from before Identity started, as before a
	-- /reload.
	local function physicalDotRuns(hit)
		if hit.time - startedAt <= LONGEST_DOT + TICK_TOLERANCE then
			return true
		end
		for _, cast in ipairs(dotCasts) do
			local spell = cast.spellID and ns.TickSpells[cast.spellID]
			local runs = spell and spell.duration or LONGEST_DOT
			if (cast.secret or spell and spell.school == School.PHYSICAL) and not cast.missed and cameBefore(cast, hit)
				and hit.time - cast.time <= runs + DIRECT_WINDOW + TICK_TOLERANCE then
				return true
			end
		end
		return false
	end

	-- ofDirect, which also tells the Brand tracker of a Hit that is surely the
	-- pet's spell's, as it can set off a Brand Proc; a miss sets off none.
	local function petNoted(hit, line, group, school, miss, plate)
		local spellID, possible, byPet = ofDirect(hit, group, school, miss, plate)
		if byPet and spellID and not miss and brands then
			brands.PetSpell(line, plate, schoolOf(spellID))
		end
		return spellID, possible
	end

	-- The castless sources (CONTEXT.md: Castless Hit), one row for each:
	-- at, the point where it claims (tick: a tick that no spell got; casts: a
	-- direct Hit, before the casts decide; areas: a direct Hit that no area
	-- spell's tick took, after it), the schools it can have (secret: also
	-- a Hit whose school is secret), claim(hit, line, plate), which gives
	-- its spell, or nil and its Possible Spells, and against, what a cast
	-- that fits does to the claim:
	--   yield: the claim stands only when no cast fits; else the usual rules
	--     decide. On a tick, a Tick Rhythm that fits counts as a cast.
	--   none: when a cast fits, the Hit gets none, and the cast stays.
	--   takenCast: as yield, and the Hit gets none while a cast that another
	--     Hit took could be its own.
	--   custom: decide(hit, line, plate, school, fitting) gives whether the
	--     row decided, then the spell and Possible Spells.
	-- could holds the checks by which a source blocks a cast, by point:
	-- stack, when no cast is found (no Possible Spells); reuse, for a used
	-- multi-hit cast with room (isOpen); near, for a cast that fits only
	-- by being near (Judgement, or a takes time). Each is
	-- could(hit, school, cast). The claim rows' class and school pairs do not
	-- overlap, except the Seal Proc's and Consecration's: the Seal Proc goes
	-- first, as it also decides a Hit that both could have made. Pairing has
	-- its own hints for the Brand and Seal Procs (PROC_HINTS).
	local function holyOrSecret(school)
		return school == nil or school == School.HOLY
	end
	-- Whether a multi-hit cast that a Hit already took has room for this one
	-- too, so the Hit can be its, while isOpen keeps the cast from it as a
	-- castless ground could have made it: then no castless claim may take the
	-- Hit either, or a list without the cast's spell.
	local function reusedCould(hit, school)
		if not castlessCould("reuse", hit, school) then
			return false
		end
		for _, cast in ipairs(casts) do
			local age = hit.time - cast.time
			local known = not cast.secret and schoolOf(cast.spellID)
			if cast.used and age >= 0 and age <= DIRECT_WINDOW and hasRoom(cast, hit)
				and not (known and known ~= school) then
				return true
			end
		end
		return false
	end
	local function castlessRows()
		local rows = {}
		-- A Rogue has no Nature spell, so a Nature Hit with no cast is a
		-- poison's (see newPoisonTracker).
		if poisons then
			rows[#rows + 1] = { name = "Instant Poison", at = "areas", schools = { [School.NATURE] = true },
				against = "yield", claim = poisons.ProcSpell }
			-- Its stacks tick as one, so crowding does not matter.
			rows[#rows + 1] = { name = "Deadly Poison", at = "tick", schools = { [School.NATURE] = true },
				against = "yield", claim = function()
					return DEADLY_POISON
				end }
		end
		if traps then
			rows[#rows + 1] = { name = "Trap Hit", at = "tick", schools = { [School.FIRE] = true },
				against = "yield", claim = function(hit)
					return traps.Of(hit, false)
				end }
			-- The pet's Lava Breath hits two mobs, so a cast that a Hit on
			-- another unit took can still be this Hit's.
			rows[#rows + 1] = { name = "Trap Hit", at = "casts", schools = { [School.FIRE] = true },
				against = "takenCast", claim = function(hit)
					return traps.Of(hit, true)
				end }
		end
		if deepWounds then
			-- Every Physical tick that no spell gets moves the rhythm, even one
			-- that a Tick Rhythm fits, as at a tie.
			rows[#rows + 1] = { name = "Deep Wounds", at = "tick", schools = { [School.PHYSICAL] = true },
				against = "custom", decide = function(hit, _, plate)
					return true, deepWounds.ProcSpell(hit, plate, false, startedAt, physicalDotRuns(hit))
				end }
			-- A taken cast that could be the Hit's leaves the rhythm alone. A
			-- Spike Hit comes on a direct line too, and a mob's swings can put
			-- one on the rhythm, so there it can be either.
			rows[#rows + 1] = { name = "Deep Wounds", at = "casts", schools = { [School.PHYSICAL] = true },
				against = "custom", decide = function(hit, line, plate, school, fitting)
					if #fitting() > 0 then
						return false
					end
					if takenCastCould(hit, "direct", school, plate) then
						return true, nil
					end
					local spike = ns.SpikeSpells[line.spike]
					local bleed, sweeping = deepWounds.ProcSpell(hit, plate, true, startedAt, false, spike ~= nil)
					if sweeping then
						return true, nil
					end
					if bleed and spike then
						return true, nil, possibleOf({ bleed, spike })
					end
					return true, bleed or spike
				end }
		end
		-- A strike that hits several mobs can still make this Hit after a Hit
		-- on another unit took its cast.
		rows[#rows + 1] = { name = "Spike Hit", at = "casts", schools = { [School.PHYSICAL] = true },
			against = "takenCast", claim = function(_, line)
				return ns.SpikeSpells[line.spike]
			end }
		if brands then
			rows[#rows + 1] = { name = "Brand Proc", at = "casts",
				schools = { [School.SHADOW] = true, [School.FIRE] = true }, secret = true,
				against = "custom", decide = function(hit, line, plate, school, fitting)
					local brand = brands.ProcSpell(line, plate, school)
					if not brand then
						return false
					end
					local fittingCasts, petFits = fitting()
					-- A line names no unit, so the pet's swing can have been on
					-- another mob, and a cast of the player's that fits could
					-- have made the Hit. No Warlock Trace has a Shadow Hit of
					-- the player's in the window, so for a Shadow Hit the Brand
					-- Proc wins (ADR 0004). Fire Hits do come in it, so a Hit of
					-- secret school gets Possible Spells, and so does a Fire
					-- Hit, which a cast of the player's that fits could have
					-- made as well (none did in warlock-maraudon, so it costs no
					-- icon there). The casts stay for their own Hits.
					if #fittingCasts == 0 or school == School.SHADOW and not petFits then
						return true, brand
					elseif not petFits then
						local spellIDs = spellIDsOf(fittingCasts, brand)
						return true, nil, spellIDs and possibleOf(spellIDs)
					end
					-- The pet's cast or the Brand Proc made it, so a stack of the
					-- casts alone could miss its spell.
					local spellID, possible = petNoted(hit, line, "direct", school, false, plate)
					if possible then
						possible[#possible + 1] = brand
						possible = possibleOf(possible)
					end
					return true, spellID, possible
				end }
		end
		-- A Seal or a Consecration from before Identity started, as before a
		-- /reload, is in no list, so a Holy Hit gets no stack until a Seal
		-- from then has run out.
		-- On Consecration's grid, a Proc just after a swing can be a tick too.
		rows[#rows + 1] = { name = "Seal Proc", at = "areas", schools = { [School.HOLY] = true },
			against = "none", claim = function(hit)
				if reusedCould(hit, School.HOLY) then
					return nil
				end
				local seal = seals.ProcSpell(hit, School.HOLY)
				local ground = seal and seals.GroundSpell(hit)
				if ground then
					return nil, possibleOf({ seal, ground })
				end
				return seal
			end, could = {
				stack = function(hit, school)
					return holyOrSecret(school)
						and (seals.ProcSpell(hit, School.HOLY) ~= nil or hit.time - startedAt <= SEAL_DURATION)
				end,
			} }
		-- Consecration's ticks are direct Holy Hits with no cast of their own,
		-- tied to the player by its grid (see GroundSpell).
		local function consecrated(hit, school)
			return holyOrSecret(school) and seals.Consecrated(hit)
		end
		rows[#rows + 1] = { name = "Consecration", at = "areas", schools = { [School.HOLY] = true },
			against = "yield", claim = function(hit)
				-- A secret cast could be the Seal of a Proc, or another
				-- Consecration.
				if reusedCould(hit, School.HOLY) or seals.SecretConsecrated(hit) then
					return nil
				end
				return seals.GroundSpell(hit)
			end, could = {
				stack = consecrated,
				reuse = function(hit, school)
					return consecrated(hit, school) or holyOrSecret(school) and hit.time - startedAt <= CONSECRATION_DURATION
				end,
				near = function(hit, school)
					return holyOrSecret(school) and (seals.GroundSpell(hit) ~= nil or seals.SecretConsecrated(hit))
				end,
			} }
		-- An older Flamestrike's ground burns with direct Fire Hits.
		rows[#rows + 1] = { name = "Flamestrike ground", could = {
			reuse = function(hit, school, cast)
				if school ~= nil and school ~= School.FIRE then
					return false
				end
				if hit.time - startedAt <= FLAMESTRIKE_GROUND then
					return true
				end
				for _, ground in ipairs(grounds) do
					if ground ~= cast and hit.time - ground.time <= FLAMESTRIKE_GROUND then
						return true
					end
				end
				return false
			end,
		} }
		return rows
	end
	castless = castlessRows()

	-- The castless sources' claim on this Hit: whether one decided, then its
	-- spell and Possible Spells. castsFit() says whether a cast fits it (for
	-- a tick, a Tick Rhythm), and fitting() gives the casts that fit a
	-- direct Hit and whether one is the pet's.
	function castlessClaim(at, hit, line, plate, school, castsFit, fitting)
		local group = at == "tick" and "tick" or "direct"
		for _, row in ipairs(castless) do
			if row.at == at and (row.schools[school] or row.secret and school == nil) then
				if row.against == "custom" then
					local decided, spellID, possible = row.decide(hit, line, plate, school, fitting)
					if decided then
						return true, spellID, possible
					end
				elseif row.against == "none" or not castsFit() then
					local spellID, possible = row.claim(hit, line, plate)
					if spellID or possible then
						if row.against == "none" and castsFit()
							or row.against == "takenCast" and takenCastCould(hit, group, school, plate) then
							return true, nil
						end
						return true, spellID, possible
					end
				end
			end
		end
		return false
	end

	-- A shot is a ranged attack's Hit, and only a ranged attack can make one, so
	-- a known spell's cast is in one group only. A miss reports school 1 whatever
	-- the spell, so it teaches nothing and uses the school of its spell's hits.
	function identity.Of(hit, line, together, sure)
		startedAt = startedAt or hit.time
		local plate = plateOf(hit)
		local miss = isMiss(line.lineKind)
		local school = not miss and not issecretvalue(hit.school) and hit.school or nil
		if line.lineKind == "shield" then
			return ns.ShieldSpells[school]
		end
		local group = ns.LineKind.Group(line.lineKind)
		if group == "tick" then
			local spellID, possible, fits = ofTick(hit, school, together, sure, plate)
			if spellID or possible then
				return spellID, possible
			end
			local _, castlessID, castlessPossible = castlessClaim("tick", hit, line, plate, school, function()
				return fits ~= 0
			end)
			return castlessID, castlessPossible
		end
		if poisons and group == "direct" and school == School.PHYSICAL then
			poisons.Strike(hit)
		end
		if not group then
			return nil
		end
		if group == "direct" and not miss then
			local fittingCasts, petFits
			local function fitting()
				if not fittingCasts then
					fittingCasts, petFits = castsFitting(hit, group, school)
				end
				return fittingCasts, petFits
			end
			local decided, spellID, possible = castlessClaim("casts", hit, line, plate, school, function()
				return #(fitting()) > 0
			end, fitting)
			if decided then
				return spellID, possible
			end
		end
		return petNoted(hit, line, group, school, miss, plate)
	end

	-- Of for each { hit, line } of decisions that came together, as a list of
	-- spell IDs and a list of Possible Spells by decision, with the
	-- number of ticks that came with each tick, and of those whose school is
	-- surely its own. A resisted tick reports school
	-- 1 whatever its spell, so only real ticks count. A Hit paired as melee has no spell. A
	-- Weapon Proc's line is a direct one, but its Hit must not use up a cast that
	-- it did not come from.
	function identity.OfAll(decisions)
		local spellIDs, possibles = {}, {}
		for i, decision in ipairs(decisions) do
			local together, sure
			if decision.line.lineKind == "tick" then
				for j, other in ipairs(decisions) do
					if j ~= i and other.line.lineKind == "tick" and sameTick(decision, other) then
						together = (together or 1) + 1
						if not issecretvalue(decision.hit.school) and not issecretvalue(other.hit.school) then
							sure = (sure or 1) + 1
						end
					end
				end
			end
			if decision.how ~= "melee" then
				spellIDs[i], possibles[i] = identity.Of(decision.hit, decision.line, together, sure)
			end
		end
		-- When no more spells fit n ticks than n, the first tick moves their
		-- rhythms onto the frame, so the frame's other ticks fit none. They are
		-- ticks of the same spells, so each takes the first one's Possible
		-- Spells, unless its school is secret and so could be another.
		for i, decision in ipairs(decisions) do
			if possibles[i] and decision.line.lineKind == "tick" then
				for j, other in ipairs(decisions) do
					if j ~= i and other.line.lineKind == "tick" and spellIDs[j] == nil and possibles[j] == nil
						and other.how ~= "melee" and not issecretvalue(other.hit.school) and sameTick(decision, other) then
						possibles[j] = possibles[i]
					end
				end
			end
		end
		return spellIDs, possibles
	end

	return identity
end
