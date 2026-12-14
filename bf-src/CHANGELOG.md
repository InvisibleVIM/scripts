# Potent Blox Fruits: changelog

Rollback copies of every build are kept as BloxFruits_deploy_bf<N>.lua (outputs) and in git history. The script before this work is `Potent/bloxfruits_legacy.lua` on the PC and `bf-src/baseline/bf_potent_bloxfruits.lua` here.

## bf-9
- Auto V3 with "Only in a fight" (Haki page). Not seen firing.
- Bigger hitboxes for gun shots (size, NPCs too, show them). Seen live: another player's root part went to 10 x 10 x 10 and back to its own size when switched off.

## bf-8 (13 Dec 2026, CokeBoys unloaded)
- The earlier Potent tools are now pages of this menu (group "Tools"): Fruits (switcher with stars, roll, stat refund, race reroll), Gear (haki colour, swords, guns, wardrobe), Fishing (Off / Assist / Auto, instant catch, bait stock and crafting), Ship & Sea (auto repair, boat speed, calm weather). Their logic is lifted whole from the old script at build time (bf_legacy_tail.lua + line ranges in build_bf.py); their settings file Potent/FruitSwitcher.json is still used, so the old choices carried over (seen: repair on, boat 250, weather on, fishing Assist, Basic Bait, instant catch; 26 fruits, 22 haki colours read).
- A line in the log once a minute with what ran (aim answers, fast attacks, Soru chains, haki calls).

## bf-5 to bf-7
- Auto Buso waits for the server's answer before doing anything else (it had asked twice and the call is a switch). Seen live: switched off by hand, back on by itself.
- Soru page: cast-after-Soru chain (yours: Fruit X, 0.1 s), Soru aim key (P) and "aim my normal Soru". Seen live: after a flash step the fruit came out and X was pressed (in a safe zone, so the skill itself did not fire).
- Skill keys and R were never seen by bf-4 (the game marks its own bound keys as handled); fixed. Seen live: a Z press is now picked up and released.
- Dash 20 / 35, walk on water, speed x2 and jump 80 all seen applied to the character and put back when switched off.
- Themes: all 16 presets applied in turn with no colour left over from the one before; the theme code is byte-identical in the 13 hub scripts in the repo (BladeBall's theme page differs slightly).

## bf-4 (13 Dec 2026)
- Pages renamed "Dash & Speed" and "Keys": as "Movement" and "Keybinds" they shared names with the Universal pages and did not show in the sidebar.

## bf-3
- Skill aim: a plain `Hit` put back on the game's Mouse table by something else is moved under ours every frame. Checked live: with a fruit out and Z counted as down, 29 of 30 reads of the game's Mouse were on the target; F (on the leave-alone list) read the game's own value; everything was handed back afterwards.

## bf-2
- Skill aim could not start: the Mouse table's metatable is read-only. It is opened for the change and shut again.

## bf-1
- New script on the Potent hub kit (menu, themes, music, settings, Universal tools), built by bf-src/build_bf.py from shell_pre/shell_post + bf_game.lua + bf_pages.lua.
- First settings = the CokeBoys configuration recorded on 13 Dec 2026 (bf-src/baseline).
- Auto Buso, auto observation, dash length, speed multiplier, jump power, walk on water, keep energy full.
- Skill aim (targets: players / NPCs / both; closest / lowest HP / crosshair; distance, switch delay, safe-zone filter, low-level filter, FOV circle or all round, prediction + ping), target lock and next target, camera lock, target line, per-skill leave-alone list, excluded players.
- Fast attack (hold M1, melee or sword; delay, reach, optional no-hold).
- Player labels: name, level, bounty, bounty colours, health bar and numbers, race, observation, distance, safe zone / in combat; layout sliders; distance limit.
- Sky changer (Flaming Sunset), fog removal and FPS cap (Universal's, on by default at 240).
- Keys: G aim, L lock, K next target, N camera lock, H fast attack (P, B, J, F6 kept for features not built yet).
- Everything CokeBoys also does stands back while CokeBoys is loaded with that feature on; its keys are left to it.
- Hub: Blox Fruits added to Potent/PotentHub.lua (game id 994732206; the hub as it was is PotentHub.bf.bak). `Potent/bloxfruits.lua` now starts the new script; the earlier one opens from the Tools page.
