# Potent Blox Fruits: changelog

Rollback copies of every build are kept as BloxFruits_deploy_bf<N>.lua (outputs) and in git history. The script before this work is `Potent/bloxfruits_legacy.lua` on the PC and `bf-src/baseline/bf_potent_bloxfruits.lua` here.

## bf-15 / bf-16 (13 Dec 2026)
- **Targets:** players with PvP off (`PvpDisabled`) or in a safe zone (`InSafeZone`) are never targeted and a target who becomes either is dropped on the next pass (0.08 s), locked or not; a rule, not a setting. NPCs unaffected. Checked on the 7 players in the server: the two with PvP off came out "never".
- **Gun M1 aim** has its own switch (Aim page), independent of skill aim.
- **Soru chain** is driven by the server's `LastSoru` stamp on the character, not by the R key. Tried live: 1 press = 1 confirmed flash step = 1 chain; 5 more quick presses on cooldown = 0 more.
- **Page list scrolls** (mouse wheel), content 640 px in a 526 px window at the time of the check.
- **Small fruit panel** restored as part of the menu's ScreenGui: stays with the menu closed, draggable by its top strip, remembers place and visibility, wears the theme (repainted on every theme change), click = switch, right-click = star, Roll and Refresh. Toggle on the Fruits page, key Delete (as in the old script).
- **Nine CokeBoys menu themes** read from its picker and added as presets "CB Gold, CB Ocean, CB Rose, CB Purple, CB Emerald, CB Crimson, CB Ice Blue, CB Teal, CB Sakura" (Blox Fruits build only for now; the shared kit in other scripts is untouched).
- **ESP rebuilt to CokeBoys' layout**, read from its labels: 168 x 26 board 4 studs up, Gotham Bold, header "Name LV.n B:n" with team-coloured name, 120 x 6 bar at y 18 with "n / n HP" inside at 7 px, optional two info lines (race | Ken n/n, distance in studs | PvP state). "Extra info lines" is off to start, as in the user's CokeBoys setup. Text rewritten 4 times a second, bar every pass.

## bf-14 (13 Dec 2026)
USER: "make potent hubs fast attack the same as cokeboys. exact same. i shouldn't have to hold m1 and the range on it should be higher than it currently is."
- Measured with CokeBoys loaded, melee and sword out, M1 untouched, walking backwards from Forest Pirates: it attacks by itself, hits steadily out to 60 studs (4 hits between 60 and 75, none past 76), one hit about every 0.26 s.
- Potent now does the same by default: no M1 needed ("Without holding the button" on), reach 60 (slider to 100), nearest target first. Saved settings are moved over once (BfFastRev 2).
- Same test on Potent: 0 M1 presses, 60 health drops, hits out to 60-64 studs, one about every 0.27 s, 740 of 781 attack calls followed by damage.
- During the comparison the user was moved to a new server while every function of the game's CombatUtil module was wrapped for observation; that wrapping is the likely cause and is not to be repeated.

## bf-10 to bf-13 (13 Dec 2026): the two things that did not work in a real fight
USER: "I tested both NPC aimbot and fast attack in actual combat, and neither works correctly."
- **Skill aim was dead after every reload since bf-4.** The copy being replaced tidied up 0.25 s after being told to go and "restored" the game's Mouse table over the new copy's answer. Now an old copy only removes an answer that is still its own, and the live copy checks four times a second that its answer is in place (log: "putting it back"). Verified in his fight: hundreds of the game's aim reads answered on Forest Pirate with melee, fruit, sword and gun; and by test: the position the tool sends the server (MousePos) equals the target's for Z of fruit, melee, sword and gun.
- Aim stays on a skill while the game still marks you busy with it (an X skill kept sending the pointer after the key was released).
- **Fast attack never sent anything.** The game's SendHitsToServer calls require() inside and refuses under the executor's identity; it is now called as the game (identity 2). Clicking fast counts as holding M1.
- **Fast attack speed.** Measured on the same Forest Pirate: normal and bf-12 = one 2,685 hit every ~0.5 s; CokeBoys every ~0.26 s. CokeBoys was loaded and its traffic recorded: RegisterAttack about every 25 ms with a single argument that is not-a-number. Sending the same (0/0) gave Potent a hit every 0.28 s median, 0.23 fastest; 531 of 588 attack calls were followed by the target losing health.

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

## bf-17 (13 Dec 2026)
- Quick switch panel rebuilt: 280x404, 14 px rows of 30 px, filled star per row (click it or right-click the row), starred rows tinted and on top, the row in use wears an accent bar. Lists: Fruits, Haki, Swords, Guns, Accessories, each switchable ("Lists" on the panel, or Tools > Fruits). Kept on screen whole (the old saved spot hung off the bottom edge).
- Gear: every owned sword/gun/accessory listed (the earlier script listed only game-starred ones; the user has none starred, hence "0 swords and guns"). Stars for these: BfGearFav, starting from the game's stars.
- Inventory re-read every 2 s from the game's local item list; fruits every 45 s.
- First-run migration from Potent/FruitSwitcher.json (panel sections) and backups in BloxFruits/backups.

## bf-18 (13 Dec 2026)
- Auto V4 / Smart V4, Smart V3 by race, unbreakable skills, anti stun, combo escape (Skull Guitar X, Portal X), safe mode. Keys: Auto V4 on/off, Escape now.
- BF.ready fixed: the cooldown attribute is "<Key><Tool>Cooldown" holding the server time it is ready (XGunCooldown), not "GunXCooldown". The Soru chain's "only if ready" check was passing everything before this.
- InCombat is false or a number, never true: the old Smart V3 check (`~= true`) could never pass.

## bf-19 (13 Dec 2026)
- Macro page: 5 slots x 10 steps (weapon+key, Soru, M1, V3, V4), hold, wait, backup skill, copy/paste, F6 start/stop. Steps on cooldown are skipped.
- Camera lock for chosen skills (weapon+key chips, follow time).

## bf-20 (13 Dec 2026)
- Smart V3 runs by itself (Auto V3 no longer has to be on). USER: "since smart v3 is on it should just use smart v3 anyways?"
- Smart observation (own feature, off to start): on in combat or with a fightable player within range, off after 10 calm seconds. Seen live: off with nobody within 9,000 studs, back on 5.6 s after the switch was turned off again.

## bf-21 (13 Dec 2026)
- Smart observation redone to the user's rule: always on; a dodge (KenDodgesLeft drops) -> ken trick (off, 0.1 s, on); damage from a player with observation on and dodges left -> off until 1.5 s without damage. bf-20's range rule removed. Seen live: trick took observation off and back on in 0.1 s (server accepts instant re-enable when it was switched off by the player, unlike a forced DisableKen). The two triggers have not fired in a real fight.

## bf-22 (13 Dec 2026)
- Smart observation rebuilt as prediction (bf-21's toggle-after-dodge and off-after-damage removed; that misread "ken trick"). Enemy casts are identified from their replicated `<Key><Tool>Cooldown` attributes + tool name, and later from learnt cast animations; only moves marked "break" switch observation off (for 1.2 s, extended by further breakers), unknown/dodge moves leave it on. Move table BloxFruits/ken_moves.json: you / wiki / seen. Learns from DisableKen (break) and spent dodges (dodge).
- NOT yet seen working: in 115 s after deploy none of the 3 other players cast anything, so no cast was detected and no switch-off happened. Evidence for the signal: an earlier snapshot showed two players 18,000 studs away with cooldown attributes in the future; own casts set the attribute 0.12 s (Buddy Sword Z) and 0.31 s (Buddy Sword X) after the key.

## bf-23 (14 Dec 2026)
- Soru chain only casts while skill aim is on and has a target (BfSoruNeedTarget, on). USER: "it should not use fruit x unless i am actually aimbotting someone."
