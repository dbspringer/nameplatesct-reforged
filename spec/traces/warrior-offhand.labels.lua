-- Labels for warrior-offhand: the Pairing of each Hit, from the Combat Log File.
-- Made by tools/label-trace.lua. Check each row with `unsure`, correct `line`
-- if needed, then delete `unsure` and run the script with --spells. `spell`
-- is the spell ID of the line's file event, or false for a melee swing.
-- Comments: Hit time, unit, action, amount; the file event that made it; how
-- long before the Hit it came.
return {
	{ hit = 9, line = 8, spell = 20253, unsure = "secret amount" }, -- 14.263 nameplate1 WOUND <secret> <- you: Intercept Stun SPELL_DAMAGE +0.001 s
	{ hit = 16, line = 22, spell = 1323968, unsure = "2 file events fit" }, -- 15.293 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.000 s
	{ hit = 21, line = 17, spell = 1323968, unsure = "Log Line matched by order" }, -- 15.293 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.003 s
	{ hit = 24, line = 14, spell = false, unsure = "secret amount" }, -- 15.695 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.521 s
	{ hit = 26, line = 19, spell = false, unsure = "secret amount" }, -- 15.695 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.404 s
	{ hit = 31, line = 32, spell = 1323968, unsure = "secret amount" }, -- 16.656 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 33, line = 36, spell = false, unsure = "2 file events fit" }, -- 16.901 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE -0.100 s
	{ hit = 39, line = 30, spell = false, unsure = "late by 1.38 s" }, -- 18.028 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.375 s
	{ hit = 41, line = false, unsure = "secret amount" }, -- 18.216 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.598 s
	{ hit = 46, line = 48, spell = 1323968, unsure = "secret amount" }, -- 18.485 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.002 s
	{ hit = 52, line = 44, spell = false, unsure = "secret amount" }, -- 18.879 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.398 s
	{ hit = 57, line = 59, spell = 1323968, unsure = "secret amount" }, -- 19.006 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.002 s
	{ hit = 61, line = false, unsure = "secret amount" }, -- 19.862 player PARRY <secret> <- creature: Strike SPELL_MISSED +0.005 s
	{ hit = 66, line = 65, spell = 6297, unsure = "secret amount" }, -- 19.862 nameplate1 WOUND <secret> <- you: Fiery Blaze SPELL_DAMAGE +0.004 s
	{ hit = 69, line = 71, spell = 1323968, unsure = "secret amount" }, -- 19.862 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 74, line = 55, spell = false, unsure = "late by 1.35 s" }, -- 20.356 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.354 s
	{ hit = 76, line = 64, spell = false, unsure = "secret amount" }, -- 20.602 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.744 s
	{ hit = 78, line = 73, spell = false, unsure = "secret amount" }, -- 20.602 nameplate1 MISS <secret> <- you: swing SWING_MISSED +0.401 s
	{ hit = 85, line = 88, spell = false, unsure = "2 file events fit" }, -- 21.760 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE -0.098 s
	{ hit = 90, line = 82, spell = false, unsure = "late by 1.34 s" }, -- 22.697 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.337 s
	{ hit = 92, line = false, unsure = "secret amount" }, -- 22.815 player PARRY <secret> <- creature: swing SWING_MISSED +0.748 s
	{ hit = 99, line = 95, spell = false, unsure = "2 file events fit" }, -- 23.740 nameplate1 MISS <secret> <- you: swing SWING_MISSED +0.670 s
	{ hit = 101, line = false, unsure = "no file event fits" }, -- 24.784 nameplate1 MISS <secret> <- no file event 
	{ hit = 103, line = false, unsure = "secret amount" }, -- 24.862 player DODGE <secret> <- creature: swing SWING_MISSED +0.597 s
	{ hit = 112, line = 111, spell = 23881, unsure = "on time, of 2 file events" }, -- 25.460 nameplate1 WOUND <secret> <- you: Bloodthirst SPELL_DAMAGE +0.001 s
	{ hit = 114, line = 106, spell = false, unsure = "late by 1.36 s" }, -- 26.285 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.365 s
	{ hit = 116, line = 108, spell = false, unsure = "late by 1.45 s" }, -- 26.765 nameplate1 MISS <secret> <- you: swing SWING_MISSED +1.448 s
	{ hit = 120, line = 122, spell = 1323968, unsure = "secret amount" }, -- 26.803 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.003 s
	{ hit = 123, line = false, unsure = "secret amount" }, -- 27.205 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.726 s
	{ hit = 127, line = 129, spell = 1323968, unsure = "secret amount" }, -- 27.486 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.002 s
	{ hit = 130, line = 119, spell = false, unsure = "late by 1.10 s" }, -- 27.902 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.103 s
	{ hit = 134, line = 136, spell = 1323968, unsure = "secret amount" }, -- 28.403 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.003 s
	{ hit = 137, line = 133, spell = false, unsure = "on time, of 2 file events" }, -- 28.811 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.412 s
	{ hit = 141, line = false, unsure = "secret amount" }, -- 29.413 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.731 s
	{ hit = 146, line = 148, spell = 1680, unsure = "2 file events fit" }, -- 29.426 nameplate1 WOUND <secret> <- you: Whirlwind SPELL_DAMAGE +0.001 s
	{ hit = 149, line = 145, spell = 462891, unsure = "Log Line matched by order" }, -- 29.426 nameplate1 WOUND <secret> <- you: Whirlwind SPELL_DAMAGE +0.002 s
	{ hit = 152, line = 151, spell = 13897, unsure = "Log Line matched by order" }, -- 29.426 nameplate1 WOUND <secret> <- you: Fiery Weapon SPELL_DAMAGE +0.001 s
	{ hit = 156, line = 140, spell = false, unsure = "secret amount" }, -- 30.073 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.925 s
	{ hit = 160, line = false, unsure = "secret amount" }, -- 30.812 player WOUND <secret> <- creature: Strike SPELL_DAMAGE +0.003 s
	{ hit = 162, line = false, unsure = "no file event fits" }, -- 30.812 player WOUND <secret> <- no file event 
	{ hit = 164, line = false, unsure = "no file event fits" }, -- 30.887 nameplate1 WOUND <secret> <- no file event 
	{ hit = 168, line = false, unsure = "no file event fits" }, -- 31.528 nameplate1 WOUND <secret> <- no file event 
	{ hit = 173, line = 172, spell = 23881, unsure = "secret amount" }, -- 32.207 nameplate1 WOUND <secret> <- you: Bloodthirst SPELL_DAMAGE +0.001 s
	{ hit = 177, line = 176, spell = false, unsure = "secret amount" }, -- 33.159 nameplate1 MISS <secret> <- you: swing SWING_MISSED +0.336 s
	{ hit = 181, line = 183, spell = 1323968, unsure = "secret amount" }, -- 33.159 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.002 s
	{ hit = 184, line = false, unsure = "no file event fits" }, -- 33.257 nameplate1 MISS <secret> <- no file event 
	{ hit = 186, line = false, unsure = "no file event fits" }, -- 33.577 nameplate1 MISS <secret> <- no file event 
	{ hit = 188, line = 180, spell = false, unsure = "secret amount" }, -- 33.577 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.422 s
	{ hit = 190, line = false, unsure = "secret amount" }, -- 33.626 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.594 s
	{ hit = 195, line = 194, spell = 13897, unsure = "secret amount" }, -- 34.998 nameplate1 WOUND <secret> <- you: Fiery Weapon SPELL_DAMAGE +0.003 s
	{ hit = 198, line = 200, spell = 1323968, unsure = "2 file events fit" }, -- 34.998 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 204, line = 206, spell = 1323968, unsure = "secret amount" }, -- 34.998 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL -0.002 s
	{ hit = 207, line = 209, spell = 16488, unsure = "secret amount" }, -- 35.118 player HEAL <secret> <- you: Blood Craze SPELL_PERIODIC_HEAL +0.004 s
	{ hit = 210, line = 193, spell = false, unsure = "Log Line matched by order" }, -- 35.490 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.495 s
	{ hit = 213, line = false, unsure = "secret amount" }, -- 35.908 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.605 s
	{ hit = 215, line = 202, spell = false, unsure = "late by 1.35 s" }, -- 36.352 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.354 s
	{ hit = 220, line = 222, spell = 1323968, unsure = "secret amount" }, -- 36.465 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 226, line = 228, spell = 16488, unsure = "secret amount" }, -- 37.087 player HEAL <secret> <- you: Blood Craze SPELL_PERIODIC_HEAL +0.003 s
	{ hit = 229, line = 218, spell = false, unsure = "secret amount" }, -- 37.377 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.915 s
	{ hit = 233, line = 240, spell = 462891, unsure = "2 file events fit" }, -- 37.791 nameplate1 WOUND <secret> <- you: Whirlwind SPELL_DAMAGE +0.001 s
	{ hit = 235, line = 241, spell = 6297, unsure = "Log Line matched by order" }, -- 37.791 nameplate1 WOUND <secret> <- you: Fiery Blaze SPELL_DAMAGE +0.001 s
	{ hit = 237, line = 242, spell = 1680, unsure = "on time, of 3 file events" }, -- 37.791 nameplate1 WOUND <secret> <- you: Whirlwind SPELL_DAMAGE +0.001 s
	{ hit = 244, line = false, unsure = "secret amount" }, -- 38.204 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.728 s
	{ hit = 249, line = 248, spell = 13897, unsure = "secret amount" }, -- 38.305 nameplate1 WOUND <secret> <- you: Fiery Weapon SPELL_DAMAGE +0.003 s
	{ hit = 251, line = 247, spell = false, unsure = "2 file events fit" }, -- 38.502 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.201 s
	{ hit = 253, line = 255, spell = 16488, unsure = "secret amount" }, -- 39.059 player HEAL <secret> <- you: Blood Craze SPELL_PERIODIC_HEAL +0.004 s
	{ hit = 256, line = 243, spell = false, unsure = "late by 1.33 s" }, -- 39.219 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.334 s
	{ hit = 261, line = false, unsure = "no file event fits" }, -- 39.480 nameplate1 WOUND <secret> <- no file event 
	{ hit = 265, line = 267, spell = 1323968, unsure = "secret amount" }, -- 39.601 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.002 s
	{ hit = 268, line = false, unsure = "secret amount" }, -- 39.726 player PARRY <secret> <- creature: Strike SPELL_MISSED +0.003 s
	{ hit = 270, line = 264, spell = false, unsure = "secret amount" }, -- 40.161 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.564 s
	{ hit = 274, line = 260, spell = 23881, unsure = "secret amount" }, -- 40.241 nameplate1 WOUND <secret> <- you: Bloodthirst SPELL_DAMAGE +0.762 s
	{ hit = 276, line = 273, spell = false, unsure = "late by 1.04 s" }, -- 41.193 nameplate1 MISS <secret> <- you: swing SWING_MISSED +1.036 s
	{ hit = 281, line = 283, spell = 1323968, unsure = "secret amount" }, -- 41.495 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 286, line = 288, spell = 1323968, unsure = "secret amount" }, -- 42.312 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.002 s
	{ hit = 289, line = 279, spell = false, unsure = "secret amount" }, -- 42.327 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.835 s
	{ hit = 291, line = false, unsure = "secret amount" }, -- 42.592 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.736 s
	{ hit = 295, line = 285, spell = false, unsure = "late by 1.07 s" }, -- 43.378 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.070 s
	{ hit = 297, line = 294, spell = false, unsure = "secret amount" }, -- 44.216 nameplate1 MISS <secret> <- you: swing SWING_MISSED +0.851 s
	{ hit = 302, line = 301, spell = 13897, unsure = "secret amount" }, -- 44.385 nameplate1 WOUND <secret> <- you: Fiery Weapon SPELL_DAMAGE +0.002 s
	{ hit = 305, line = 307, spell = 1323968, unsure = "secret amount" }, -- 44.489 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 308, line = false, unsure = "secret amount" }, -- 44.865 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.737 s
	{ hit = 313, line = 315, spell = 1323968, unsure = "secret amount" }, -- 45.188 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 317, line = 300, spell = false, unsure = "late by 1.14 s" }, -- 45.522 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.140 s
	{ hit = 322, line = 321, spell = 23881, unsure = "secret amount" }, -- 46.016 nameplate1 WOUND <secret> <- you: Bloodthirst SPELL_DAMAGE +0.000 s
	{ hit = 325, line = 324, spell = 13897, unsure = "secret amount" }, -- 46.016 nameplate1 WOUND <secret> <- you: Fiery Weapon SPELL_DAMAGE -0.001 s
	{ hit = 330, line = 332, spell = 1323968, unsure = "secret amount" }, -- 46.522 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 333, line = 311, spell = false, unsure = "late by 1.47 s" }, -- 46.659 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.474 s
	{ hit = 337, line = 339, spell = 1323968, unsure = "secret amount" }, -- 46.799 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 340, line = false, unsure = "secret amount" }, -- 46.859 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.603 s
	{ hit = 342, line = 328, spell = false, unsure = "late by 1.15 s" }, -- 47.565 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.154 s
	{ hit = 344, line = 336, spell = false, unsure = "secret amount" }, -- 47.565 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.769 s
	{ hit = 349, line = 354, spell = 1680, unsure = "2 file events fit" }, -- 47.799 nameplate1 WOUND <secret> <- you: Whirlwind SPELL_DAMAGE +0.000 s
	{ hit = 352, line = 351, spell = 6297, unsure = "Log Line matched by order" }, -- 47.799 nameplate1 WOUND <secret> <- you: Fiery Blaze SPELL_DAMAGE +0.001 s
	{ hit = 355, line = 348, spell = 462891, unsure = "Log Line matched by order" }, -- 47.799 nameplate1 WOUND <secret> <- you: Whirlwind SPELL_DAMAGE +0.001 s
	{ hit = 357, line = 359, spell = 1323968, unsure = "secret amount" }, -- 47.799 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL -0.001 s
	{ hit = 365, line = 361, spell = false, unsure = "secret amount" }, -- 48.532 nameplate1 DODGE <secret> <- you: swing SWING_MISSED +0.375 s
	{ hit = 367, line = false, unsure = "secret amount" }, -- 49.133 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.596 s
	{ hit = 369, line = 363, spell = false, unsure = "secret amount" }, -- 49.247 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.958 s
	{ hit = 373, line = 375, spell = 1323968, unsure = "secret amount" }, -- 49.753 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.002 s
	{ hit = 379, line = 381, spell = 1323968, unsure = "secret amount" }, -- 49.876 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.002 s
	{ hit = 382, line = 372, spell = false, unsure = "secret amount" }, -- 50.273 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.636 s
	{ hit = 384, line = false, unsure = "secret amount" }, -- 50.739 player WOUND <secret> <- creature: Strike SPELL_DAMAGE +0.003 s
	{ hit = 386, line = false, unsure = "no file event fits" }, -- 50.739 player WOUND <secret> <- no file event 
	{ hit = 388, line = 377, spell = false, unsure = "late by 1.24 s" }, -- 50.996 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.243 s
	{ hit = 394, line = 396, spell = 1323968, unsure = "secret amount" }, -- 51.192 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 399, line = 392, spell = false, unsure = "secret amount" }, -- 51.719 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.530 s
	{ hit = 404, line = 398, spell = false, unsure = "late by 1.21 s" }, -- 52.723 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.206 s
	{ hit = 410, line = 402, spell = false, unsure = "secret amount" }, -- 53.439 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.812 s
	{ hit = 412, line = false, unsure = "secret amount" }, -- 53.592 player DODGE <secret> <- creature: swing SWING_MISSED +0.727 s
	{ hit = 417, line = 416, spell = 23881, unsure = "secret amount" }, -- 53.863 nameplate1 MISS <secret> <- you: Bloodthirst SPELL_MISSED +0.001 s
	{ hit = 421, line = 408, spell = false, unsure = "late by 1.07 s" }, -- 54.240 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.067 s
	{ hit = 425, line = 420, spell = false, unsure = "secret amount" }, -- 54.958 nameplate1 PARRY <secret> <- you: swing SWING_MISSED +0.883 s
	{ hit = 427, line = false, unsure = "secret amount" }, -- 55.213 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.713 s
	{ hit = 431, line = 433, spell = 1323968, unsure = "secret amount" }, -- 55.521 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 437, line = 436, spell = 1680, unsure = "secret amount" }, -- 55.865 nameplate1 PARRY <secret> <- you: Whirlwind SPELL_MISSED +0.000 s
	{ hit = 440, line = 439, spell = 462891, unsure = "secret amount" }, -- 55.865 nameplate1 WOUND <secret> <- you: Whirlwind SPELL_DAMAGE +0.000 s
	{ hit = 442, line = 444, spell = 1323968, unsure = "secret amount" }, -- 55.865 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL -0.002 s
	{ hit = 445, line = false, unsure = "no file event fits" }, -- 56.705 nameplate1 MISS <secret> <- no file event 
	{ hit = 449, line = 451, spell = 1323968, unsure = "secret amount" }, -- 56.801 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 452, line = false, unsure = "secret amount" }, -- 56.900 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.595 s
	{ hit = 456, line = 458, spell = 1323968, unsure = "secret amount" }, -- 57.248 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.001 s
	{ hit = 459, line = false, unsure = "no file event fits" }, -- 57.477 nameplate1 WOUND <secret> <- no file event 
	{ hit = 463, line = 455, spell = false, unsure = "late by 1.23 s" }, -- 58.474 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.228 s
	{ hit = 467, line = 466, spell = 11608, unsure = "secret amount" }, -- 58.474 nameplate1 WOUND <secret> <- you: Cleave SPELL_DAMAGE +0.001 s
	{ hit = 470, line = 472, spell = 1323968, unsure = "secret amount" }, -- 58.474 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL -0.001 s
	{ hit = 476, line = 474, spell = false, unsure = "secret amount" }, -- 58.950 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.276 s
	{ hit = 478, line = false, unsure = "no file event fits" }, -- 59.194 nameplate1 WOUND <secret> <- no file event 
	{ hit = 480, line = false, unsure = "secret amount" }, -- 59.194 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.719 s
	{ hit = 485, line = 484, spell = 23881, unsure = "on time, of 3 file events" }, -- 60.076 nameplate1 WOUND <secret> <- you: Bloodthirst SPELL_DAMAGE +0.001 s
	{ hit = 490, line = 489, spell = 6297, unsure = "secret amount" }, -- 60.076 nameplate1 WOUND <secret> <- you: Fiery Blaze SPELL_DAMAGE -0.001 s
	{ hit = 496, line = 493, spell = false, unsure = "2 file events fit" }, -- 60.702 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.624 s
	{ hit = 498, line = 488, spell = false, unsure = "secret amount" }, -- 60.953 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.877 s
	{ hit = 500, line = false, unsure = "secret amount" }, -- 61.304 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.596 s
	{ hit = 505, line = 507, spell = 1323968, unsure = "secret amount" }, -- 61.556 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL -0.001 s
	{ hit = 510, line = 512, spell = 1323968, unsure = "secret amount" }, -- 61.783 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.000 s
	{ hit = 513, line = false, unsure = "no file event fits" }, -- 62.017 nameplate1 WOUND <secret> <- no file event 
	{ hit = 515, line = 503, spell = false, unsure = "late by 1.26 s" }, -- 62.811 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.257 s
	{ hit = 520, line = 519, spell = 6297, unsure = "secret amount" }, -- 62.927 nameplate1 WOUND <secret> <- you: Fiery Blaze SPELL_DAMAGE +0.002 s
	{ hit = 523, line = 525, spell = 1323968, unsure = "secret amount" }, -- 63.018 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.002 s
	{ hit = 528, line = false, unsure = "secret amount" }, -- 63.514 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.590 s
	{ hit = 530, line = 527, spell = false, unsure = "2 file events fit" }, -- 63.610 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.098 s
	{ hit = 533, line = 535, spell = 1323968, unsure = "secret amount" }, -- 63.619 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.002 s
	{ hit = 536, line = 518, spell = false, unsure = "late by 1.41 s" }, -- 64.332 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +1.408 s
	{ hit = 543, line = 542, spell = 462891, unsure = "secret amount" }, -- 64.959 nameplate1 WOUND <secret> <- you: Whirlwind SPELL_DAMAGE +0.000 s
	{ hit = 546, line = 545, spell = 1680, unsure = "secret amount" }, -- 64.959 nameplate1 WOUND <secret> <- you: Whirlwind SPELL_DAMAGE -0.001 s
	{ hit = 548, line = 550, spell = 1323968, unsure = "2 file events fit" }, -- 64.959 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL -0.001 s
	{ hit = 551, line = 553, spell = 1323968, unsure = "secret amount" }, -- 64.959 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL -0.002 s
	{ hit = 554, line = false, unsure = "secret amount" }, -- 65.117 player WOUND <secret> <- creature: Strike SPELL_DAMAGE +0.002 s
	{ hit = 556, line = false, unsure = "no file event fits" }, -- 65.117 player WOUND <secret> <- no file event 
	{ hit = 560, line = false, unsure = "no file event fits" }, -- 65.584 nameplate1 WOUND <secret> <- no file event 
	{ hit = 564, line = 539, spell = false, unsure = "late by 1.45 s" }, -- 66.308 nameplate1 DODGE <secret> <- you: swing SWING_MISSED +1.449 s
	{ hit = 569, line = 568, spell = 23881, unsure = "secret amount" }, -- 66.648 nameplate1 WOUND <secret> <- you: Bloodthirst SPELL_DAMAGE +0.000 s
	{ hit = 571, line = false, unsure = "secret amount" }, -- 67.097 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.730 s
	{ hit = 576, line = 578, spell = 1323968, unsure = "secret amount" }, -- 67.248 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.000 s
	{ hit = 579, line = false, unsure = "no file event fits" }, -- 67.382 nameplate1 PARRY <secret> <- no file event 
	{ hit = 584, line = 586, spell = 1323968, unsure = "secret amount" }, -- 67.869 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.000 s
	{ hit = 588, line = false, unsure = "no file event fits" }, -- 68.103 nameplate1 WOUND <secret> <- no file event 
	{ hit = 593, line = 582, spell = false, unsure = "2 file events fit" }, -- 68.184 nameplate1 WOUND <secret> <- you: swing SWING_DAMAGE +0.317 s
	{ hit = 595, line = 597, spell = 1323968, unsure = "secret amount" }, -- 68.184 player HEAL <secret> <- you: Gore Drinker SPELL_HEAL +0.000 s
	{ hit = 598, line = false, unsure = "secret amount" }, -- 69.370 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.736 s
	{ hit = 600, line = 592, spell = 1715, unsure = "late by 1.21 s" }, -- 69.398 nameplate1 WOUND <secret> <- you: Hamstring SPELL_DAMAGE +1.214 s
	{ hit = 602, line = false, unsure = "no file event fits" }, -- 70.536 nameplate1 WOUND <secret> <- no file event 
	{ hit = 604, line = false, unsure = "secret amount" }, -- 71.438 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.597 s
	{ hit = 608, line = false, unsure = "secret amount" }, -- 73.775 player WOUND <secret> <- creature: swing SWING_DAMAGE +0.728 s
}

-- Log Lines with no Hit:
-- line 4 at 13.564 <- you:  SPELL_ENERGIZE
-- line 12 at 14.656 <- you:  SPELL_PERIODIC_ENERGIZE
-- line 15 at 15.293 <- you:  SPELL_ENERGIZE
-- line 20 at 15.293 <- you:  SPELL_ENERGIZE
-- line 23 at 15.572 <- you:  SPELL_PERIODIC_ENERGIZE
-- line 28 at 16.656 <- you:  SPELL_PERIODIC_ENERGIZE
-- line 37 at 17.005 <- you:  SPELL_ENERGIZE
-- line 38 at 17.620 <- you:  SPELL_PERIODIC_ENERGIZE
-- line 45 at 18.485 <- you:  SPELL_ENERGIZE
-- line 51 at 18.651 <- you:  SPELL_PERIODIC_ENERGIZE
-- line 56 at 19.006 <- you:  SPELL_ENERGIZE
-- line 60 at 19.653 <- you:  SPELL_PERIODIC_ENERGIZE
-- line 68 at 19.862 <- you:  SPELL_ENERGIZE
-- line 80 at 20.666 <- you:  SPELL_PERIODIC_ENERGIZE
-- line 83 at 21.364 <- you:  SPELL_ENERGIZE
-- line 84 at 21.659 <- you:  SPELL_PERIODIC_ENERGIZE
-- line 89 at 22.650 <- you:  SPELL_PERIODIC_ENERGIZE
-- line 97 at 23.074 <- you: swing SWING_MISSED
-- line 98 at 23.649 <- you:  SPELL_PERIODIC_ENERGIZE
-- line 126 at 27.486 <- you: swing SWING_DAMAGE
-- line 155 at 29.849 <- you: swing SWING_DAMAGE
-- line 159 at 30.812 <- you: swing SWING_MISSED
-- line 167 at 31.285 <- you: swing SWING_MISSED
-- line 197 at 34.998 <- you:  SPELL_ENERGIZE
-- line 203 at 34.998 <- you:  SPELL_ENERGIZE
-- line 219 at 36.465 <- you:  SPELL_ENERGIZE
-- line 224 at 36.665 <- you: swing SWING_DAMAGE
-- line 225 at 36.665 <- you:  SPELL_ENERGIZE
-- line 280 at 41.495 <- you:  SPELL_ENERGIZE
-- line 304 at 44.489 <- you:  SPELL_ENERGIZE
-- line 312 at 45.188 <- you:  SPELL_ENERGIZE
-- line 329 at 46.522 <- you:  SPELL_ENERGIZE
-- line 364 at 48.292 <- you:  SPELL_ENERGIZE
-- line 378 at 49.876 <- you:  SPELL_ENERGIZE
-- line 393 at 51.192 <- you:  SPELL_ENERGIZE
-- line 403 at 52.630 <- you:  SPELL_ENERGIZE
-- line 409 at 53.176 <- you:  SPELL_ENERGIZE
-- line 424 at 54.838 <- you: swing SWING_MISSED
-- line 430 at 55.521 <- you: swing SWING_DAMAGE
-- line 448 at 56.801 <- you: swing SWING_DAMAGE
-- line 469 at 58.474 <- you:  SPELL_ENERGIZE
-- line 475 at 58.676 <- you:  SPELL_ENERGIZE
-- line 494 at 60.076 <- you:  SPELL_ENERGIZE
-- line 495 at 60.076 <- you:  SPELL_ENERGIZE
-- line 504 at 61.556 <- you:  SPELL_ENERGIZE
-- line 509 at 61.783 <- you: swing SWING_DAMAGE
-- line 522 at 63.018 <- you:  SPELL_ENERGIZE
-- line 532 at 63.619 <- you:  SPELL_ENERGIZE
-- line 559 at 65.584 <- you: swing SWING_MISSED
-- line 563 at 66.257 <- you: swing SWING_DAMAGE
-- line 574 at 67.248 <- you: swing SWING_DAMAGE
-- line 575 at 67.248 <- you:  SPELL_ENERGIZE
-- line 583 at 67.869 <- you:  SPELL_ENERGIZE
