local _, ns = ...

-- The spells that hit directly, by the spell ID of their cast: a direct hit,
-- a weapon strike, a leech such as Death Coil, or a ranged attack, whose Hits
-- come with shot Log Lines. For each, the school its Hit reports, or that it
-- learns its school from its Hits, as a wand sets Shoot's. Which casts can
-- be a Hit's spell is decided in Identity's canHit (ADR 0004); a cast of a
-- spell in neither table, such as a buff or a Voidwalker's Torment, is never
-- one. The pets' spells are here so that a pet's Hit gets its spell, as the
-- player's does. Spells that also tick are in TickSpells.lua.
--
-- From Forever's spell data (wago.tools DB2, build 1.60.1.70888: SpellEffect
-- school damage, health leech and weapon damage effects, SpellMisc school),
-- for the cast of every spell in a class or pet skill line or a talent
-- (TraitDefinition), also where no trainer or talent is known to teach it,
-- and the ranged attacks; the Classic spells' schools agree with the Classic
-- Era data. Left out, among others: spells whose damage comes from another
-- spell (Arcane Missiles, Hellfire; Execute is in, see EXECUTE_WINDOW), procs (poisons, weapon enchants;
-- a Seal Proc has its own rule, see ns.Seals), totems, and Mana Burn. Holy
-- Shock, whose damage a script makes, is in, so that its Hit on an enemy gets its icon; the cost is
-- that its cast on a friend, which heals, competes with the casts that could
-- have made a Holy Hit.
--
-- Build 70888 took some IDs out of the skill lines (Primal Bite 1238073, Frost
-- Blast, and Forever's Lava Burst ranks). They stay, as a cast that no player
-- makes costs nothing.
--
-- A talent or a learned spell can put another spell in a cast's place (an
-- aura 332 effect: its MiscValue is the old spell, its base points the new
-- one), and the player then casts the new ID. Those are in too, from build
-- 1.60.1.71139, in the row of the spell they replace, so that they share its
-- first rank: Improved Slam's Slam (seen in a player's recording) and
-- Exorcist's Exorcism (untested in game).

local School = ns.School
local PHYSICAL, HOLY, FIRE, NATURE, FROST, SHADOW, ARCANE = School.PHYSICAL, School.HOLY, School.FIRE,
	School.NATURE, School.FROST, School.SHADOW, School.ARCANE

local spells = {}
ns.DirectSpells = spells

-- The ranks of a spell share one table, as nothing changes an entry.
local function addSpell(spell, ids)
	-- Sets the order of Possible Spells (see Identity).
	spell.firstRank = ids[1]
	for _, id in ipairs(ids) do
		spells[id] = spell
	end
end

-- How long after its first Hit a multi-hit spell's cast still explains Hits:
-- one cast can hit several units, or one unit twice when a strike uses both
-- weapons (Forever's Whirlwind, Mutilate). Other players' casts of instant
-- area and chain spells put every Hit within 0.021 s of the cast (more than
-- 700 casts in the Combat Log Files of the group Traces), so a short spread
-- keeps a later Hit with no cast of its own, such as a Weapon Proc, from
-- taking the spell. These are Combat Log times, not Hit times (unverified).
local SPREAD = 0.1
-- Multi-Shot's Hits travel: they came 0.97 to 1.47 s after the cast in the
-- same logs, so its cast stays open for its whole window, one Hit on each
-- unit.
local TRAVELS = math.huge

-- How many Hits a multi-hit cast can make on one unit: one, or two for a
-- strike with both weapons. Forever's Whirlwind tooltip says "weapon damage
-- from both melee weapons to each enemy", and Mutilate's "attacks with both
-- weapons".
local BOTH_WEAPONS = 2

-- A multi-hit spell's limits on the Hits of one cast (see Identity's castOf):
-- units it can hit, from the spell data's chain targets or MaxTargets (nil
-- where it sets none), Hits on each unit (one when nil), and spread from the
-- first Hit to the last (SPREAD when nil).
local function many(units, perUnit, spread)
	return { units = units, perUnit = perUnit or 1, spread = spread or SPREAD }
end

-- multi, for a multi-hit spell, is its limits from many.
local function hits(school, ids, multi)
	addSpell({ school = school, multi = multi }, ids)
end

-- A ranged attack: its Hits come with shot Log Lines, not direct ones.
local function shoots(school, ids)
	addSpell({ school = school, shot = true }, ids)
end

-- Whether the spell is a Physical Shot's: a ranged attack that is not a
-- wand's, whose Plate Text looks like the player's swing. The wand's Shoot
-- learns its school, so it has none here.
function ns.IsPhysicalShot(spellID)
	local spell = spells[spellID]
	return spell ~= nil and spell.shot == true and spell.school == PHYSICAL
end

-- How long after its cast a Judgement's Hit can come. A live Paladin's 11 Hits and
-- misses came up to 0.166 s after it, and other players' 34 within 0.1 s. Its
-- damage is another spell, so only this nearness ties it to the cast.
local JUDGEMENT_WINDOW = 0.2

local function judges(ids)
	addSpell({ school = HOLY, window = JUDGEMENT_WINDOW }, ids)
end

-- How long after its cast an instant Holy spell's cast can take a Hit on
-- Consecration's grid (its takes): a later Hit there could be a Consecration
-- tick, which has no cast, so it gets no single spell (see Identity). Off the
-- grid, outside Consecration, and in Pairing, the usual window stays. Other
-- Paladins' Holy Shock and Exorcism damage came at the cast's own timestamp
-- in the Combat Log Files (18 casts, up to 0.017 s), as Judgement's does, so
-- they take Judgement's window. A
-- Consecration tick has no cast, so the whole window let one take such a
-- cast, mostly a Holy Shock that healed a friend and so had no Hit; the
-- Paladin's AoE keeps Consecration down.
local INSTANT_HOLY_TAKES = JUDGEMENT_WINDOW
-- Hammer of Wrath travels: its damage came 0.05 to 0.36 s after the cast in
-- the same files (5 casts).
local HAMMER_OF_WRATH_TAKES = 0.5

-- How long after its cast an Execute's Hit can come. Its damage is another
-- spell (20647, from a script), so only this nearness ties it to the cast.
-- Other players' 2 casts in the Combat Log Files had the Hit at the cast's
-- timestamp; the value starts at Judgement's, and is not tested on Forever.
local EXECUTE_WINDOW = 0.2

-- How long after its cast the Imp's Firebolt can land. In warlock-maraudon's
-- Combat Log File it flew 0.19 to 1.89 s (median 1.35 s), and 108 of 249
-- flights were longer than the 1.5 s that other casts stay open.
local FIREBOLT_WINDOW = 2.0

-- The Seals, by the spell ID of their cast, from Forever's spell data, each with
-- whether its Seal Proc gets an icon (see Identity's sealProc). Any Seal's cast
-- replaces the Active Seal. Seal of Martyrdom also procs Holy damage, but no
-- Trace has it, so it only replaces the last Seal.
local seals = {}
ns.Seals = seals

local function sealsWith(proc, ids)
	for _, id in ipairs(ids) do
		seals[id] = proc
	end
end

sealsWith(true, { 20154, 20287, 20288, 20289, 20290, 20291, 20292, 20293, 21084 }) -- Righteousness
sealsWith(true, { 20375, 20915, 20918, 20919, 20920 }) -- Command
sealsWith(true, { 20163, 20419, 20421, 20422, 20423, 1311649, 1311656 }) -- Fury, Forever only
sealsWith(false, { 20164 }) -- Justice
sealsWith(false, { 20165, 20347, 20348, 20349 }) -- Light
sealsWith(false, { 20166, 20356, 20357 }) -- Wisdom
sealsWith(false, { 20162, 20305, 20306, 20307, 20308, 21082 }) -- the Crusader
sealsWith(false, { 407798 }) -- Martyrdom

-- Consecration's casts. Its ticks are direct Holy Hits with no cast of their
-- own, on a grid of whole seconds after the cast (see Identity's GroundSpell).
ns.ConsecrationSpells = { [20116] = true, [20922] = true, [20923] = true, [20924] = true, [26573] = true }

-- Flamestrike's casts. Its ground burns after its first Hit, with direct Fire
-- Hits of another spell (1279985, 1279989 in the Combat Log Files) and no cast
-- of their own, which the tick table leaves out (see Identity).
ns.FlamestrikeSpells = { [2120] = true, [2121] = true, [8422] = true, [8423] = true, [10215] = true, [10216] = true }

-- The damage shields that a player can cast, by the school of their Shield
-- Hits, each as its first rank, since nothing tells the rank. They are the
-- only damage shield auras in a class or pet skill line or a talent in
-- Forever's spell data (build 1.60.1.71139, aura 15). Some items' and mobs'
-- shields share a school with one, and take its icon (ADR 0004).
ns.ShieldSpells = {
	[HOLY] = 7294, -- Retribution Aura
	[FIRE] = 2947, -- Fire Shield, the Imp's
	[NATURE] = 467, -- Thorns
}

-- A Shield Spike's damage spell, by the enchantment it puts on the shield, from
-- Forever's spell data (build 1.60.1.71139: effect 53 of the spike's spell
-- names the enchantment). It is a proc on a block (aura 43), so its Hit is a
-- Physical direct one, not a damage shield's.
ns.SpikeSpells = {
	[43] = 9784, -- Iron Shield Spike
	[463] = 9782, -- Mithril Shield Spike
	[1704] = 16624, -- Thorium Shield Spike
}

-- A Hunter's traps, by the spell ID of the cast that sets one, from Forever's
-- spell data (build 1.60.1.71139). A mob sets the trap off later, and its
-- damage is another spell with no cast (see Identity's newTrapTracker): each
-- has the trap's first rank, how long its damage runs once set off, and
-- whether that damage can come as a direct Hit. Immolation Trap's debuff ticks
-- every 3 s for 15 s (as other Hunters' ticks did in the Combat Log Files).
-- Explosive Trap hits all mobs near it at once, then its ground ticks every
-- 2 s for 20 s. A Forever source gives both durations. On Forever such a ground's ticks can come as direct hits, as
-- Rain of Fire's do (untested for this trap). 1213271 and 22910 set the same
-- trap as Immolation Trap's rank 5, but are in no skill line.
local traps = {}
ns.Traps = traps

local function trapsWith(damage, direct, ids)
	for _, id in ipairs(ids) do
		traps[id] = { firstRank = ids[1], damage = damage, direct = direct }
	end
end

trapsWith(15, false, { 13795, 14302, 14303, 14304, 14305, 1213271, 22910 }) -- Immolation Trap
trapsWith(20, true, { 13813, 14316, 14317 }) -- Explosive Trap

-- A Next-Swing Ability: its frame has an Empty Report before the real Hit (see
-- Pairing.New). Seen on Heroic Strike in the Warrior Trace and on other
-- players' Heroic Strikes in the open-world Traces. Unverified on Maul, Raptor
-- Strike, and Cleave, which replace a swing in the same way.
local function replacesSwing(ids, multi)
	addSpell({ school = PHYSICAL, nextSwing = true, multi = multi }, ids)
end

do
	-- Ranged attacks
	spells[5019] = { learns = true, shot = true } -- Shoot, whose school its wand sets
	shoots(PHYSICAL, { 75 }) -- Auto Shot
	shoots(PHYSICAL, { 2480, 7918, 7919 }) -- Shoot Bow, Shoot Gun, Shoot Crossbow
	shoots(PHYSICAL, { 2764 }) -- Throw
	-- Druid
	hits(PHYSICAL, { 769, 779, 780, 9754, 9908 }, many(3)) -- Swipe
	hits(ARCANE, { 2912, 8949, 8950, 8951, 9875, 9876, 25298 }) -- Starfire
	hits(PHYSICAL, { 1082, 3029, 5201, 9849, 9850 }) -- Claw
	hits(NATURE, { 5176, 5177, 5178, 5179, 5180, 6780, 8905, 9912 }) -- Wrath
	hits(PHYSICAL, { 5221, 6800, 8992, 9829, 9830 }) -- Shred
	hits(PHYSICAL, { 6785, 6787, 9866, 9867 }) -- Ravage
	replacesSwing({ 6807, 6808, 6809, 8972, 9745, 9880, 9881 }) -- Maul
	hits(PHYSICAL, { 22568, 22827, 22828, 22829, 31018 }) -- Ferocious Bite
	hits(PHYSICAL, { 1328618 }) -- Ferocious Bite, Forever only (a Druid's cast in the BFD group Trace)
	hits(PHYSICAL, { 407995, 1238069, 1238070, 1238073 }) -- Primal Bite, Forever only (the first rank is Mangle's ID)

	-- Hunter
	hits(PHYSICAL, { 1495, 14269, 14270, 14271 }) -- Mongoose Bite
	hits(PHYSICAL, { 2643 }, many(3, 1, TRAVELS)) -- Multi-Shot
	hits(PHYSICAL, { 2974, 14267, 14268, 27633 }) -- Wing Clip
	hits(ARCANE, { 3044, 14281, 14282, 14283, 14284, 14285, 14286, 14287 }) -- Arcane Shot
	replacesSwing({ 2973, 14260, 14261, 14262, 14263, 14264, 14265, 14266 }) -- Raptor Strike
	hits(PHYSICAL, { 19306, 20909, 20910 }) -- Counterattack
	hits(PHYSICAL, { 19434, 20900, 20901, 20902, 20903, 20904, 27632 }) -- Aimed Shot
	hits(PHYSICAL, { 19503 }) -- Scatter Shot
	hits(PHYSICAL, { 1242634 }) -- Counterattack, Forever's rank
	hits(PHYSICAL, { 1310687, 1310785, 1310786 }) -- Sniper Shot, Forever only
	hits(PHYSICAL, { 1317257 }) -- Strider Kick, Forever only
	-- The cast's own hit; the hawk's attacks after it are not the player's.
	hits(PHYSICAL, { 1293241, 1293525, 1293526, 1293527 }) -- Summon Hawk, Forever only

	-- Mage
	hits(FROST, { 116, 205, 837, 7322, 8406, 8407, 8408, 10179, 10180, 10181, 25304 }) -- Frostbolt
	hits(FROST, { 120, 8492, 10159, 10160, 10161 }, many()) -- Cone of Cold
	hits(FROST, { 122, 865, 6131, 10230 }, many()) -- Frost Nova
	hits(ARCANE, { 1449, 8437, 8438, 8439, 10201, 10202 }, many()) -- Arcane Explosion
	hits(FIRE, { 2136, 2137, 2138, 8412, 8413, 10197, 10199 }) -- Fire Blast
	hits(FIRE, { 2948, 8444, 8445, 8446, 10205, 10206, 10207 }) -- Scorch
	hits(FIRE, { 11113, 13018, 13019, 13020, 13021 }, many()) -- Blast Wave
	hits(FIRE, { 2120, 2121, 8422, 8423, 10215, 10216 }, many()) -- Flamestrike; its DoT is left out (TickSpells.lua)
	hits(FIRE, { 24530 }) -- Felfire
	hits(ARCANE, { 400574 }) -- Arcane Blast
	hits(FROST, { 400640 }) -- Ice Lance
	hits(ARCANE, { 1239696, 1239697, 1239699, 1239700 }) -- Arcane Blast, Forever's ranks
	hits(FROST, { 1240044, 1240045, 1240046, 1240047, 1312002 }) -- Ice Lance, Forever's ranks
	hits(FROST, { 1326053, 1326054, 1326055 }) -- Frost Blast, Forever only
	hits(ARCANE, { 1326079, 1326080, 1326081, 1326082 }) -- Arcane Wrath, Forever only

	-- Paladin
	-- The ranks, then the IDs that Exorcist puts in their place.
	addSpell({ school = HOLY, takes = INSTANT_HOLY_TAKES },
		{ 879, 5614, 5615, 10312, 10313, 10314, 415068, 415069, 415070, 415071, 415072, 415073 }) -- Exorcism
	-- No data on its Hits, so it keeps the usual window.
	hits(HOLY, { 2812, 10318 }, many()) -- Holy Wrath
	addSpell({ school = HOLY, takes = HAMMER_OF_WRATH_TAKES }, { 24239, 24274, 24275 }) -- Hammer of Wrath
	-- Weapon damage plus Holy damage; which school the Hit reports is untested.
	hits(HOLY, { 678, 679, 680, 1866, 2495, 5569, 10332, 10333 }) -- Holy Strike, Forever only
	addSpell({ school = HOLY, takes = INSTANT_HOLY_TAKES }, { 1311606, 20473, 20929, 20930 }) -- Holy Shock; Forever's first rank, then the Classic ranks
	hits(HOLY, { 407632 }) -- Hammer of the Righteous
	-- Swift Judgement is a Protection talent's cast (1.60.1.71139); a Judgement's
	-- damage came at its own timestamp after each of other Paladins' 20 casts in
	-- the Combat Log Files.
	judges({ 20271, 1310994 }) -- Judgement, Swift Judgement

	-- Priest
	hits(HOLY, { 585, 591, 598, 984, 1004, 6060, 10933, 10934 }) -- Smite
	hits(SHADOW, { 8092, 8102, 8103, 8104, 8105, 8106, 10945, 10946, 10947 }) -- Mind Blast
	hits(HOLY, { 15237, 15430, 15431, 27799, 27800, 27801 }, many()) -- Holy Nova
	hits(HOLY, { 1277331, 1277332, 1277333, 1277334, 1277335 }) -- Chastise, Forever only
	hits(SHADOW, { 1309595, 1309633, 1309635, 1309636 }) -- Shadow Word: Death, Forever only

	-- Rogue
	hits(PHYSICAL, { 53, 2589, 2590, 2591, 8721, 11279, 11280, 11281, 25300 }) -- Backstab
	hits(PHYSICAL, { 1752, 1757, 1758, 1759, 1760, 8621, 11293, 11294 }) -- Sinister Strike
	hits(PHYSICAL, { 1766, 1767, 1768, 1769 }) -- Kick
	hits(PHYSICAL, { 1776, 1777, 8629, 11285, 11286 }) -- Gouge
	hits(PHYSICAL, { 2098, 6760, 6761, 6762, 8623, 8624, 11299, 11300, 31016 }) -- Eviscerate
	hits(PHYSICAL, { 8676, 8724, 8725, 11267, 11268, 11269 }) -- Ambush
	hits(PHYSICAL, { 14251 }) -- Riposte
	hits(PHYSICAL, { 14278 }) -- Ghostly Strike
	hits(PHYSICAL, { 16511 }) -- Hemorrhage
	hits(PHYSICAL, { 1329283, 1329549 }) -- Shank, Forever only
	-- The casts. Each one makes two Hits, a main-hand and an off-hand strike
	-- (untested), and a cast gives its spell to one Hit, so only the first
	-- gets the icon.
	hits(PHYSICAL, { 1310707, 399956, 1241582, 1241584 }, many(1, BOTH_WEAPONS)) -- Mutilate, Forever only

	-- Shaman
	hits(NATURE, { 403, 529, 548, 915, 943, 6041, 10391, 10392, 15207, 15208 }) -- Lightning Bolt
	hits(NATURE, { 421, 930, 2860, 10605 }, many(3)) -- Chain Lightning
	hits(NATURE, { 8042, 8044, 8045, 8046, 10412, 10413, 10414 }) -- Earth Shock
	hits(FROST, { 8056, 8058, 10472, 10473 }) -- Frost Shock
	hits(PHYSICAL, { 17364 }) -- Stormstrike
	hits(FIRE, { 408490 }) -- Lava Burst
	hits(FIRE, { 1238299, 1238300, 1326047 }) -- Lava Burst, Forever's ranks

	-- Warlock
	hits(SHADOW, { 686, 695, 705, 1088, 1106, 7641, 11659, 11660, 11661, 25307 }) -- Shadow Bolt
	hits(FIRE, { 5676, 17919, 17920, 17921, 17922, 17923 }) -- Searing Pain
	hits(FIRE, { 6353, 17924 }) -- Soul Fire
	hits(SHADOW, { 6789, 17925, 17926 }) -- Death Coil
	hits(SHADOW, { 17877, 18867, 18868, 18869, 18870, 18871 }) -- Shadowburn
	hits(FIRE, { 17962, 18930, 18931, 18932 }) -- Conflagrate
	hits(FIRE, { 412758 }) -- Incinerate
	hits(FIRE, { 1293812, 1293813 }) -- Incinerate, Forever's ranks
	hits(FIRE, { 1293817, 1293818 }) -- Conflagrate, Forever's ranks

	-- Warrior
	hits(PHYSICAL, { 72, 1671, 1672 }) -- Shield Bash
	replacesSwing({ 78, 284, 285, 1608, 11564, 11565, 11566, 11567, 25286, 25712 }) -- Heroic Strike
	hits(PHYSICAL, { 694, 7400, 7402, 20559, 20560 }) -- Mocking Blow
	replacesSwing({ 845, 7369, 11608, 11609, 20569 }, many(2)) -- Cleave
	-- The ranks, then the IDs that Improved Slam puts in their place and in
	-- the place of Forever's rank (1240193).
	hits(PHYSICAL, { 1464, 8820, 11604, 11605, 1310196, 1310197, 1310198, 1310199, 1310200 }) -- Slam
	hits(PHYSICAL, { 1680 }, many(4, BOTH_WEAPONS)) -- Whirlwind
	addSpell({ school = PHYSICAL, window = EXECUTE_WINDOW }, { 5308, 20658, 20660, 20661, 20662 }) -- Execute
	hits(PHYSICAL, { 1715, 7372, 7373, 27584 }) -- Hamstring
	hits(PHYSICAL, { 6343, 8198, 8204, 8205, 11580, 11581 }, many(4)) -- Thunder Clap
	hits(PHYSICAL, { 6552, 6554 }) -- Pummel
	hits(PHYSICAL, { 6572, 6574, 7379, 11600, 11601, 25288 }) -- Revenge
	hits(PHYSICAL, { 7384, 7887, 11584, 11585 }) -- Overpower
	hits(PHYSICAL, { 12294, 21551, 21552, 21553, 27580 }) -- Mortal Strike
	hits(PHYSICAL, { 23881, 23892, 23893, 23894 }) -- Bloodthirst
	hits(PHYSICAL, { 23922, 23923, 23924, 23925 }) -- Shield Slam
	hits(PHYSICAL, { 402927 }) -- Victory Rush
	hits(PHYSICAL, { 1240193 }) -- Slam, Forever's rank
	hits(PHYSICAL, { 1310222 }) -- Spearing Strike, Forever only

	-- Pets
	addSpell({ school = FIRE, window = FIREBOLT_WINDOW }, { 3110, 7799, 7800, 7801, 7802, 9057, 11762, 11763, 15598, 18187 }) -- Firebolt, the Imp's
	hits(SHADOW, { 7814, 7815, 7816, 11778, 11779, 11780 }) -- Lash of Pain, the Succubus's
	hits(PHYSICAL, { 3009, 3010, 16827, 16828, 16829, 16830, 16831, 16832 }) -- Claw
	hits(PHYSICAL, { 17253, 17255, 17256, 17257, 17258, 17259, 17260, 17261 }) -- Bite
	hits(NATURE, { 24844, 25008, 25009, 25010, 25011, 25012 }) -- Lightning Breath
	hits(PHYSICAL, { 24423, 24577, 24578, 24579 }) -- Demoralizing Screech (Screech in Classic)
	hits(NATURE, { 26090, 26187, 26188, 1264455 }, many(4)) -- Thunderstomp
	hits(FIRE, { 444678, 444681 }, many(2)) -- Lava Breath
	hits(NATURE, { 1264478, 1264479, 1264480, 1264481, 1264482 }) -- Sonic Blast, Forever only
	hits(PHYSICAL, { 1264494, 1264497, 1264498, 1264501, 1264502 }, many(3)) -- Swipe, Forever only
	hits(PHYSICAL, { 1264735, 1264736, 1264739, 1264741, 1264742 }) -- Pinch, Forever only
	hits(PHYSICAL, { 1264758, 1264927, 1264929, 1264930, 1264933 }) -- Dismember, Forever only
	hits(PHYSICAL, { 1265054, 1265055, 1265056, 1265057, 1265058 }) -- Mine!, Forever only
end
