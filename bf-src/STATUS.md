# Potent Blox Fruits vs CokeBoys: where each feature stands (bf-16, 13 Dec 2026)

Levels: **verified** = seen doing its job live; **checked** = its mechanism was exercised live but not in real play; **built** = written from the game's code, not yet run for real (CokeBoys was loaded and doing the same job, so ours stood back); **not built**.

| CokeBoys feature | Potent | Level |
|---|---|---|
| Player ESP (name, level, bounty, colours, health, race, observation, distance, PvP state, layout, distance limit) | Visuals | verified (7 players labelled beside CokeBoys' own) |
| Skill aimbot: targeting, priority, distance, switch delay, safe-zone filter, low-level filter, FOV / 360, prediction + auto | Aim | verified on NPCs in the user's fight (aim reads answered with melee, fruit, sword, gun; position sent to the server = target). Not yet judged on moving players (prediction) |
| Skill blacklist, exclude targets | Skills | checked (F left alone in the same test) |
| Target lock, target swap, target line, FOV circle | Aim / Keys | built |
| CamLock permanent | Aim | built |
| CamLock skill-specific (per-skill tracking times) | - | not built |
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
| Auto V3 / Smart V3 | Haki | built (Smart = only while in combat; CokeBoys' race-specific timing is unknown) |
| Auto V4 / Smart V4 | - | not built |
| Unbreakable skills, anti stun, anti combo (Portal X) | - | not built |
| Infinite air jump, hold-space air jump, super jump | - | not built (Universal has infinite jump) |
| Glitches: Skull Guitar momentum, Diamond M1, Sanguine Z boost, ragdoll after skill / fruit M1 | - | not built |
| Buddy Sword / Spider C accuracy, ability range check | - | not built |
| Hitbox expander (size, NPCs, show) | Combat | checked (a player's root seen grown and restored; no shot fired) |
| Smart macro builder (5 slots, blocks, backup skills, triggers, import/export) | - | not built |
| On-screen buttons (mobile), button colours | - | not built (PC only for now) |
| Skin changer (effect recolour) | - | not built |
| Shop: reset stats, reroll race, fruit gacha roll | Fruits | moved into the menu; data read live (26 fruits), buttons not pressed |
| Shop: Ghoul/Cyborg switch, auto roll + auto store | - | not built |
| Client: fake Korblox/headless, game font, wide view, stretched resolution | - | not built (Universal has field of view) |
| Server hop (region, minimum bounty), team join, auto load after teleport | hub re-runs after teleport | hop and team not built |
| Safe mode (escape at low health) | - | not built |
| Session info, active feature list, status overlay, streamer mode, FPS/ping | Universal has FPS/ping | rest not built |
| FFlags editor, config profiles/share codes, languages, inventory hotbar order | settings autosave only | not built |
| FPS booster, hide Control / V4 effects, walk on lava, no camera shake, no music | Universal has no shadows/particles/steady camera | rest not built |

Kept from the earlier Potent script (CokeBoys has none of these): fruit switcher with variants, quick panel, auto repair minigame, perfect fishing, bait crafting, boat speed, weather suppression. They are pages of the menu now (Fruits, Gear, Fishing, Ship & Sea) and keep their old settings file; loops start without error, none exercised at sea yet.
