# Potent Blox Fruits: changelog

Rollback copies of every build are kept as BloxFruits_deploy_bf<N>.lua (outputs) and in git history. The script before this work is `Potent/bloxfruits_legacy.lua` on the PC and `bf-src/baseline/bf_potent_bloxfruits.lua` here.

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
