# Potent Blox Fruits vs CokeBoys: where each feature stands (bf-19, 13 Dec 2026)

Levels: **verified** = seen doing its job live; **checked** = its mechanism was exercised live but not in real play; **built** = written from the game's code, not yet run for real (CokeBoys was loaded and doing the same job, so ours stood back); **not built**.

| CokeBoys feature | Potent | Level |
|---|---|---|
| Player ESP (name, level, bounty, colours, health, race, observation, distance, PvP state, layout, distance limit) | Visuals | verified (7 players labelled beside CokeBoys' own) |
| Skill aimbot: targeting, priority, distance, switch delay, safe-zone filter, low-level filter, FOV / 360, prediction + auto | Aim | verified on NPCs in the user's fight (aim reads answered with melee, fruit, sword, gun; position sent to the server = target). Not yet judged on moving players (prediction) |
| Skill blacklist, exclude targets | Skills | checked (F left alone in the same test) |
| Target lock, target swap, target line, FOV circle | Aim / Keys | built |
| CamLock permanent | Aim | built |
| CamLock skill-specific | Aim | built (chosen weapon+key list, one follow time for all; CokeBoys has a time per skill). Not seen in play |
| Auto Buso | Haki | verified (turned off by hand, came back by itself) |
| Auto Observation | Haki | built; was already on, so its switch-on has not been seen |
| Dash boost, speed boost, jump boost, walk on water | Dash & Speed / Haki | checked (values seen on the character and restored; distance not measured) |
| Infinite energy | Haki | built |
| Fast attack | Combat | verified against CokeBoys on the same NPCs: no M1 needed, reach 60 (CokeBoys: 60 steadily, rare hits to 75), a hit every 0.27 s (CokeBoys 0.26 s) |
| Sky changer | Visuals | built, one preset (Flaming Sunset) of 13 |
| No fog, FPS cap, anti-AFK | Visuals / Universal | Universal's own, already in use in other scripts |
| Keybinds G L K N H | Keys | built (left to CokeBoys while it is loaded) |
| Soru -> skill chain (you have this ON: Fruit X) | Soru | verified to fire once per server-confirmed flash step and not on failed presses; the Fruit X landing itself not yet seen outside a safe zone |
| Soru aimbot (key P, aim normal Soru) | Soru | built |
| Auto V3 / Smart V3 | Haki | built; Smart now times by race (attack races: in combat with a player within 120; Fishman/Cyborg: right after a hit; Mink/Skypiea: in combat). CokeBoys' own timing is closed code. Not seen in a fight |
| Auto V4 / Smart V4 | Haki | built from the Awakening tool's own code (RemoteFunction:InvokeServer(true) with the game's own checks). "Transform now" answered "meter" with an empty meter (checked). No transformation seen yet: meter was 0 |
| Unbreakable skills | Haki | checked (UnbreakableAll goes on and back off; the game reads it in MovesetClientRunner). Not seen holding a skill through a hit |
| Anti stun | Haki | checked (a stun value put on the character was cleared at once). Not seen against a real stun |
| Anti combo (CokeBoys: Portal X Escape; user had it ON) | Haki: Combo escape | checked: escape cast Skull Guitar X for real (XGunCooldown moved 12.6 s ahead, a second call refused as "nothing ready"). The trigger (stunned by a player / fast damage) has NOT been seen in a real combo. Portal X path built, untested (Lightning eaten) |
| Infinite air jump, hold-space air jump, super jump | - | not built (Universal has infinite jump) |
| Glitches: Skull Guitar momentum, Diamond M1, Sanguine Z boost, ragdoll after skill / fruit M1 | - | not built |
| Buddy Sword / Spider C accuracy, ability range check | - | not built |
| Hitbox expander (size, NPCs, show) | Combat | checked (a player's root seen grown and restored; no shot fired) |
| Smart macro builder | Macro | verified for casting: a 2-step test slot cast Gun X and Melee Z for real (both cooldowns moved). 5 slots x 10 steps, hold, wait, backup skill, Soru/M1/V3/V4 steps, copy/paste a slot, key F6. Missing vs CokeBoys: ability triggers, block-M1, jumps between steps, on-screen launcher, its share-code format |
| On-screen buttons (mobile), button colours | - | not built (PC only for now) |
| Skin changer (effect recolour) | - | not built |
| Shop: reset stats, reroll race, fruit gacha roll | Fruits | moved into the menu; data read live (26 fruits), buttons not pressed |
| Shop: Ghoul/Cyborg switch, auto roll + auto store | - | not built |
| Client: fake Korblox/headless, game font, wide view, stretched resolution | - | not built (Universal has field of view) |
| Server hop (region, minimum bounty), team join, auto load after teleport | hub re-runs after teleport | hop and team not built |
| Safe mode (escape at low health) | Haki | built (same escape skills, once under the line); not seen |
| Session info, active feature list, status overlay, streamer mode, FPS/ping | Universal has FPS/ping | rest not built |
| FFlags editor, config profiles/share codes, languages, inventory hotbar order | settings autosave only | not built |
| FPS booster, hide Control / V4 effects, walk on lava, no camera shake, no music | Universal has no shadows/particles/steady camera | rest not built |

Kept from the earlier Potent script (CokeBoys has none of these): fruit switcher with variants, quick panel, auto repair minigame, perfect fishing, bait crafting, boat speed, weather suppression. They are pages of the menu now (Fruits, Gear, Fishing, Ship & Sea) and keep their old settings file; loops start without error, none exercised at sea yet.

## Earlier Potent script (bf-17/18)

| Earlier feature / setting | Now | Level |
|---|---|---|
| Fruit favourites (13) and haki favourites (5) from Potent/FruitSwitcher.json | same file, same lists | verified (panel shows them starred on top; haki: Dragon, Kitsune, Pure Red, Snow White, Winter Sky) |
| Swords / guns / wardrobe lists (old: only items starred in the game's inventory) | every owned sword (40), gun (14), accessory (77); game stars carried as stars (8 accessories) | verified by count; equip from the panel not yet clicked |
| Quick panel sections (quickSections = Fruits) | BfQuick* switches, first value from that file | verified (Fruits on, rest off) |
| Quick panel key Delete, position, hidden | BfKeyQuick / BfQuickX,Y / BfQuick | carried |
| autoRepair, boatSpeed 250 + on, disableWeather, fishMode Assist, instantCatch, autoBuyBait Basic Bait, lastHaki | read from and written to the same file | verified values at load (bf-9) |
| Backups | BloxFruits/backups/*.before-bf17 (both Potent files, BloxFruits settings, both CokeBoys configs) | verified present |
