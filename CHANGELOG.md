# Changelog

## 26

- When you and other players fight several mobs at once, your melee number no longer shows on a mob that isn't your target, and fewer of your own melee numbers go missing.

## 25

- With Wrack on a mob, more of your Corruption, Siphon Life, and Bane of Agony ticks now show their icon. Wrack makes them tick twice as fast, so more ticks (some of Wrack's own too) could be from two spells, and those show no icon, or possible icons.
- In dungeons, more ticks that could be from two or three of your spells now show their possible icons, if you have Display Possible Icons on. If your spell filter lists all of those spells, it now hides these numbers too.

## 24

- Numbers from Thorns, Retribution Aura, and Fire Shield now show their icon, on you and on your pet, whoever cast it. A resisted one has no icon, and an item's damage shield can show one of these icons. If your spell filter lists `unknown` to hide these numbers, add their names to the list too.
- Damage from an Iron, Mithril, or Thorium Shield Spike on your shield now shows the spike's icon. We haven't tested this one in game yet, so please send a recording if an icon looks wrong.

## 23

- Lacerate's hits now show its icon, and so do its ticks when you stack it.
- When the "Fix and reload" window shows because you picked another combat log filter, it now names that filter. Pick "My actions" again above the Combat Log tab, or let the window do it.

## 22

- Your Consecration ticks now show its icon, and your Seal procs and Judgements keep theirs while it's down. A tick that lands with a Seal proc shows no icon, or both as possible icons.
- Judgements from Swift Judgement now show its icon.

## 21

- With Consecration down, its ticks now rarely take the icon of your Exorcism, Holy Shock, or Hammer of Wrath. Before, a tick could take it, and the spell's own number then showed no icon.
- Your Immolation Trap and Explosive Trap hits now show the trap's icon. With both traps out, their hits show no icon, or both as possible icons, and a Fire proc from an item can show a trap icon.

## 20

- Your melee numbers now show as soon as the game sends them, mostly with two weapons or a fast attack speed like Flurry. Before, some came up to a second late.

## 19

- More of your melee swings now show their number, mostly with two weapons or a slow connection. Before, some went missing.

## 18

- Bug-report recordings (`/nsctr record`) now also save your target, your pet's target, and your threat on each mob, to help fix more reports.

## 17

- Slam now shows its icon with the Improved Slam talent.
- Exorcism now shows its icon with Exorcist.
- With an Imp out, more of your Hellfire, Rain of Fire, and Firebolt hits now show their icon.
- The Imp's Demonic Brand hits now show their icon. A few can still show Firebolt's.

## 16

- Your Auto Shot, bow, gun, crossbow, and Throw hits now look like your melee swings, in white with the Auto Attacks animations. "Display Auto Attacks" off now hides their icon too.
- Spells that hit several enemies at once, like Whirlwind, Thunder Clap, Arcane Explosion, and Swipe, now show their icon on every hit. Before, only the first hit had it. Whirlwind's off-hand hits get it too.
- Execute now shows its icon.
- Deep Wounds now shows its icon on most ticks after its first. Some ticks still show none, like during Sweeping Strikes or Rend.

## 15

- In groups, more of your numbers show, like your damage shield's hits (Fire Shield, Retribution Aura) and Demonic Brand. Before, another player's hit at the same moment could show in their place.

## 14

- In groups, your spells and your pet's (like a Hunter pet's Bite) show their numbers more often. Before, another player's hit of a different school at the same moment could show in place of yours.
- Demonic Brand's numbers show more often, with their icon, including the ones your pet's spells set off (like Lash of Pain). Before, those had no icon, and in groups another player's hit at the same moment could take a Brand number's place.
- Hellfire's hits now show its icon. Before, they showed only the number, and a hit that missed showed nothing.
- In groups, a Paladin's Seal numbers should show more often. Before, another player's hit at the same moment could take their place.

## 13

- With Masque, icons keep their size in combat. Before, some showed much bigger or smaller than they should.
- Line Gap for Prevent Overlap now goes down to -5, so numbers can sit closer together. Below 0, icons can overlap.

## 12

- New command, `/nsctr record clear`, deletes your recording once you've sent it. A long recording can slow down your login.
- New option, Prevent Overlap (off by default, in Animations): new numbers push older ones with the same animation out of the way, with a Line Gap you can set. It leaves Fountain and Fireworks alone, since they spread their text already.
- Your pet's spells, like the Succubus's Lash of Pain, now show their icons, and so does Demonic Brand. If your spell filter lists `unknown` to hide them, list their names instead.
- Demonic Brand no longer takes the icon of a Shadow Bolt or Death Coil that's still flying, so those keep their own icon.

## 11

- New option, Display Possible Icons (off by default): when two or three of your spells could have made a number, it shows a small stack of their icons. One of them is right.
- The spell filter now hides a number when every spell that could have made it is on your list.
- Your DoTs keep their icon when an enemy's nameplate hides and comes back, like when it leaves your view for a moment. In dungeons the ticks after it comes back can still show no icon.
- Your DoTs keep their icon when one tick lands a little late and the next a little early. Before, the second tick could show no icon.
- Possible icons show more often in the open world. Before, a DoT on an enemy that died could hide them on your other enemies for up to 30 seconds.

## 10

- After two of your DoTs tick at nearly the same moment, their later ticks keep their icon. The close tick itself still shows no icon.

## 9

- Rogue poisons show their icon: Instant Poison's hits and Deadly Poison's ticks. A Nature proc from an item can show a poison icon too.

## 8

- Your DoTs keep their icon when one tick lands a little late. Before, one late tick could cost the icon for the rest of the DoT. Now only that tick shows no icon.
- With your DoTs on more than one enemy, each tick takes its icon from a DoT you cast on that enemy. Before, a tick could show the icon of a DoT on a different enemy.
- Drain Life's last tick shows its icon when the channel ends early, unless another of your DoTs ticks at nearly the same moment.

## 7

- In groups, another player's hit takes your or your pet's swing number less often. Once in a while, a real swing shows no number.
- In groups, your wand's shots keep their numbers and icon. A new wand now takes three shots to learn, up from two.

## 6

- Ferocious Bite now shows its icon. A recent Forever patch gave it a new spell ID, which the addon didn't know yet. Shank, Death Mark, and the Druid's new Lacerate ranks from that patch should show their icons too.
- A new "Display Auto Attacks" option in the Icons options turns off the icon on your and your pet's auto attacks, so a white hit shows only its number. Windfury hits, which look like auto attacks, lose the icon too. Your spells keep theirs. It's on by default, so nothing changes until you turn it off.

## 5

- In groups, your swings and your pet's show their own numbers far more often. The addon learns how long each of your swings takes to land, so another player's hit that lands first no longer takes your number. Now and then a swing's number shows up to a second late.
- In groups, your DoT ticks and wand shots show their own numbers more often. Before, another player's hit that landed at the same moment (a Shaman's Flametongue, say, or a Warrior's swing) could show as yours, and your real number went missing.
- The addon now works alongside MikScrollingBattleText (New API). Before, each addon kept switching your combat log to its own filter, so they took turns asking you to reload. Now this addon reads MSBT's combat log colours too, and the reload prompts stop once MSBT is set up. If another addon's combat log colours are ones this addon can't read, it tells you so and doesn't offer its fix.
- A recording (`/nsctr record`) now keeps your last 40,000 combat events, up from 10,000. That's about an hour of a dungeon run, less in a busy fight. When it's full, the oldest events make room for new ones.

## 4

- Your Thorns damage now shows its numbers, with no icon. The addon asks once more to fix your combat log, so it can see your Thorns. Press "Fix and reload" to accept.
- The "Scale Down Small Hits", "Small Hits Scale", "Hide Small Hits", and "Hide Hits Threshold" options are gone. The game only lets addons display a hit's amount, not compare it, so these options did nothing.
- Your spell hits no longer lose their number when the hit lands a moment after the game logs it. This fixes the occasional missing Wrath.
- Your Windfury hits now show their numbers, with the look of your melee hits. Before, most of them went missing. Right after a proc, another player's physical hit can sometimes show as yours and your own number can go missing, mostly in groups. That isn't tested yet.

## 3

- Your Seal of Righteousness, Seal of Command, and Seal of Fury numbers now show the Seal's icon, and your Judgement shows its icon, so a Seal's pale yellow crit no longer looks like a melee crit. They now count as those spells in the Spell Filter, not as `unknown`. Neither has an icon while your Consecration is up, and a Seal's number has none after a reload until you cast a Seal again. A missed Seal proc has no icon either.
- Another player's hit that lands just as you or your pet swing no longer takes your melee number, so your real number shows instead. Others' hits can still take your numbers at other moments, as described under release 1.

## 2

- The AddOns list now shows an icon for the addon, the Blacksmithing hammer and anvil.
- Maul, Heroic Strike, Cleave, and Raptor Strike now show their real number, with their icon, in place of a 0.
- In busy fights, your melee numbers should less often show on the wrong enemy or go missing. This helps, but it doesn't fix the problem described under release 1.
- Your wand shots no longer lose their number when the hit lands a moment after the shot.
- Your wand shots now show their icon from long range too, and the addon can learn your wand's school there.
- The "Animation Speed" option is now called "Text Duration", since it sets how many seconds text stays on screen. Your saved setting stays the same.
- Melee killing blows now show their number more often when the enemy's nameplate disappears first. This needs the game to tell the addon which enemy it was, so in dungeons the number can still go missing.

## 1

- This is a work in progress. In groups and busy fights, the addon can still mistake other players' hits for yours, so some of your numbers can be wrong or missing, mostly melee hits and misses. If you see it happen, a recording of that fight (`/nsctr record`) helps a lot.
- Type `/nsctr record` to record your combat events, then type it again to stop. Attach the recording to a bug report, so problems in groups, raids, and battlegrounds can be fixed.
- Your damage and your pet's damage now show above enemy nameplates, and so do misses and dodges. Your combat log filter needs to show them.
- Your numbers show the icon of the spell that made them when the addon is sure which spell it was. Your melee hits and misses show the Auto Attack icon, and your pet's show the pet Attack icon. Most procs such as poisons, and your pet's spells, have no icon. A wand's Shoot gets its icon from its second hit, once the addon learns your wand's school, and again from the second hit after you change wands. With "Display Icon Only" on, a hit with no known spell shows its number. To clear what the addon learned, type `/nsctr forget` or press "Forget learned spells" in the Icons options.
- Your and your pet's melee hits use the "Auto Attacks" animations. With "Use Damage Type Color" on, yours show in white and your pet's in orange, as in NameplateSCT, so they no longer look like physical abilities. Once in a while, when you and your pet swing close together, your pet's number can show your colour and icon, or the two numbers can swap them.
- To hide the numbers of some spells, list them in the Filters options, one name or spell ID on each line, and turn on "Enable". Turn on "Inverse Spell Filter" to show only those spells. A spell's name covers all of its ranks. You can also list `melee` for your and your pet's melee hits and misses, `missed` for every miss, or `unknown` for hits whose spell the addon isn't sure of (melee never counts as unknown). Each character keeps its own list.
- In the Filters options, you can also hide numbers on some kinds of enemies: Boss, Rare, Elite, Normal, or Minor (totems and critters). Turn on "Inverse NPC Filter" to show numbers only on the kinds you check. "Enable" turns on both filters, and a number shows only when both let it through. This filter never hides numbers on enemy players. Your NPC choices count for all your characters. Unlike NameplateSCT, there's no list of NPC IDs, since the game hides which NPC is which in instances.
- The game's own damage numbers over the unit you hit are hidden while the addon is on. Turn off "Hide Blizzard Target Text", or the addon, to get them back the way you had them.
- Your numbers no longer go missing when a mob hits a friendly player near you.
- Numbers finish their animation when an enemy's nameplate disappears, so you see your killing blow, even when the game reports it just after the nameplate goes.
- The bottom of the main options page credits NameplateSCT, which this addon is based on.
- If your enemy nameplates are off when you hit something, a chat message tells you which key turns them on, once each time you log in.
- If your combat log filter doesn't send your and your pet's damage and misses, each kind of line in its own colour, or mixes in other players' lines that look like yours, a window offers to fix it with one click and a reload. The fix gives each kind of line in your Combat Log tab its own colour (spells, ticks, melee, shots, misses, heals), so the addon can tell them apart, and it stops the filter showing what others do to you, since those lines would look like yours. Since every filter lacks these colours before the fix, the window shows once for everyone. Until then, the numbers that can show still do.
