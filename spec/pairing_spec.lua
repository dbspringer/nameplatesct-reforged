_G.issecretvalue = function(value)
	return value == "<secret>"
end
_G.Enum = { CombatLogMessageOrder = { Newest = 0, Oldest = 1 } }

local ns = {}
assert(loadfile("src/LineKind.lua"))("NameplateSCT_Reforged", ns)
assert(loadfile("src/TickSpells.lua"))("NameplateSCT_Reforged", ns)
assert(loadfile("src/Adapter.lua"))("NameplateSCT_Reforged", ns)
assert(loadfile("src/Pairing.lua"))("NameplateSCT_Reforged", ns)
assert(loadfile("src/DirectSpells.lua"))("NameplateSCT_Reforged", ns)
local Adapter, Pairing = ns.Adapter, ns.Pairing
local Trace = assert(loadfile("tools/trace.lua"))()

local entryCount = 0

local function hit(time, unit, school, action, amount)
	entryCount = entryCount + 1
	return { kind = "hit", time = time, entry = entryCount, unit = unit or "nameplate1", action = action or "WOUND",
		descriptor = "", amount = amount or 10, school = school or 32 }
end

-- A Log Line of the given Line Kind; with none, its kind is unknown, as under
-- a Log Filter that does not colour lines by kind.
local function line(time, lineKind)
	entryCount = entryCount + 1
	return { kind = "line", time = time, entry = entryCount, lineKind = lineKind }
end

local HEROIC_STRIKE, FIREBALL, SHOOT, CORRUPTION, GARROTE = 78, 133, 5019, 172, 703

local function cast(time, spellID, target)
	entryCount = entryCount + 1
	return { kind = "cast", time = time, entry = entryCount, stage = "SUCCEEDED", unit = "player", spellID = spellID,
		target = target or "nameplate1" }
end

-- Pushes the records through a new Pairing, ends every hold, and returns the
-- Log Line entry that each Hit got, by the Hit's entry (false for none).
-- schoolOf, which is optional, gives the known school of a spell's hits, and
-- class the player's class.
local function pair(records, schoolOf, class)
	local decided = {}
	local pairing = Pairing.New({
		onDecision = function(decidedHit, decidedLine)
			assert(decided[decidedHit.entry] == nil, "a Hit was decided twice")
			decided[decidedHit.entry] = decidedLine and decidedLine.entry or false
		end,
		schoolOf = schoolOf,
		class = class,
	})
	for _, record in ipairs(records) do
		pairing.Push(record)
	end
	pairing.Tick(math.huge)
	return decided
end

describe("Pairing", function()
	before_each(function()
		entryCount = 0
	end)

	it("pairs a Hit with a Log Line in the same frame, in either order", function()
		local first, firstLine = hit(1), line(1)
		local secondLine, second = line(2), hit(2)
		local decided = pair({ first, firstLine, secondLine, second })
		assert.are.equal(firstLine.entry, decided[first.entry])
		assert.are.equal(secondLine.entry, decided[second.entry])
	end)

	it("pairs a Hit with a Log Line up to 0.125 s earlier, for a spell or a wand", function()
		local early, near = line(1), hit(1.12)
		local tooEarly, far = line(3), hit(3.13)
		local decided = pair({ early, near, tooEarly, far })
		assert.are.equal(early.entry, decided[near.entry])
		assert.is_false(decided[far.entry])
	end)

	it("pairs a physical Hit with a Log Line from 0.25 to 1.1 s earlier, for melee", function()
		local records, expected = {}, {}
		for i, case in ipairs({ { 0.2, false }, { 0.3, true }, { 1.05, true }, { 1.15, false } }) do
			local swingLine = line(i * 10)
			local swing = hit(i * 10 + case[1], "nameplate1", 1)
			records[#records + 1], records[#records + 2] = swingLine, swing
			expected[swing.entry] = case[2] and swingLine.entry
		end
		local decided = pair(records)
		for entry, want in pairs(expected) do
			assert.are.equal(want, decided[entry])
		end
	end)

	-- A dual-wield Warrior's swing Hits came up to 1.47 s after their swing
	-- event (warrior-offhand, issue #109), and a pet's up to 1.1 s.
	it("waits up to 1.5 s for the player's swing line, and 1.1 s for the pet's", function()
		local playerLine, playerSwing = line(10, "swing"), hit(11.3, "nameplate1", 1)
		local lateLine, lateSwing = line(20, "swing"), hit(21.55, "nameplate1", 1)
		local petLine, petSwing = line(30, "swing"), hit(31.3, "nameplate1", 1)
		petLine.pet = true
		local decided = pair({ playerLine, playerSwing, lateLine, lateSwing, petLine, petSwing })
		assert.are.same({ playerLine.entry, false, false },
			{ decided[playerSwing.entry], decided[lateSwing.entry], decided[petSwing.entry] })
	end)

	it("gives the melee window to physical Hits only, and not to heals, which also report school 1", function()
		local spellLine, spell = line(1), hit(1.5, "nameplate1", 32)
		local healLine, heal = line(3), hit(3.5, "nameplate1", 1, "HEAL")
		local decided = pair({ spellLine, spell, healLine, heal })
		assert.is_false(decided[spell.entry])
		assert.is_false(decided[heal.entry])
	end)

	it("pairs a Hit with a line in its own frame before an older line", function()
		local old, tick, tickLine, swing = line(1), hit(1.5, "nameplate1", 1), line(1.5), hit(1.7, "nameplate1", 1)
		local decided = pair({ old, tick, tickLine, swing })
		assert.are.equal(tickLine.entry, decided[tick.entry])
		assert.are.equal(old.entry, decided[swing.entry])
	end)

	it("pairs a Hit with the oldest line that fits, so a waiting pet line goes first", function()
		local petLine, boltLine = line(1), line(1.57)
		local petSwing, bolt = hit(1.6, "nameplate1", 1), hit(1.62, "nameplate1", 32)
		local decided = pair({ petLine, boltLine, petSwing, bolt })
		assert.are.equal(petLine.entry, decided[petSwing.entry])
		assert.are.equal(boltLine.entry, decided[bolt.entry])
	end)

	it("gives one Log Line to the first of two Hits that fit it", function()
		local first, second, only = hit(1), hit(1, "nameplate2"), line(1)
		local decided = pair({ first, second, only })
		assert.are.equal(only.entry, decided[first.entry])
		assert.is_false(decided[second.entry])
	end)

	it("ignores a killing blow line, which comes with no Hit of its own", function()
		local kill, swing = line(1, "kill"), hit(1.5, "nameplate1", 1)
		local killInFrame, bolt, boltLine = line(3, "kill"), hit(3), line(3, "direct")
		local decided = pair({ kill, swing, killInFrame, bolt, boltLine })
		assert.is_false(decided[swing.entry])
		assert.are.equal(boltLine.entry, decided[bolt.entry])
	end)

	it("gives a damage line only to a wound, a miss line only to an avoid, and a heal line only to a heal", function()
		local resist, tick, tickLine, resistLine = hit(1, "nameplate1", 32, "RESIST"), hit(1), line(1, "tick"),
			line(1, "directMiss")
		local wound, healLine, woundLine = hit(3, "player"), line(3, "heal"), line(3, "tick")
		-- A HoT tick, a DoT's immune tick, and a missed shot each pair with
		-- their own sort of Hit only.
		local bolt, hotLine, heal = hit(5), line(5, "hot"), hit(5, "player", 2, "HEAL")
		local immune, tickMissLine, shot = hit(7, "nameplate1", 32, "IMMUNE"), line(7, "tickMiss"), hit(7.01)
		local missLine, missedShot = line(9, "shotMiss"), hit(9, "nameplate1", 32, "MISS")
		local decided = pair({ resist, tick, tickLine, resistLine, wound, healLine, woundLine,
			bolt, hotLine, heal, shot, tickMissLine, immune, missLine, missedShot })
		assert.are.same({ resistLine.entry, tickLine.entry, woundLine.entry, false, hotLine.entry, false,
			tickMissLine.entry, missLine.entry },
			{ decided[resist.entry], decided[tick.entry], decided[wound.entry], decided[bolt.entry],
				decided[heal.entry], decided[shot.entry], decided[immune.entry], decided[missedShot.entry] })
	end)

	it("gives the melee window only to a melee line, and a melee line only to a physical Hit", function()
		local spellLine, physicalSpell = line(1, "direct"), hit(1.5, "nameplate1", 1)
		local swingLine, swingInFrame, tick = line(3, "swing"), hit(3, "nameplate1", 32), hit(3.5, "nameplate1", 1)
		local dodgeLine, dodge = line(5, "swingMiss"), hit(5.5, "nameplate1", 1, "DODGE")
		local decided = pair({ spellLine, physicalSpell, swingLine, swingInFrame, tick, dodgeLine, dodge })
		assert.are.same({ false, false, swingLine.entry, dodgeLine.entry },
			{ decided[physicalSpell.entry], decided[swingInFrame.entry], decided[tick.entry], decided[dodge.entry] })
	end)

	it("leaves a melee line in a mob's swing frame for your or your pet's swing one Swing Delay later", function()
		-- The player and the pet never swing at themselves.
		local petSwingLine, onPet, petSwing = line(1, "swing"), hit(1, "pet", 1), hit(1.567, "nameplate1", 1)
		local swingLine, onPlayer, swing = line(3, "swing"), hit(3, "player", 1), hit(3.368, "nameplate1", 1)
		local decided = pair({ petSwingLine, onPet, petSwing, swingLine, onPlayer, swing })
		assert.are.same({ false, petSwingLine.entry, false, swingLine.entry },
			{ decided[onPet.entry], decided[petSwing.entry], decided[onPlayer.entry], decided[swing.entry] })
	end)

	it("gives a held Hit only a late Log Line whose kind suits it", function()
		local resist, tickLine, missLine = hit(1, "nameplate1", 32, "RESIST"), line(1.05, "tick"), line(1.1, "directMiss")
		local decided = pair({ resist, tickLine, missLine })
		assert.are.equal(missLine.entry, decided[resist.entry])
	end)

	it("ignores a line in a colour that is never yours, such as a party member's or an uncoloured event's", function()
		local party, bolt = line(1, "other"), hit(1)
		local early, swing = line(3, "other"), hit(3.5, "nameplate1", 1)
		local decided = pair({ party, bolt, early, swing })
		assert.are.same({ false, false }, { decided[bolt.entry], decided[swing.entry] })
	end)

	it("pairs a line of unknown kind with any Hit, as under a Log Filter not yet fixed", function()
		local unknown, swing = line(1), hit(1.5, "nameplate1", 1)
		local other, resist = line(3), hit(3, "nameplate1", 32, "RESIST")
		local decided = pair({ unknown, swing, other, resist })
		assert.are.same({ unknown.entry, other.entry }, { decided[swing.entry], decided[resist.entry] })
	end)

	it("holds a Hit up to 0.15 s for a late Log Line", function()
		local held, late = hit(1), line(1.14)
		local missed, tooLate = hit(3), line(3.16)
		local decided = pair({ held, late, missed, tooLate })
		assert.are.equal(late.entry, decided[held.entry])
		assert.is_false(decided[missed.entry])
	end)

	it("lets a newer Hit take its early Log Line, though a held Hit's hold ended first", function()
		local held, early, newer = hit(3), line(3.1), hit(3.19)
		assert.are.same({ false, early.entry }, (function()
			local decided = pair({ held, early, newer })
			return { decided[held.entry], decided[newer.entry] }
		end)())

		-- The same with a tick between the end of the hold and the newer Hit.
		local decided = {}
		local pairing = Pairing.New({
			onDecision = function(decidedHit, decidedLine)
				decided[decidedHit.entry] = decidedLine and decidedLine.entry or false
			end,
		})
		local heldAgain, earlyAgain, newerAgain = hit(5), line(5.1), hit(5.19)
		pairing.Push(heldAgain)
		pairing.Push(earlyAgain)
		pairing.Tick(5.16)
		pairing.Push(newerAgain)
		pairing.Tick(math.huge)
		assert.are.same({ false, earlyAgain.entry }, { decided[heldAgain.entry], decided[newerAgain.entry] })
	end)

	it("gives a held Hit the oldest late Log Line, and the first held Hit goes first", function()
		local held, first, second = hit(1), line(1.02), line(1.1)
		assert.are.equal(first.entry, pair({ held, first, second })[held.entry])

		local one, two, only = hit(3), hit(3.01, "nameplate2"), line(3.1)
		local decided = pair({ one, two, only })
		assert.are.same({ only.entry, false }, { decided[one.entry], decided[two.entry] })
	end)

	it("tells how it paired each Hit, so the renderer can give melee its own animation", function()
		local how = {}
		local pairing = Pairing.New({
			onDecision = function(decidedHit, _, decidedHow)
				how[decidedHit.entry] = decidedHow or false
			end,
		})
		local frameHit, short, melee, late, alone = hit(1), hit(3.05), hit(5.5, "nameplate1", 1), hit(7), hit(9)
		for _, record in ipairs({ frameHit, line(1), line(3), short, line(5), melee, late, line(7.1), alone }) do
			pairing.Push(record)
		end
		pairing.Tick(math.huge)
		assert.are.same({ "frame", "short", "melee", "late", false },
			{ how[frameHit.entry], how[short.entry], how[melee.entry], how[late.entry], how[alone.entry] })
	end)

	it("gives no Log Line to an enemy's heal, so your Hit keeps its line", function()
		local heal, tick, tickLine = hit(1, "nameplate2", 2, "HEAL"), hit(1), line(1)
		local early, laterHeal, bolt = line(3), hit(3.02, "nameplate2", 2, "HEAL"), hit(3.05)
		local sameFrameHeal, lastBolt = hit(5, "nameplate2", 2, "HEAL"), hit(5.05)
		local lastLine = line(5)
		local drain, drainHeal, drainLine, drainHealLine = hit(7), hit(7, "player", 32, "HEAL"), line(7), line(7)
		local decided = pair({ heal, tick, tickLine, early, laterHeal, bolt, lastLine, sameFrameHeal, lastBolt,
			hit(7, "nameplate2", 2, "HEAL"), drain, drainHeal, drainLine, drainHealLine })
		assert.are.same({ false, tickLine.entry, false, early.entry, false, lastLine.entry, drainHealLine.entry },
			{ decided[heal.entry], decided[tick.entry], decided[laterHeal.entry], decided[bolt.entry],
				decided[sameFrameHeal.entry], decided[lastBolt.entry], decided[drainHeal.entry] })
	end)

	it("decides no Hit twice when onDecision errors, as the renderer can", function()
		local calls, failed = {}, false
		local pairing = Pairing.New({
			onDecision = function(decidedHit, decidedLine)
				calls[#calls + 1] = decidedHit.entry .. ":" .. tostring(decidedLine and decidedLine.entry)
				if not failed then
					failed = true
					error("renderer failed")
				end
			end,
		})
		local first, second, firstLine, secondLine = hit(1), hit(1), line(1), line(1)
		for _, record in ipairs({ first, second, firstLine, secondLine }) do
			pairing.Push(record)
		end
		assert.has_error(function()
			pairing.Tick(2)
		end)
		pairing.Tick(3)
		pairing.Tick(math.huge)
		assert.are.same({ first.entry .. ":" .. firstLine.entry }, calls)
	end)

	it("lets a later Hit take its own early Log Line before a held Hit can", function()
		local theirs, early, mine = hit(1), line(1.05), hit(1.08)
		local decided = pair({ theirs, early, mine })
		assert.are.equal(early.entry, decided[mine.entry])
		assert.is_false(decided[theirs.entry])
	end)

	it("decides a held Hit on a tick after the hold, with no later event", function()
		local decided = {}
		local pairing = Pairing.New({
			onDecision = function(decidedHit, decidedLine)
				decided[decidedHit.entry] = decidedLine or false
			end,
		})
		local alone = hit(1)
		pairing.Push(alone)
		pairing.Tick(1.1)
		assert.is_nil(decided[alone.entry])
		pairing.Tick(1.2)
		assert.is_false(decided[alone.entry])
	end)

	describe("Hits on you and your pet", function()
		it("take a Log Line in their own frame for a heal or for damage, as from Drain Life or Health Funnel", function()
			local heal, healLine = hit(1, "player", 1, "HEAL"), line(1)
			local funnel, funnelLine = hit(2, "player", 32, "WOUND"), line(2)
			local decided = pair({ heal, healLine, funnel, funnelLine })
			assert.are.equal(healLine.entry, decided[heal.entry])
			assert.are.equal(funnelLine.entry, decided[funnel.entry])
		end)

		it("never take a waiting or a late Log Line, so a mob's attack cannot take your line", function()
			local swingLine, onYou, onPet = line(1), hit(1.05, "player", 1), hit(1.5, "pet", 1)
			local boltLine, late = line(3), hit(2.9, "pet", 32)
			local decided = pair({ swingLine, onYou, onPet, late, boltLine })
			assert.is_false(decided[onYou.entry])
			assert.is_false(decided[onPet.entry])
			assert.is_false(decided[late.entry])
		end)

		it("never take a line for a miss, so a mob's miss on your pet leaves your spell line", function()
			local boltLine, miss, bolt = line(1), hit(1, "pet", 1, "MISS", 0), hit(1.017)
			local decided = pair({ boltLine, miss, bolt })
			assert.is_false(decided[miss.entry])
			assert.are.equal(boltLine.entry, decided[bolt.entry])
		end)

		it("take a frame's Log Lines only after the enemy Hits in that frame", function()
			local onYou, tick, only = hit(1, "player", 1), hit(1), line(1)
			local decided = pair({ onYou, tick, only })
			assert.are.equal(only.entry, decided[tick.entry])
			assert.is_false(decided[onYou.entry])
		end)

		-- warlock-sm-armory and warlock-zf: each Hellfire tick burns you with a
		-- tick line in the frame of its direct lines, and an enemy Hit took it.
		it("take the tick line of a channel that burns you before the enemy Hits in its frame", function()
			local FIRE, HELLFIRE = 4, 1949
			local onYou, tickLine, directLine, onMob = hit(1, "player", FIRE), line(1, "tick"), line(1, "direct"),
				hit(1, "nameplate1", FIRE)
			local decided = pair({ cast(0, HELLFIRE), onYou, tickLine, directLine, onMob })
			assert.are.same({ tickLine.entry, directLine.entry }, { decided[onYou.entry], decided[onMob.entry] })
		end)

		it("leave a tick line to the enemy Hits for a Hit on you off the burning channel's ticks", function()
			local FIRE, SHADOW, HELLFIRE = 4, 32, 1949
			local onYou, tickLine, corruption = hit(2.5, "player", FIRE), line(2.5, "tick"), hit(2.5, "nameplate1", SHADOW)
			local decided = pair({ cast(0, CORRUPTION), cast(1, HELLFIRE), onYou, tickLine, corruption })
			assert.are.same({ false, tickLine.entry }, { decided[onYou.entry], decided[corruption.entry] })
		end)

		-- The old channel's stop can come just after the recast's cast.
		it("keep the burn's tick line for a recast whose cast came before the old channel's stop", function()
			local FIRE, HELLFIRE = 4, 1949
			local stop = cast(5, HELLFIRE)
			stop.stage = "CHANNEL_STOP"
			local onYou, tickLine, directLine, onMob = hit(6, "player", FIRE), line(6, "tick"), line(6, "direct"),
				hit(6, "nameplate1", FIRE)
			local decided = pair({ cast(0, HELLFIRE), cast(5, HELLFIRE), stop, onYou, tickLine, directLine, onMob })
			assert.are.same({ tickLine.entry, directLine.entry }, { decided[onYou.entry], decided[onMob.entry] })
		end)
	end)

	describe("in the frame of a Next-Swing Ability", function()
		local function records(spellID)
			local strike = cast(1, spellID)
			local empty = hit(1, "nameplate1", 1, "WOUND", "<secret>")
			local direct = line(1, "direct")
			local real = hit(1, "nameplate1", 1, "WOUND", "<secret>")
			return { strike, empty, direct, real }, empty, direct, real
		end

		it("gives the Log Line to the real Hit, not to the Empty Report before it", function()
			local all, empty, direct, real = records(HEROIC_STRIKE)
			local decided = pair(all)
			assert.is_false(decided[empty.entry])
			assert.are.equal(direct.entry, decided[real.entry])
		end)

		local function physical()
			return hit(1, "nameplate1", 1, "WOUND", "<secret>")
		end

		it("keeps a physical tick on another unit, and that unit's later Hit", function()
			local rend = hit(1, "nameplate2", 1, "WOUND", "<secret>")
			local tick = line(1, "tick")
			local strike = cast(1, HEROIC_STRIKE)
			local empty = physical()
			local direct = line(1, "direct")
			local real = physical()
			local party = hit(1, "nameplate2", 1, "WOUND", "<secret>")
			local decided = pair({ rend, tick, strike, empty, direct, real, party })
			assert.are.equal(tick.entry, decided[rend.entry])
			assert.is_false(decided[empty.entry])
			assert.are.equal(direct.entry, decided[real.entry])
		end)

		it("keeps a physical tick that comes before the cast on the same unit", function()
			local rend = physical()
			local tick = line(1, "tick")
			local strike = cast(1, HEROIC_STRIKE)
			local empty = physical()
			local direct = line(1, "direct")
			local real = physical()
			local decided = pair({ rend, tick, strike, empty, direct, real })
			assert.are.equal(tick.entry, decided[rend.entry])
			assert.is_false(decided[empty.entry])
			assert.are.equal(direct.entry, decided[real.entry])
		end)
	end)

	it("gives a shot line to a Hit on the shot's target up to 0.283 s after it", function()
		local shoot, shot, wand = cast(0, SHOOT), line(1, "shot"), hit(1.283, "nameplate1", 64)
		local decided = pair({ shoot, shot, wand })
		assert.are.equal(shot.entry, decided[wand.entry])
	end)

	it("gives a shot line past the short window to no Hit on another unit", function()
		local shoot, shot = cast(0, SHOOT), line(1, "shot")
		local other, wand = hit(1.2, "nameplate2", 1), hit(1.3, "nameplate1", 1)
		local decided = pair({ shoot, shot, other, wand })
		assert.is_false(decided[other.entry])
		assert.are.equal(shot.entry, decided[wand.entry])
	end)

	it("gives a shot line past the short window to no Hit when no shot's target is known", function()
		local shot, wand = line(1, "shot"), hit(1.2, "nameplate1", 64)
		local decided = pair({ shot, wand })
		assert.is_false(decided[wand.entry])
	end)

	it("keeps a shot line for the wand's Hit, not for a Hit that waited before the line", function()
		local shoot = cast(0, SHOOT)
		local other, shot, wand = hit(1, "nameplate2", 64), line(1.05, "shot"), hit(1.25, "nameplate1", 64)
		local decided = pair({ shoot, other, shot, wand })
		assert.is_false(decided[other.entry])
		assert.are.equal(shot.entry, decided[wand.entry])
	end)

	it("gives a Hit in a frame the tick line first, as the shot line can wait for its Hit", function()
		local shoot, shot, tick, tickLine = cast(0, SHOOT), line(1, "shot"), hit(1, "nameplate1", 32), line(1, "tick")
		local wand = hit(1.334, "nameplate1", 64)
		local decided = pair({ shoot, shot, tick, tickLine, wand })
		assert.are.equal(tickLine.entry, decided[tick.entry])
		assert.are.equal(shot.entry, decided[wand.entry])
	end)

	describe("the school check", function()
		local FIRE, NATURE, ARCANE, FROST, SHADOW = 4, 8, 64, 16, 32

		local function wandOf(school)
			return function(spellID)
				return spellID == SHOOT and school or nil
			end
		end

		it("gives a tick line to the Hit with an active DoT's school before another Hit in its frame", function()
			local corruption, fire, tick, tickLine = cast(0, CORRUPTION), hit(5, "nameplate1", FIRE), hit(5), line(5, "tick")
			local decided = pair({ corruption, fire, tick, tickLine })
			assert.are.same({ false, tickLine.entry }, { decided[fire.entry], decided[tick.entry] })
		end)

		it("gives a tick line to a Hit of another school when no Hit of the right school comes", function()
			local corruption, fire, tickLine = cast(0, CORRUPTION), hit(5, "nameplate1", FIRE), line(5, "tick")
			local decided = pair({ corruption, fire, tickLine })
			assert.are.equal(tickLine.entry, decided[fire.entry])
		end)

		-- Deadly Poison ticks with no cast, so only Garrote's school is known.
		it("gives a tick line to a Hit of another school at once, when no Hit of its frame has the right school", function()
			local garrote, poison, tickLine = cast(0, GARROTE), hit(3, "nameplate1", NATURE), line(3, "tick")
			local swing = hit(3.05, "nameplate1", 1)
			local decided = pair({ garrote, poison, tickLine, swing })
			assert.are.same({ tickLine.entry, false }, { decided[poison.entry], decided[swing.entry] })
		end)

		it("leaves a tick line to the first Hit when the frame also has a direct line it suits", function()
			local garrote, poison, strike = cast(0, GARROTE), hit(3, "nameplate1", NATURE), hit(3, "nameplate1", 1)
			local tickLine, directLine = line(3, "tick"), line(3, "direct")
			local decided = pair({ garrote, poison, strike, tickLine, directLine })
			assert.are.same({ tickLine.entry, directLine.entry }, { decided[poison.entry], decided[strike.entry] })
		end)

		it("gives a shot line to the Hit with the wand's school before an earlier Hit", function()
			local shoot, shot = cast(0, SHOOT), line(1, "shot")
			local swing, wand = hit(1.1, "nameplate1", 1), hit(1.25, "nameplate1", ARCANE)
			local decided = pair({ shoot, shot, swing, wand }, wandOf(ARCANE))
			assert.are.same({ false, shot.entry }, { decided[swing.entry], decided[wand.entry] })
		end)

		it("still gives a shot line to a new wand's Hit, so its school can be learned again", function()
			local shoot, shot, wand = cast(0, SHOOT), line(1, "shot"), hit(1.25, "nameplate1", ARCANE)
			local decided = pair({ shoot, shot, wand }, wandOf(FROST))
			assert.are.equal(shot.entry, decided[wand.entry])
		end)

		-- The Hits of a frame on a mob, each on the plate life given.
		local function hitOn(time, life, school)
			local onLife = hit(time, "nameplate1", school)
			onLife.life = life
			return onLife
		end

		local SHADOW_BOLT, BITE, LASH_OF_PAIN = 686, 17257, 7814

		-- Mimiche28's Hunter Trace (CurseForge, 2026-11-23): a group mate's
		-- Drain Life tick came first in the frame of the pet's Bite.
		it("gives a direct line to the Hit with the school of the pet's cast before another Hit in its frame", function()
			local mob = {}
			local drain, bite = hitOn(5, mob, SHADOW), cast(5, BITE)
			bite.unit, bite.target = "pet", nil
			local direct, real = line(5, "direct"), hitOn(5, mob, 1)
			local decided = pair({ drain, bite, direct, real })
			assert.are.same({ false, direct.entry }, { decided[drain.entry], decided[real.entry] })
		end)

		-- warlock-zf hit 37310: a group mate's Holy Hit came first in a frame
		-- with Hellfire's direct line and a Corruption tick line. It left the
		-- direct line to Hellfire's Hit, then took the tick line, as it suited
		-- a direct line of its frame.
		it("gives a tick line to the Hit of its school when the other Hit leaves its frame's direct line", function()
			local HOLY, HELLFIRE, mob = 2, 1949, {}
			local holy, direct, fire = hitOn(5, mob, HOLY), line(5, "direct"), hitOn(5, mob, FIRE)
			local tickLine, shadow = line(5, "tick"), hitOn(5, mob, SHADOW)
			local decided = pair({ cast(0, CORRUPTION), cast(1, HELLFIRE), holy, direct, fire, tickLine, shadow })
			assert.are.same({ false, direct.entry, tickLine.entry },
				{ decided[holy.entry], decided[fire.entry], decided[shadow.entry] })
		end)

		it("gives an area channel's school no direct line after the channel stopped", function()
			local HELLFIRE, mob = 1949, {}
			local stop = cast(3, HELLFIRE)
			stop.stage = "CHANNEL_STOP"
			local fire, direct, bolt = hitOn(5, mob, FIRE), line(5, "direct"), hitOn(5, mob, SHADOW)
			local decided = pair({ cast(0, HELLFIRE), stop, cast(4, SHADOW_BOLT), fire, direct, bolt })
			assert.are.same({ false, direct.entry }, { decided[fire.entry], decided[bolt.entry] })
		end)

		it("gives no direct line to a Hit for a cast whose own Hit took one", function()
			local mob = {}
			local bite = cast(5, BITE)
			bite.unit, bite.target = "pet", nil
			local biteLine, biteHit = line(5.1, "direct"), hitOn(5.1, mob, 1)
			local direct, fire, rival = line(5.8, "direct"), hitOn(5.8, mob, FIRE), hitOn(5.8, mob, 1)
			local decided = pair({ bite, biteLine, biteHit, direct, fire, rival })
			assert.are.same({ biteLine.entry, direct.entry, false },
				{ decided[biteHit.entry], decided[fire.entry], decided[rival.entry] })
		end)

		-- warlock-zf: a group mate's Holy Hit came first in the frame of a Brand
		-- Proc, whose line came just after the pet's landed swing line.
		local function brandFrame(class)
			local swing = line(5, "swing")
			swing.pet = true
			local holy, direct, brand = hit(5.03, "nameplate2", 2), line(5.03, "direct"), hit(5.03, "nameplate1", SHADOW)
			local decided = pair({ swing, holy, direct, brand }, nil, class)
			return { decided[holy.entry], decided[brand.entry] }, direct.entry
		end

		it("gives a Warlock's direct line just after the pet's landed swing line to a Shadow Hit", function()
			local decided, direct = brandFrame("WARLOCK")
			assert.are.same({ false, direct }, decided)
		end)

		-- No Trace has a Paladin player in a group, so this frame is built after
		-- the Brand Proc's: a group mate's Fire Hit comes first in the frame of
		-- a Seal Proc, whose line comes just after the player's landed swing
		-- line. casts are the player's casts before it.
		local SEAL_OF_RIGHTEOUSNESS = 21084
		local function sealProcFrame(class, casts)
			local swing = line(5, "swing")
			local rival, direct, proc = hit(5.03, "nameplate2", FIRE), line(5.03, "direct"), hit(5.03, "nameplate1", 2)
			local records = casts
			for _, record in ipairs({ swing, rival, direct, proc }) do
				records[#records + 1] = record
			end
			local decided = pair(records, nil, class)
			return { decided[rival.entry], decided[proc.entry] }, direct.entry
		end

		it("gives a Paladin's direct line just after their landed swing line to a Holy Hit, with a Seal that procs", function()
			local decided, direct = sealProcFrame("PALADIN", { cast(1, SEAL_OF_RIGHTEOUSNESS) })
			assert.are.same({ false, direct }, decided)
		end)

		-- The pet's cast of Lash of Pain, which can make a Brand Proc on its
		-- Hit's mob.
		local function lashCast(time)
			local lash = cast(time, LASH_OF_PAIN)
			lash.unit, lash.target = "pet", nil
			return lash
		end

		it("gives a Warlock's direct line just after the pet's spell Hit to a Shadow Hit on its mob", function()
			local mob, other = {}, {}
			local lashLine, lashHit = line(5.1, "direct"), hitOn(5.1, mob, SHADOW)
			local rival, direct, brand = hitOn(5.12, other, SHADOW), line(5.12, "direct"), hitOn(5.12, mob, SHADOW)
			local decided = pair({ lashCast(5), lashLine, lashHit, rival, direct, brand }, nil, "WARLOCK")
			assert.are.same({ lashLine.entry, false, direct.entry },
				{ decided[lashHit.entry], decided[rival.entry], decided[brand.entry] })
		end)

		-- After a Hit that the player's cast fits too, a Brand Proc is not sure,
		-- so a group mate's Shadow Hit gets no hint.
		it("gives no Brand hint for the pet's spell Hit that the player's cast fits too", function()
			local mob = {}
			local bolt = cast(5.05, SHADOW_BOLT)
			bolt.targetLife = mob
			local lashLine, lashHit = line(5.1, "direct"), hitOn(5.1, mob, SHADOW)
			local boltLine, boltHit = line(5.11, "direct"), hitOn(5.11, mob, SHADOW)
			local direct, fire, rival = line(5.13, "direct"), hitOn(5.13, mob, FIRE), hitOn(5.13, mob, SHADOW)
			local decided = pair({ lashCast(5), bolt, lashLine, lashHit, boltLine, boltHit, direct, fire, rival }, nil,
				"WARLOCK")
			assert.are.same({ direct.entry, false }, { decided[fire.entry], decided[rival.entry] })
		end)

		-- The lines can come before both Hits, and the Brand Proc's Hit then
		-- uses up the hint.
		it("times a Brand hint from the pet's spell Hit's line", function()
			local mob = {}
			local lashLine, brandLine = line(5, "direct"), line(5.02, "direct")
			local lashHit, brandHit = hitOn(5.05, mob, SHADOW), hitOn(5.05, mob, SHADOW)
			local direct, fire, rival = line(5.08, "direct"), hitOn(5.08, mob, FIRE), hitOn(5.08, mob, SHADOW)
			local decided = pair({ lashCast(4.9), lashLine, brandLine, lashHit, brandHit, direct, fire, rival }, nil,
				"WARLOCK")
			assert.are.same({ lashLine.entry, brandLine.entry, direct.entry, false },
				{ decided[lashHit.entry], decided[brandHit.entry], decided[fire.entry], decided[rival.entry] })
		end)

		-- Codex on PR #106: a group mate's Fire Hit comes first in a frame with a
		-- Brand Proc and a Corruption tick, each Hit after its own line. Only the
		-- Brand hint keeps the rival from the tick line (see PROC_HINTS).
		it("keeps a Corruption tick line from a group mate's Hit first in a Brand Proc's frame", function()
			local mob, other = {}, {}
			local lashLine, lashHit = line(5.1, "direct"), hitOn(5.1, mob, SHADOW)
			local rival, direct, brand = hitOn(5.12, other, FIRE), line(5.12, "direct"), hitOn(5.12, mob, SHADOW)
			local tickLine, tick = line(5.12, "tick"), hitOn(5.12, mob, SHADOW)
			local decided = pair({ cast(0, CORRUPTION), lashCast(5), lashLine, lashHit, rival, direct, brand, tickLine, tick },
				nil, "WARLOCK")
			assert.are.same({ false, direct.entry, tickLine.entry },
				{ decided[rival.entry], decided[brand.entry], decided[tick.entry] })
		end)

		-- The player's Hit is the first after its direct line, so a Hit of a
		-- cast still in flight on another mob, later in the frame, does not take
		-- the line from the Brand Proc's Hit.
		it("gives a direct line to the Hit just after it before a later Hit of a cast still in flight", function()
			local mob, other = {}, {}
			local bolt = cast(5.05, SHADOW_BOLT)
			bolt.targetLife = other
			local lashLine, lashHit = line(5.1, "direct"), hitOn(5.1, mob, SHADOW)
			local direct, brand, rival = line(5.12, "direct"), hitOn(5.12, mob, SHADOW), hitOn(5.12, other, SHADOW)
			local decided = pair({ lashCast(5), bolt, lashLine, lashHit, direct, brand, rival }, nil, "WARLOCK")
			assert.are.same({ direct.entry, false }, { decided[brand.entry], decided[rival.entry] })
		end)

		it("gives a Shadow Bolt's line to its Hit before a Hit on another mob just after the pet's swing line", function()
			local mob, other = {}, {}
			local bolt = cast(4.8, SHADOW_BOLT)
			bolt.targetLife = mob
			local swing = line(5, "swing")
			swing.pet = true
			local rival, direct, real = hitOn(5.03, other, SHADOW), line(5.03, "direct"), hitOn(5.03, mob, SHADOW)
			local nextLine, fire, rivalOnMob = line(5.5, "direct"), hitOn(5.5, mob, FIRE), hitOn(5.5, mob, SHADOW)
			local decided = pair({ bolt, swing, rival, direct, real, nextLine, fire, rivalOnMob }, nil, "WARLOCK")
			assert.are.same({ false, direct.entry, nextLine.entry, false },
				{ decided[rival.entry], decided[real.entry], decided[fire.entry], decided[rivalOnMob.entry] })
		end)

		it("gives a direct line to the Hit of the player's cast only on the cast's target", function()
			local mob, other = {}, {}
			local bolt = cast(4, SHADOW_BOLT)
			bolt.targetLife = mob
			local rival, direct, real = hitOn(5, other, SHADOW), line(5, "direct"), hitOn(5, mob, SHADOW)
			local decided = pair({ bolt, rival, direct, real })
			assert.are.same({ false, direct.entry }, { decided[rival.entry], decided[real.entry] })
		end)

		-- In a frame, the player's Hit comes after its own direct or shield line
		-- (392 of 392 direct and 18 of 18 shield lines over the Traces), so a
		-- Hit before the line that suits it is another player's.
		for _, lineKind in ipairs({ "direct", "shield" }) do
			it("gives a " .. lineKind .. " line to the Hit after it in its frame, not to one before it", function()
				local rival, frameLine, own = hitOn(5, {}, SHADOW), line(5, lineKind), hitOn(5, {}, SHADOW)
				local decided = pair({ rival, frameLine, own })
				assert.are.same({ false, frameLine.entry }, { decided[rival.entry], decided[own.entry] })
			end)
		end

		it("keeps a direct line on the Hit before it when the only Hit after it is a zero WOUND", function()
			local mob = {}
			local first, direct, zero = hitOn(5, mob, SHADOW), line(5, "direct"), hitOn(5, mob, SHADOW)
			zero.amount = 0
			local decided = pair({ first, direct, zero })
			assert.are.equal(direct.entry, decided[first.entry])
		end)

		it("leaves the Hit after a shield line to that line, not to a tick line before it", function()
			local mob = {}
			local tickLine, fire = line(5, "tick"), hitOn(5, mob, FIRE)
			local shieldLine, shadow = line(5, "shield"), hitOn(5, mob, SHADOW)
			local decided = pair({ cast(0, CORRUPTION), tickLine, fire, shieldLine, shadow })
			assert.are.same({ tickLine.entry, shieldLine.entry }, { decided[fire.entry], decided[shadow.entry] })
		end)

		-- Rupture makes Physical the tick's school; Deadly Poison has no cast.
		it("leaves a tick line to a later Hit when the only Hit of the tick's school is held for its direct line", function()
			local RUPTURE, SINISTER_STRIKE, mob = 1943, 1752, {}
			local frost, strikeLine, strike = hitOn(5, mob, 16), line(5, "direct"), hitOn(5, mob, 1)
			local poison, tickLine = hitOn(5, mob, 8), line(5, "tick")
			local decided = pair({ cast(0, RUPTURE), cast(4.9, SINISTER_STRIKE), frost, strikeLine, strike, poison, tickLine })
			assert.are.same({ false, strikeLine.entry, tickLine.entry },
				{ decided[frost.entry], decided[strike.entry], decided[poison.entry] })
		end)

		-- Immolate makes Fire the tick's school; the first Hit's spell has no cast.
		it("keeps a tick line on the Hit before it when the only free Hit comes after the line", function()
			local IMMOLATE, mob = 348, {}
			local tickHit, tickLine, shieldLine = hitOn(5, mob, SHADOW), line(5, "tick"), line(5, "shield")
			local fire, party = hitOn(5, mob, FIRE), hitOn(5, mob, 1)
			local decided = pair({ cast(0, IMMOLATE), tickHit, tickLine, shieldLine, fire, party })
			assert.are.same({ tickLine.entry, shieldLine.entry, false },
				{ decided[tickHit.entry], decided[fire.entry], decided[party.entry] })
		end)

		-- Rupture makes Physical the tick's school; neither poison has a cast.
		it("keeps a tick line on the Hit before it when the Hit of the tick's school comes after the line", function()
			local RUPTURE, mob = 1943, {}
			local deadly, tickLine, instantLine = hitOn(5, mob, 8), line(5, "tick"), line(5, "direct")
			local instant, party = hitOn(5, mob, 8), hitOn(5, mob, 1)
			local decided = pair({ cast(0, RUPTURE), deadly, tickLine, instantLine, instant, party })
			assert.are.same({ tickLine.entry, instantLine.entry, false },
				{ decided[deadly.entry], decided[instant.entry], decided[party.entry] })
		end)

		-- Rupture makes Physical the tick's school; neither poison has a cast.
		it("gives each tick line to a Hit before it when a later Hit takes the frame's direct line", function()
			local RUPTURE, mob = 1943, {}
			local deadly, rupture = hitOn(5, mob, 8), hitOn(5, mob, 1)
			local deadlyLine, ruptureLine, instantLine = line(5, "tick"), line(5, "tick"), line(5, "direct")
			local instant = hitOn(5, mob, 8)
			local decided = pair({ cast(0, RUPTURE), deadly, rupture, deadlyLine, ruptureLine, instantLine, instant })
			assert.are.same({ deadlyLine.entry, ruptureLine.entry, instantLine.entry },
				{ decided[deadly.entry], decided[rupture.entry], decided[instant.entry] })
		end)

		it("leaves a direct line to a Hit of another school when the Hits of the cast's school are fewer than the lines", function()
			local mob = {}
			local bolt = cast(4, SHADOW_BOLT)
			bolt.targetLife = mob
			local first, holy, second, shadow = line(5, "direct"), hitOn(5, mob, 2), line(5, "direct"), hitOn(5, mob, SHADOW)
			local decided = pair({ bolt, first, holy, second, shadow })
			assert.are.same({ first.entry, second.entry }, { decided[holy.entry], decided[shadow.entry] })
		end)
	end)

	it("gives no direct line to a Hit 0.2 s after it", function()
		local direct, other = line(1, "direct"), hit(1.2, "nameplate1", 64)
		local decided = pair({ direct, other })
		assert.is_false(decided[other.entry])
	end)

	it("gives a melee line to no Hit before its Swing Delay, so another player's Hit cannot take it", function()
		for _, case in ipairs({ { "swing", "WOUND" }, { "swingMiss", "DODGE" } }) do
			local inFrame, sameFrame, real = line(1, case[1]), hit(1, "nameplate1", 1, case[2]), hit(1.37, "nameplate1", 1, case[2])
			local early, soon, realLater = line(3, case[1]), hit(3.05, "nameplate1", 1, case[2]), hit(3.37, "nameplate1", 1, case[2])
			local decided = pair({ inFrame, sameFrame, real, early, soon, realLater })
			assert.are.same({ false, inFrame.entry, false, early.entry },
				{ decided[sameFrame.entry], decided[real.entry], decided[soon.entry], decided[realLater.entry] })
		end
	end)

	it("gives a melee line to its early Hit once the line is over, when no later Hit took it", function()
		local inFrame, sameFrame = line(1, "swing"), hit(1, "nameplate1", 1)
		local early, soon = line(3, "swing"), hit(3.05, "nameplate1", 1)
		local tooLate = line(5, "swing")
		local afterWindow = hit(5.2, "nameplate1", 1)
		local decided = pair({ inFrame, sameFrame, early, soon, tooLate, afterWindow })
		assert.are.same({ inFrame.entry, early.entry, false },
			{ decided[sameFrame.entry], decided[soon.entry], decided[afterWindow.entry] })
	end)

	it("lets one early Hit wait on a melee line, and decides each Hit once", function()
		local swing, first, second = line(1, "swing"), hit(1, "nameplate1", 1), hit(1, "nameplate2", 1)
		local decided = pair({ swing, first, second })
		assert.are.same({ swing.entry, false }, { decided[first.entry], decided[second.entry] })
	end)

	describe("with Swing Delays learned", function()
		-- Clean swings: a swing line every 2 s from start, each with one physical
		-- Hit delay later, the pet's when pet is true.
		local function swings(records, start, delay, count, pet)
			for i = 0, count - 1 do
				local swing = line(start + 2 * i, "swing")
				swing.pet = pet
				records[#records + 1] = swing
				records[#records + 1] = hit(start + 2 * i + delay, "nameplate1", 1)
			end
			return records
		end

		it("gives a melee line to the Hit at its Swing Delay, not to an earlier one off it", function()
			local records = swings({}, 1, 0.6, 6)
			local swing, rival, real = line(20, "swing"), hit(20.3, "nameplate2", 1), hit(20.6, "nameplate1", 1)
			records[#records + 1], records[#records + 2], records[#records + 3] = swing, rival, real
			local decided = pair(records)
			assert.are.same({ false, swing.entry }, { decided[rival.entry], decided[real.entry] })
		end)

		it("gives a melee line to a Hit off its Swing Delay once the line is over, when none at it came", function()
			local records = swings({}, 1, 0.6, 6)
			local swing, offDelay = line(20, "swing"), hit(20.8, "nameplate1", 1)
			records[#records + 1], records[#records + 2] = swing, offDelay
			local decided = pair(records)
			assert.are.equal(swing.entry, decided[offDelay.entry])
		end)

		-- Clean swings 2 s apart from start, one per delay, the pet's when pet
		-- is true.
		local function swingsAt(records, start, delays, pet)
			for i, delay in ipairs(delays) do
				local swing = line(start + 2 * (i - 1), "swing")
				swing.pet = pet
				records[#records + 1] = swing
				records[#records + 1] = hit(start + 2 * (i - 1) + delay, "nameplate1", 1)
			end
			return records
		end

		-- Pushes the records into a new Pairing and returns it with the lines
		-- decided so far, by Hit entry, so a spec can tick it on.
		local function pairingOf(records)
			local decided = {}
			local pairing = Pairing.New({
				onDecision = function(decidedHit, decidedLine)
					decided[decidedHit.entry] = decidedLine and decidedLine.entry or false
				end,
			})
			for _, record in ipairs(records) do
				pairing.Push(record)
			end
			return pairing, decided
		end

		-- A dual-wield Warrior's samples spread from 0.37 to 1.44 s, with only a
		-- pair near 0.4 s (warrior-offhand, issue #109), and Hits off them waited
		-- up to 1.13 s for the line's window to end.
		it("gives a melee line to a Hit in its window at once when the owner has no Swing Delay", function()
			local records = swingsAt({}, 1, { 0.4, 1.0, 0.6, 1.3, 0.8 })
			local swing, swingHit = line(20, "swing"), hit(20.5, "nameplate1", 1)
			records[#records + 1], records[#records + 2] = swing, swingHit
			local pairing, decided = pairingOf(records)
			pairing.Tick(20.51)
			assert.are.equal(swing.entry, decided[swingHit.entry])
		end)

		it("lets a Hit before the owner's only Swing Delay wait on the line only until that delay is over", function()
			local records = swingsAt({}, 1, { 0.6, 1.0, 0.6, 1.3, 0.8 })
			local swing, early = line(20, "swing"), hit(20.3, "nameplate2", 1)
			records[#records + 1], records[#records + 2] = swing, early
			local pairing, decided = pairingOf(records)
			pairing.Tick(20.5)
			local whileDue = decided[early.entry]
			pairing.Tick(20.7)
			assert.are.same({ nil, swing.entry }, { whileDue, decided[early.entry] })
		end)

		-- Codex on PR #111: an older swing miss of the owner teaches its sample
		-- only when its window ends, and that sample can make a later Swing
		-- Delay, so a group mate's Hit past the one learned so far still waits.
		it("keeps a Hit off the Swing Delay waiting while an older swing of the owner can still teach one", function()
			local records = swingsAt({}, 1, { 0.6, 0.6, 1.0, 1.3, 0.85 })
			local miss, dodge = line(19.2, "swingMiss"), hit(20.05, "nameplate1", 1, "DODGE")
			local swing, rival, real = line(20, "swing"), hit(20.65, "nameplate2", 1), hit(20.85, "nameplate1", 1)
			for _, record in ipairs({ miss, swing, dodge, rival, real }) do
				records[#records + 1] = record
			end
			local decided = pair(records)
			assert.are.same({ false, swing.entry }, { decided[rival.entry], decided[real.entry] })
		end)

		-- Codex on PR #111: a player line whose owner has no Swing Delay must
		-- not take the pet's Hit at the pet's delay, or the player's own Hit
		-- loses its line too.
		it("gives the pet's line its Hit at the pet's Swing Delay, though an older player line has none", function()
			local records = swingsAt(swingsAt({}, 1, { 0.4, 1.0, 0.6, 1.3, 0.8 }), 11, { 0.7, 0.7, 0.7, 0.7 }, true)
			local playerLine, petLine = line(30, "swing"), line(30.2, "swing")
			petLine.pet = true
			local petHit, playerHit = hit(30.9, "nameplate1", 1), hit(31.32, "nameplate1", 1)
			for _, record in ipairs({ playerLine, petLine, petHit, playerHit }) do
				records[#records + 1] = record
			end
			local pairing, decided = pairingOf(records)
			pairing.Tick(math.huge)
			assert.are.same({ petLine.entry, playerLine.entry }, { decided[petHit.entry], decided[playerHit.entry] })
		end)

		it("gives a melee line to no Hit off its settled Swing Delay when a Nameplate hid in the line's window", function()
			-- The swing's target died before its Hit could come, so the Hit in
			-- the window is another player's (warlock-rfk).
			local records = swings({}, 1, 0.6, 6)
			local swing, rival = line(20, "swing"), hit(20.8, "nameplate2", 1)
			entryCount = entryCount + 1
			local hide = { kind = "hide", time = 20.4, entry = entryCount }
			records[#records + 1], records[#records + 2], records[#records + 3] = swing, hide, rival
			local decided = pair(records)
			assert.is_false(decided[rival.entry])
		end)

		it("still gives a melee line to a Hit off its Swing Delay after a hide while the delay is not settled", function()
			-- The latest swings came at two delays, as after a weapon change.
			local records = swings(swings({}, 1, 0.6, 4), 9, 0.9, 2)
			local swing, offDelay = line(20, "swing"), hit(20.4, "nameplate1", 1)
			entryCount = entryCount + 1
			local hide = { kind = "hide", time = 20.5, entry = entryCount }
			records[#records + 1], records[#records + 2], records[#records + 3] = swing, offDelay, hide
			local decided = pair(records)
			assert.are.equal(swing.entry, decided[offDelay.entry])
		end)

		-- Codex on PR #110: a hide after the swing's Hit was due does not explain
		-- a missing Hit, and the player's longer wait must not count one.
		it("still gives a player's melee line to its off-delay Hit when a Nameplate hides after the pet's window", function()
			local records = swings({}, 1, 0.6, 6)
			local swing, offDelay = line(20, "swing"), hit(20.8, "nameplate1", 1)
			entryCount = entryCount + 1
			local hide = { kind = "hide", time = 21.2, entry = entryCount }
			records[#records + 1], records[#records + 2], records[#records + 3] = swing, offDelay, hide
			local decided = pair(records)
			assert.are.equal(swing.entry, decided[offDelay.entry])
		end)

		-- Codex on PR #110: an older player line, which waits longer, must not
		-- hold back the end of a younger pet line's window, or the pet's next
		-- swing pairs before its fourth Swing Delay is learned.
		it("learns a pet swing's delay when its window ends, though an older player line still waits", function()
			local records = swings({}, 1, 0.7, 3, true)
			local miss = line(20, "swingMiss")
			local petLine, petHit = line(20.02, "swing"), hit(20.72, "nameplate1", 1)
			petLine.pet = true
			local nextLine, rival, real = line(21.15, "swing"), hit(21.45, "nameplate2", 1), hit(21.85, "nameplate1", 1)
			nextLine.pet = true
			for _, record in ipairs({ miss, petLine, petHit, nextLine, rival, real }) do
				records[#records + 1] = record
			end
			local decided = pair(records)
			assert.are.same({ false, nextLine.entry }, { decided[rival.entry], decided[real.entry] })
		end)

		it("learns no Swing Delay from a Hit that took another Log Line", function()
			-- Four swings whose Hit never came, each with a physical spell's Hit
			-- and line 0.8 s later, in the swing's window.
			local records = {}
			for i = 0, 3 do
				records[#records + 1] = line(1 + 2 * i, "swing")
				records[#records + 1] = line(1.8 + 2 * i, "direct")
				records[#records + 1] = hit(1.8 + 2 * i, "nameplate1", 1)
			end
			local swing, real, rival = line(20, "swing"), hit(20.6, "nameplate1", 1), hit(20.8, "nameplate2", 1)
			records[#records + 1], records[#records + 2], records[#records + 3] = swing, real, rival
			local decided = pair(records)
			assert.are.same({ swing.entry, false }, { decided[real.entry], decided[rival.entry] })
		end)

		it("gives a swing line its Hit off the Swing Delay before a Weapon Proc's line can take it", function()
			local records = swings({}, 1, 0.6, 6)
			entryCount = entryCount + 1
			records[#records + 1] = { kind = "swing", time = 20, entry = entryCount, swingType = 0 }
			local swingLine = line(20, "swing")
			local first, second = line(20.101, "direct"), line(20.101, "direct")
			local hits = { hit(20.244, nil, 1), hit(20.852, nil, 1), hit(21.506, nil, 1) }
			for _, record in ipairs({ swingLine, first, second, hits[1], hits[2], hits[3] }) do
				records[#records + 1] = record
			end
			local decided = pair(records)
			assert.are.same({ first.entry, swingLine.entry, second.entry },
				{ decided[hits[1].entry], decided[hits[2].entry], decided[hits[3].entry] })
		end)

		it("learns the pet's Swing Delay apart from the player's", function()
			local records = swings(swings({}, 1, 0.4, 6), 20, 0.9, 6, true)
			local swing, rival, real = line(40, "swing"), hit(40.4, "nameplate2", 1), hit(40.9, "nameplate1", 1)
			swing.pet = true
			records[#records + 1], records[#records + 2], records[#records + 3] = swing, rival, real
			local decided = pair(records)
			assert.are.same({ false, swing.entry }, { decided[rival.entry], decided[real.entry] })
		end)
	end)

	it("gives no late melee line to a Hit, as a melee line comes before its Hit", function()
		local other, swing, real = hit(1, "nameplate2", 1), line(1.1, "swing"), hit(1.6, "nameplate1", 1)
		local decided = pair({ other, swing, real })
		assert.is_false(decided[other.entry])
		assert.are.equal(swing.entry, decided[real.entry])
	end)

	it("still gives a late direct line to a Hit", function()
		local spell, direct = hit(1, "nameplate1", 32), line(1.1, "direct")
		local decided = pair({ spell, direct })
		assert.are.equal(direct.entry, decided[spell.entry])
	end)

	it("gives no Log Line to a WOUND of 0, so a waiting pet line stays for the pet's Hit", function()
		local petLine, zero, petSwing = line(1), hit(1.4, "nameplate1", 1, "WOUND", 0), hit(1.98, "nameplate1", 1)
		local decided = pair({ petLine, zero, petSwing })
		assert.is_false(decided[zero.entry])
		assert.are.equal(petLine.entry, decided[petSwing.entry])
	end)

	it("gives no Log Line to a WOUND of 0 that comes first in a frame, so the frame's real Hit keeps it", function()
		local zero, tick, tickLine = hit(1, "nameplate1", 32, "WOUND", 0), hit(1), line(1)
		local decided = pair({ zero, tick, tickLine })
		assert.is_false(decided[zero.entry])
		assert.are.equal(tickLine.entry, decided[tick.entry])
	end)

	it("does not hold a WOUND of 0 for a late Log Line", function()
		local zero, later = hit(1, "nameplate1", 32, "WOUND", 0), line(1.1)
		assert.is_false(pair({ zero, later })[zero.entry])
	end)

	it("can still pair a WOUND whose amount is secret", function()
		local tickLine, tick = line(1), hit(1, "nameplate1", 32, "WOUND", "<secret>")
		assert.are.equal(tickLine.entry, pair({ tickLine, tick })[tick.entry])
	end)

	describe("a Weapon Proc", function()
		local PHYSICAL, FIRE, MELEE, RANGED, STORMSTRIKE = 1, 4, 0, 2, 17364

		local function swing(time, swingType)
			entryCount = entryCount + 1
			return { kind = "swing", time = time, entry = entryCount, swingType = swingType or MELEE }
		end

		it("pairs every Hit of a proc whose lines came with the swing's", function()
			local swingLine = line(1, "swing")
			local first, second = line(1.101, "direct"), line(1.101, "direct")
			local hits = { hit(1.244, nil, PHYSICAL), hit(1.852, nil, PHYSICAL), hit(2.506, nil, PHYSICAL) }
			local decided = pair({ swing(1), swingLine, first, second, hits[1], hits[2], hits[3] })
			assert.are.equal(first.entry, decided[hits[1].entry])
			assert.are.equal(swingLine.entry, decided[hits[2].entry])
			assert.are.equal(second.entry, decided[hits[3].entry])
		end)

		it("pairs a proc's Hit after a physical ability with no swing", function()
			local procLine, procHit = line(1, "direct"), hit(1.144, nil, PHYSICAL)
			local decided = pair({ cast(1, STORMSTRIKE), procLine, procHit })
			assert.are.equal(procLine.entry, decided[procHit.entry])
		end)

		it("pairs a proc's Hit when its line came before the swing in their frame", function()
			local procLine, procHit = line(1, "direct"), hit(1.5, nil, PHYSICAL)
			local decided = pair({ procLine, swing(1), procHit })
			assert.are.equal(procLine.entry, decided[procHit.entry])
		end)

		it("pairs a proc's Hit when its line came before the physical ability in their frame", function()
			local procLine, procHit = line(1, "direct"), hit(1.5, nil, PHYSICAL)
			local decided = pair({ procLine, cast(1, STORMSTRIKE), procHit })
			assert.are.equal(procLine.entry, decided[procHit.entry])
		end)

		it("leaves a physical Hit alone when the swing came in a frame after the line", function()
			local procHit = hit(1.5, nil, PHYSICAL)
			assert.is_false(pair({ line(1, "direct"), swing(1.1), procHit })[procHit.entry])
		end)

		it("pairs a proc's miss", function()
			local procLine, procHit = line(1, "directMiss"), hit(1.75, nil, PHYSICAL, "DODGE")
			local decided = pair({ swing(1), procLine, procHit })
			assert.are.equal(procLine.entry, decided[procHit.entry])
		end)

		it("leaves a physical Hit alone when a direct line came with no swing", function()
			local procHit = hit(1.5, nil, PHYSICAL)
			assert.is_false(pair({ line(1, "direct"), procHit })[procHit.entry])
		end)

		it("leaves a physical Hit alone when the line came after a wand's swing", function()
			local procHit = hit(1.5, nil, PHYSICAL)
			assert.is_false(pair({ swing(1, RANGED), line(1, "direct"), procHit })[procHit.entry])
		end)

		it("leaves a physical Hit alone after a spell that is not physical", function()
			local procHit = hit(1.5, nil, PHYSICAL)
			assert.is_false(pair({ cast(1, FIREBALL), line(1, "direct"), procHit })[procHit.entry])
		end)

		it("leaves a physical Hit alone when the line came well after the swing", function()
			local procHit = hit(1.8, nil, PHYSICAL)
			assert.is_false(pair({ swing(1), line(1.3, "direct"), procHit })[procHit.entry])
		end)

		it("gives a late proc line to no Hit that is not physical", function()
			local procHit = hit(1.5, nil, FIRE)
			assert.is_false(pair({ swing(1), line(1, "direct"), procHit })[procHit.entry])
		end)

		it("gives its line to no Hit past the longest delay", function()
			local procHit = hit(2.5, nil, PHYSICAL)
			assert.is_false(pair({ swing(1), line(1, "direct"), procHit })[procHit.entry])
		end)
	end)

	-- These run raw entries through the adapter, as the rule needs the plate
	-- lives that it gives to a line's target and to a Hit.
	describe("with the player's target known at a melee line", function()
		-- Pairs the entries' Hits; gives each Hit's line by the Hit's entry.
		local function pairEntries(entries)
			local decided = {}
			local pairing = Pairing.New({
				onDecision = function(decidedHit, decidedLine)
					decided[decidedHit.entry] = decidedLine and decidedLine.entry or false
				end,
			})
			local adapter = Adapter.New(pairing.Push)
			for _, entry in ipairs(entries) do
				adapter.Push(entry)
			end
			adapter.Tick(math.huge)
			pairing.Tick(math.huge)
			return decided
		end
		local function show(time, plate, guid)
			return { time, "NAME_PLATE_UNIT_ADDED", plate, guid = guid or "<secret>" }
		end
		local function hide(time, plate, guid)
			return { time, "NAME_PLATE_UNIT_REMOVED", plate, guid = guid or "<secret>" }
		end
		local function swing(time, targetPlate)
			return { time, "PLAYER_SWING", 2.45, 0, targetPlate = targetPlate }
		end
		local function logLine(time, lineKind, targetPlate, hasPet)
			return { time, "COMBAT_LOG_MESSAGE", "|Ky1|k", 1, 1, 1, 0, lineKind = lineKind, targetPlate = targetPlate,
				hasPet = hasPet or false }
		end
		local function wound(time, plate)
			return { time, "UNIT_COMBAT", plate, "WOUND", "", "<secret>", 1, plate = plate }
		end

		it("gives a swing line to the Hit on the target, not to an earlier Hit on another mob", function()
			-- Hits 1326 and 1327 of a party Druid's recording.
			local decided = pairEntries({ show(1, "nameplate4"), show(1, "nameplate5"),
				swing(2), logLine(2, "swing", "nameplate4"), wound(2.426, "nameplate5"), wound(2.476, "nameplate4") })
			assert.are.same({ [5] = false, [6] = 4 }, decided)
		end)

		it("gives a swing line to no Hit when only another mob's came", function()
			local decided = pairEntries({ show(1, "nameplate4"), show(1, "nameplate5"),
				swing(2), logLine(2, "swing", "nameplate4"), wound(2.45, "nameplate5") })
			assert.is_false(decided[5])
		end)

		it("keeps a Weapon Proc's line for the Hit on the target", function()
			local decided = pairEntries({ show(1, "nameplate1"), show(1, "nameplate2"),
				swing(2, "nameplate1"), logLine(2, "direct", "nameplate1"), wound(2.2, "nameplate2"), wound(2.5, "nameplate1") })
			assert.are.same({ [5] = false, [6] = 4 }, decided)
		end)

		it("keeps a Weapon Proc's line for its swing's target when the player changes target before the line", function()
			local decided = pairEntries({ show(1, "nameplate1"), show(1, "nameplate2"),
				swing(2, "nameplate1"), logLine(2.1, "direct", "nameplate2"), wound(2.3, "nameplate2"), wound(2.5, "nameplate1") })
			assert.are.same({ [5] = false, [6] = 4 }, decided)
		end)

		it("keeps a Weapon Proc's line for the target of the ability that set it off", function()
			local decided = pairEntries({ show(1, "nameplate1"), show(1, "nameplate2"),
				{ 2, "UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 17364, target = "nameplate1" },
				logLine(2.1, "direct", "nameplate2"), wound(2.3, "nameplate2"), wound(2.5, "nameplate1") })
			assert.are.same({ [5] = false, [6] = 4 }, decided)
		end)

		it("gives a swing line to any mob's Hit when the target has no known Nameplate", function()
			for _, target in ipairs({ "none", "noPlate", "<secret>", "error", false }) do
				local decided = pairEntries({ show(1, "nameplate5"),
					swing(2), logLine(2, "swing", target or nil), wound(2.45, "nameplate5") })
				assert.are.equal(3, decided[4])
			end
		end)

		it("tells a new mob on the target's old token from the target by its GUID", function()
			local function hitAfterReuse(guid)
				return pairEntries({ show(1, "nameplate4", "Creature-1"), swing(2), logLine(2, "swing", "nameplate4"),
					hide(2.1, "nameplate4", "Creature-1"), show(2.2, "nameplate4", guid), wound(2.45, "nameplate4") })[6]
			end
			assert.is_false(hitAfterReuse("Creature-2"))
			assert.are.equal(3, hitAfterReuse("Creature-1"))
		end)

		it("keeps the Hit of a mob that showed after the target hid when the GUIDs are secret, as it can be the target", function()
			local decided = pairEntries({ show(1, "nameplate4"), swing(2), logLine(2, "swing", "nameplate4"),
				hide(2.1, "nameplate4"), show(2.2, "nameplate6"), wound(2.45, "nameplate6") })
			assert.are.equal(3, decided[6])
		end)

		it("leaves the pet's line alone, as the pet can attack another mob", function()
			local decided = pairEntries({ show(1, "nameplate4"), show(1, "nameplate5"),
				logLine(2, "swing", "nameplate4", true), wound(2.45, "nameplate5") })
			assert.are.equal(3, decided[4])
		end)

		it("leaves a swing line alone with no swing of the player's in its frame, as a guardian's is no pet's", function()
			-- A Warlock's guardian in Stratholme: its swings are in the player's
			-- log, and UnitExists("pet") is false.
			local decided = pairEntries({ show(1, "nameplate4"), show(1, "nameplate5"),
				logLine(2, "swing", "nameplate4"), wound(2.45, "nameplate5") })
			assert.are.equal(3, decided[4])
		end)

		it("leaves both lines alone when a guardian's swing line can be in the player's swing frame", function()
			local decided = pairEntries({ show(1, "nameplate4"), show(1, "nameplate5"), swing(2),
				logLine(2, "swing", "nameplate4"), logLine(2, "swing", "nameplate4"),
				wound(2.45, "nameplate5"), wound(2.5, "nameplate4") })
			assert.are.same({ [6] = 4, [7] = 5 }, decided)
		end)

		it("leaves a guardian's swing line alone in the frame of a Next-Swing Ability", function()
			local decided = pairEntries({ show(1, "nameplate4"), show(1, "nameplate5"),
				{ 2, "UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", HEROIC_STRIKE, target = "nameplate4" },
				swing(2, "nameplate4"), logLine(2, "direct", "nameplate4"), wound(2, "nameplate4"),
				logLine(2, "swing", "nameplate4"), wound(2.45, "nameplate5") })
			assert.are.same({ [6] = 5, [8] = 7 }, decided)
		end)

		it("leaves each line alone when the pet's can be in the player's swing frame", function()
			local decided = pairEntries({ show(1, "nameplate4"), show(1, "nameplate5"), swing(2),
				logLine(2, "swing", "nameplate4", true), logLine(2, "swing", "nameplate4", true),
				wound(2.45, "nameplate5"), wound(2.5, "nameplate4") })
			assert.are.same({ [6] = 4, [7] = 5 }, decided)
		end)
	end)

	describe("on the Warlock Traces", function()
		for _, name in ipairs(Trace.NAMES) do
			it("gives every Hit in " .. name .. " the Log Line of its Label", function()
				local trace, labels = Trace.LoadLabelled(name)
				local decided, lineOf = {}, {}
				local pairing = Pairing.New({
					onDecision = function(decidedHit, decidedLine)
						decided[decidedHit.entry] = decidedLine and decidedLine.entry or false
					end,
				})
				-- The adapter feeds Pairing as the live addon will.
				local adapter = Adapter.New(function(record)
					if record.kind == "line" then
						local melee = record.lineKind and ns.LineKind.IsMelee(record.lineKind)
						lineOf[record.entry] = (melee and "" or record.time .. "/") .. tostring(record.lineKind)
					end
					pairing.Push(record)
				end)
				for _, entry in ipairs(trace.entries) do
					adapter.Push(entry)
				end
				adapter.Tick(math.huge)
				pairing.Tick(math.huge)
				-- Pairing reads only a Log Line's time and Line Kind, so any line
				-- of the Label line's kind from its frame is equal. It cannot tell
				-- the player's melee line from the pet's, and a melee line has no
				-- spell, so any melee line of that kind is equal; a line taken
				-- from the wrong Hit still leaves that Hit wrong.
				local wrong = {}
				local lost = Trace.LOST[name] or {}
				for _, row in ipairs(labels) do
					local got = decided[row.hit]
					if lost[row.hit] then
						assert.is_false(got)
					elseif not (got == row.line or (got and row.line and lineOf[got] == lineOf[row.line])) then
						wrong[#wrong + 1] = ("hit %d: Label %s, Pairing %s"):format(row.hit, tostring(row.line), tostring(got))
					end
				end
				assert.are.same({}, wrong)
			end)
		end
	end)

	-- A floor that catches a regression in a group, where many players' Hits
	-- come in a swing line's window. It needs no Label: the Combat Log File
	-- names the source of each Log Line, and of the Incubus's 157 swing lines
	-- in this Trace, 128 have a physical Hit 0.95 s later, which is about 3%
	-- likely to be another player's (see the Group Pairing plan). Learned Swing
	-- Delays give 122 of them that Hit on a Nameplate; Pairing without them
	-- gave 49.
	it("gives most of the pet's swing lines in a dungeon group the Hit one Swing Delay later", function()
		local Label = assert(loadfile("tools/label-trace.lua"))()
		local trace = assert(Trace.Load("spec/traces/warlock-bfd-group.lua"))
		local _, _, eventAt = Label.Make(trace, Trace.LoadLog("warlock-bfd-group"))
		local onDelay = 0
		local pairing = Pairing.New({
			onDecision = function(decidedHit, decidedLine)
				local event = decidedLine and decidedHit.unit:match("^nameplate%d+$") and eventAt[decidedLine.entry]
				local age = decidedLine and decidedHit.time - decidedLine.time
				if event and event.srcWho == "pet" and event.name == "SWING_DAMAGE" and age >= 0.94 and age <= 0.975 then
					onDelay = onDelay + 1
				end
			end,
		})
		local adapter = Adapter.New(pairing.Push)
		for _, entry in ipairs(trace.entries) do
			adapter.Push(entry)
		end
		adapter.Tick(math.huge)
		pairing.Tick(math.huge)
		assert.is_true(onDelay >= 118, ("%d of 157 pet swing lines"):format(onDelay))
	end)
end)
