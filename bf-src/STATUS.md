# Potent Blox Fruits vs CokeBoys: where each feature stands (bf-4, 13 Dec 2026)

Levels: **verified** = seen doing its job live; **checked** = its mechanism was exercised live but not in real play; **built** = written from the game's code, not yet run for real (CokeBoys was loaded and doing the same job, so ours stood back); **not built**.

| CokeBoys feature | Potent | Level |
|---|---|---|
| Player ESP (name, level, bounty, colours, health, race, observation, distance, PvP state, layout, distance limit) | Visuals | verified (7 players labelled beside CokeBoys' own) |
| Skill aimbot: targeting, priority, distance, switch delay, safe-zone filter, low-level filter, FOV / 360, prediction + auto | Aim | checked (reads of the game's Mouse land on the target with a skill key down; no skill fired at a player yet) |
| Skill blacklist, exclude targets | Skills | checked (F left alone in the same test) |
| Target lock, target swap, target line, FOV circle | Aim / Keys | built |
| CamLock permanent | Aim | built |
| CamLock skill-specific (per-skill tracking times) | - | not built |
| Auto Buso, Auto Observation | Haki | built (the game calls they use were found live) |
| Dash boost, speed boost, jump boost, walk on water, infinite energy | Dash & Speed / Haki | built |
| Fast attack | Combat | built; what CokeBoys really sends per attack has NOT been observed yet |
| Sky changer | Visuals | built, one preset (Flaming Sunset) of 13 |
| No fog, FPS cap, anti-AFK | Visuals / Universal | Universal's own, already in use in other scripts |
| Keybinds G L K N H | Keys | built (left to CokeBoys while it is loaded) |
| Soru aimbot, Soru -> skill macro (you have this ON: Fruit X) | - | not built |
| Auto V3 / Smart V3 (you have Smart V3 on), Auto V4 / Smart V4 | - | not built |
| Unbreakable skills, anti stun, anti combo (Portal X) | - | not built |
| Infinite air jump, hold-space air jump, super jump | - | not built (Universal has infinite jump) |
| Glitches: Skull Guitar momentum, Diamond M1, Sanguine Z boost, ragdoll after skill / fruit M1 | - | not built |
| Buddy Sword / Spider C accuracy, ability range check | - | not built |
| Hitbox expander (gun M1) | - | not built |
| Smart macro builder (5 slots, blocks, backup skills, triggers, import/export) | - | not built |
| On-screen buttons (mobile), button colours | - | not built (PC only for now) |
| Skin changer (effect recolour) | - | not built |
| Shop: reset stats, reroll race, Ghoul/Cyborg, fruit gacha auto roll/store | Tools (earlier script) | the earlier Potent script has stat refund, race reroll and gacha; not yet moved into the new menu |
| Client: fake Korblox/headless, game font, wide view, stretched resolution | - | not built (Universal has field of view) |
| Server hop (region, minimum bounty), team join, auto load after teleport | hub re-runs after teleport | hop and team not built |
| Safe mode (escape at low health) | - | not built |
| Session info, active feature list, status overlay, streamer mode, FPS/ping | Universal has FPS/ping | rest not built |
| FFlags editor, config profiles/share codes, languages, inventory hotbar order | settings autosave only | not built |
| FPS booster, hide Control / V4 effects, walk on lava, no camera shake, no music | Universal has no shadows/particles/steady camera | rest not built |

Kept from the earlier Potent script (CokeBoys has none of these): fruit switcher with variants, quick panel, auto repair minigame, perfect fishing, bait crafting, boat speed, weather suppression. They run from the Tools page in their own windows until ported.
