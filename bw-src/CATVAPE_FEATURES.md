# CatVape BedWars: feature checklist

Source read: the files CatVape saved to `catvape/` in the Potassium workspace on 18 Dec 2026 (commit `19f6dfc6`), staged through `TwentyOne/cv/`.
Extracted by script (`cvwork/extract.py`, `gen_md.py` in the cloud workspace; re-create from this description if lost: split `games/bedwars.luau` at each `"[catvape] <path> failed to load"` marker, parse every `CreateModule{}` and `Create<Option>{}` table).

## What could and could not be read

| File | Size | State |
|---|---|---|
| `init.lua`, `main.lua`, `main.luau` | 1–4 KB | Plain Luau. Loader: updates files from api.catvape.dev, queues itself on teleport, runs `games/bedwars.luau`, and `games/bedwars-premium.luau` only when the licence says Premium. |
| `games/bedwars.luau` | 2.33 MB, 12,413 lines | **Minified, not scrambled**: local names are replaced by letters and the whole thing is one bundle, but strings, option tables and game calls are intact. Everything below comes from it. Options and defaults were read for all of it by script; the code of each feature is read by hand as it is rebuilt (5 so far). |
| `games/bedwars-premium.luau` | 1.63 MB | **Scrambled (Luraph v15.2, a bytecode VM). Nothing in it could be read**: no feature names, no options. Whatever the premium tier adds is missing from this list. |
| `kitskins.pack` | 570 KB | Data for KitSkinChanger (one JSON index line + zstd/base64 blueprints). Not opened. |
| `dropdown/profiles/*.json`, `preset.json`, `gui.json` | — | Saved settings (which switches are on in each shipped profile). `default.json` staged, not yet used: defaults below are the ones in the code. |
| `assets/`, `ui/` | — | Images, fonts, sounds for their menu. Not needed. |

Also inside `bedwars.luau` and NOT features: their menu library ("dropdown" UI, 59 settings of its own), notification/profile system, a kit-skin model builder, texture-pack and shader engines (120–170 KB each).

## Legend

- `[ ]` not built · `[~]` built, not yet seen working in a match · `[x]` built and seen working in a match · `[-]` will not be rebuilt (reason given)
- "What" is their tooltip. "Uses" = game objects and names the code touches (found by script, a hint, not a description).
- "Method" is written by hand when the feature is read and rebuilt.
- Range sliders ("from–to") in their menu become two sliders in ours until the hub UI has a range slider.
- Their per-feature keybind (every module can be bound to a key) is not listed per feature: no default keys are set in the code.

## Progress

- 18 Dec: bw-10: Sprint, Velocity, Reach, NoSlow, KeepSprint built (`bw-src/bw_modules.lua`), checked in the lobby only.
- 18 Dec: bw-11: Reach got the hit-registration step; first match test (solo queue via `QueueController:joinQueue("bedwars_to1")`). Sprint, Velocity, Reach seen working; NoSlow, KeepSprint ran without error but their trigger did not come up.
- 18 Dec: bw-12..14: AutoClicker, TriggerBot, SilentAura seen working in matches; AimAssist ran, effect unmeasured; HitregAdjuster deferred (needs their timing library read); SilentAim moved to the projectile batch. Lobby AutoQueue (Utility, Lobby) works: used for every test match.
- 18 Dec: bw-15/16: Speed, Fly, FastBreak, CannonSpeed, AntiVoidFlag built; test driver `BW.drive.toEnemy(gap, seconds)` flies to the nearest enemy (USER 13:17: make test conditions happen). Fly seen working; the others partly (see each).
- 18 Dec: bw-17: HighJump, InfiniteJump, HitBoxes; `BW.buy(itemType)` (the shop's own `BedwarsPurchaseItem` call) and `BW.drive.toPoint`. AntiFall and InfiniteFly are next (not read yet).
- 18 Dec: bw-18: NoFall (Blatant mode) seen working; Spider built but did not climb in its first test. Iron collected by flying to an `ItemDrops` iron (x30); buy still unproven (died before the purchase).
- 18 Dec: bw-20: Scaffold seen working; `BW.buy` proven (wool_white bought with collected iron).
- 18 Dec: bw-27..31: Killaura seen working (Winstreak 1v1); AntiSuffocate, AutoVoidDrop, PickUpRange, Anti-AFK, InfiniteKrystal built, none proven yet.
- 18 Dec 14:32: private custom match (USER showed the Custom > Create a Game menu) is now the no-opponent test place: `BW.customCreate` / `BW.customStart` (bw-32).
- 18 Dec: bw-34: FastProxPrompt, PromptExtender (seen working), PhasePlace, PhaseMine, FastConsume; PickUpRange and AutoVoidDrop seen working in the private match.
- 18 Dec: bw-35/36: ChestSteal, AutoChestSplit (seen working).
- 18 Dec: bw-37..40: AutoBuy, AutoTool (seen working), ArmorSwitch (off only), AutoSteal, AutoConsume (built).
- 18 Dec: bw-43..47: AutoBank, AutoHotbar, Nuker (seen working); ArmorSwitch fixed (bw-42).
- 18 Dec: bw-48: BedAssist, BedProtector, Block-In (seen working), CrosshairPlace (phone feature, wraps run), AutoFish (kit not owned).
- USER 18 Dec 15:35: kit handlers go LAST and only the ones the user names (he will get those kits). Do not build them unasked.
- 18 Dec: bw-49: DeviceSpoofer, Freecam, Clutch (seen working), AutoPearl, KitSpy (built).
- 18 Dec: bw-50: StunDisabler, FakeLag, NickHider, AutoShoot (built, mechanics checked, none proven against the real thing).
- 18 Dec: bw-51: MatchHistoryViewer, SetEmote (seen working), CheatDetector (partly), AutoMatchDodge (skipped, reason noted).
- 18 Dec: bw-52/53: Render page: ESP, Chams, BedESP, ItemESP, StorageESP (seen working, simplified), StaffDetector (built).
- 18 Dec: bw-54: BedPlates, HeadBlockESP, FPSBooster (seen working), CropESP (no crops to show).
- 18 Dec: bw-55..57: Legit page: 8 readouts, FPSUnlocker, FOV, TimeChanger, CrossHair, NoClickDelay (seen working). bw-57 fixes features not fully switching off.
- 18 Dec: bw-58/59: DamageIndicator, BedAlarm, PotionStatus (seen working), HitColor, ReachDisplay, BlockOverlay (built), HitFix (not needed any more).
- 18 Dec: bw-60: ViewModel, MotionBlur, WinEffect (seen working), BedBreakEffect, FFlagEditor (built), TexturePacks (skipped).
- 18 Dec: bw-61: SilentAim, AutoPearlAggro (built); LongJump, InfiniteFly, Shaders deferred; SkinChanger skipped (paid skins).
- 18 Dec 1v1: ESP, Chams, ReachDisplay, HitColor proven on a real opponent; he left before AimAssist / AutoShoot / SilentAim could be tried.
- 18 Dec 1v1 no. 2: WinEffect fired at a real match end; CheatDetector quiet on a normal player; AimAssist inconclusive. All test switches off afterwards.
- 18 Dec late: BlockOverlay, Spider proven alone; FastBreak measured (no effect); AimAssist 1v1 test was invalid (wrong switch).
- Counted by script: 202 entries (114 features + 87 kit handlers + AutoKit itself), 960 options.

## Order of work (next first)

1. Combat: AutoClicker, TriggerBot, AimAssist, SilentAim, SilentAura, HitregAdjuster
2. Blatant: Speed, Fly, InfiniteFly, HighJump, LongJump, InfiniteJump, Spider, NoFall, AntiFall, AntiVoidFlag, HitBoxes, FastBreak, CannonSpeed, Killaura (107 KB, the largest), ProjectileAimbot, ProjectileAura
3. Utility, World, Inventory
4. Render, Legit
5. Kits (87 handlers), lobby tabs

## Combat (Match)

### [~] AimAssist
- What: Smoothly aims to closest valid target with sword
- Uses: `Controllers.BlockDisguiseController`, `Controllers.ProjectileController`, `Controllers.SwordController`, `Storage.Hand.Tool`, `Storage.Hand.Type`, `Storage.Inventory.inventory.items`, `Storage.LastBreak`
- Method: RenderStepped: camera CFrame lerped toward the chosen enemy (speed / smoothness per frame), only with a sword in hand; Click aim = only within 0.5 s of `SwordController.lastSwing`.
- Ours: bw-14 `BwAim*`. NOT built: Adaptive mode (Simple only), Projectiles + Projectile Range, Check block break, Milo check, Target area 'Closest', Show aim direction + colour, Walls
- Test: MATCH 18 Dec: ran for 20 frames next to an enemy with no error; how far the view turned was not measured
- Options:
  - Mode: dropdown {'Simple','Adaptive'}, default Simple — Simple - Smooth aiming Adaptive - Advanced tracking with adaptive behavior
  - (unnamed): targets picker (Players true, Walls true)
  - Click aim: toggle, default on — Only aims for half a second after each sword swing, turn it off to aim without clicking
  - Require mouse down: toggle, default off
  - Strafe increase: toggle, default off
  - Check block break: toggle, default off
  - Aim speed: range slider 1–20, default 6–6 — Picks a random speed between the two values every time it looks for a target, so on each lock-on and once a second while it stays on the same one
  - Smoothness: slider 1–20, default 1 — Divides the aim speed to soften the snap, 1 leaves aiming unchanged
  - Distance: slider 1–30 studs, default 30
  - Shake: slider 0–100, default 0 — Adds random jitter to simulate human aim
  - Max angle: slider 1–360, default 70
  - Projectiles: toggle, default off — While you hold a bow or another damaging projectile, aims where the shot will meet a moving target instead of at their body, always at the body's center. Click aim then aims while you draw, and third person turns your camera since shots follow it
  - Projectile Range: slider 1–300 studs, default 200 — How far away a target can be while you hold a projectile, used instead of Distance
  - Milo check: toggle, default on — Skips Milo players while they are disguised as a block
  - Target mode: dropdown cX, default Angle
  - Target area: dropdown {'Center','Closest','Head'}, default Center — Center aims at the middle of the body, Closest aims at the body part nearest your mouse, Head aims at the head
  - Show aim direction: toggle, default off — Draws an arrow around your cursor pointing where third person aiming is turning your character
  - Aim direction color: colour, hue 0.44, sat 1, value 1, opacity 1
- Test (1v1 no. 2, 18 Dec): INCONCLUSIVE: in 1.2 s the angle from my camera to the opponent went 51 -> 73 degrees while he moved from under 20 to 41 studs; no sign it turned the camera. Needs a calm look: check its range / 'only while clicking' conditions
- Test (private match, 18 Dec late): CORRECTION: in both 1v1 tests I flipped a wrong switch name (BwAimAssist; the real one is BwAim), so AimAssist was never on there. Its conditions: sword in hand, enemy within 30 studs and within 35 degrees of the crosshair. Still to prove against an opponent

### [x] AutoClicker
- What: `Repeats clicks automatically while holding {cp.TouchEnabled and'your finger down'or'left click'}`
- Uses: `Controllers.AppController`, `Controllers.BlockCpsController`, `Controllers.BlockCpsController.lastPlaceTimestamp`, `Controllers.BlockPlacementController`, `Controllers.KaidaUtil.summoner_isItemClaw`, `Controllers.KnockbackController`, `Controllers.SummonerClawHandController`, `Controllers.SwordController`, `Storage.Hand`, `Storage.Hand.Type`, `Storage.Triggering`, `BedwarsItemShopApp`, `GuiButton`, `IsCasting`, `MobileUI`, `ShopItemCard`
- Method: While left click is held: sword in hand -> `SwordController:swingSwordAtMouse(0.39)` at Swing CPS, never under 1/9 s apart; block in hand -> `BlockPlacementController.blockPlacer:placeBlock(info.placementPosition, info)` with `info = getBlockSelector():getMouseInfo(0)`; shop open -> `firesignal(card.Activated)` on the `*_ShopItemCard` under the mouse after Delay at Buy CPS. Claw items (Kaida) go to `SummonerClawHandController:attack`.
- Ours: bw-14 `BwClicker*`. NOT built: Touch place (mobile only), the Kaida claw branch, the shop Blacklist as a list (it is a comma-separated setting without a menu row yet)
- Test: MATCH 18 Dec: 21 swings in 2.5 s of a held click (8.4/s), stopped on release. Block placing: 35 place calls in 2 s of a held click in a private match but 0 wool used (the aimed spot may not have been placeable): unproven. Shop clicker not exercised. (bw-13 bug found here: the game marks every click as handled, so `processed` cannot be used.)
- Options:
  - Swing Sword: toggle, default on — `Swings your sword while\nholding {cp.TouchEnabled and'your finger down'or'left click'} with AutoClicker`
  - Swing CPS: range slider 1–20, default 20–20 — Clicks per second when swinging a sword
  - Shop Clicker: toggle, default off — When enabled, AutoClicker will work whenever you hold click on a shop item
  - Blacklist: text list — items blacklisted
  - Delay: slider 0–2 s, default 0.05 — How long it'll take to start AutoClicking
  - Buy CPS: range slider 1–40, default 20–40 — Clicks per second when buying a shop item
  - Place Blocks: toggle, default on — When enabled, AutoClicker will work with blocks
  - Wool only: toggle, default off — Places blocks only while holding a wool block
  - Touch place: toggle, default off — Hold anywhere on the screen on mobile to keep placing blocks while holding one
  - Place CPS: range slider 1–20, default 20–20 — Clicks per second when placing blocks

### [-] HitregAdjuster
- Uses: `Controllers.ClientScript`, `Controllers.SwordController`, `Events.EntityDamageEvent`, `Storage.Attacking`, `Storage.Hand.Type`, `Storage.SwordDistance`, `LastDamageTakenTime`, `LastDamagedByUser`, `StatusEffect_fury_potion`, `SwordHit`
- Method: Replaces `SwordController.sendServerRequest`: holds each swing's hit until their timing model says the server will accept it (tracks `SyncEvents.SwordSwing` attackSpeed, `LastDamageTakenTime` on the target, a trail of my past positions; sends the same SwordHit payload with a led target position). Slider: hits per 10 s (1-36, default 35).
- Ours: DEFERRED to the end: it stands on a separate timing library of theirs (`Constants`, `Shared`, `Trail`: Stride, Due, Spin, Settle, Mark) that has to be read and understood first; a copy without it would only be a rate limiter
- Test: —
- Options:
  - Hitreg: slider 1–36, default 35 — 35 and 36 time every hit to the server hit window like Killaura, lower values space your hits out (fury potion still speeds it up)

### [x] Reach
- What: Allows you to attack, break and place further
- Uses: `Controllers.BlockSelector`, `Controllers.SwordController`, `Storage.SwordDistance`
- Method: Sword: sets `CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE` to range + 2 (legit 14.4). Break/place: wraps `BlockSelector.getMouseInfo(mode, options)` and sets `options.range` (mode 0 place, 1 break). Air chance: wraps `SwordController.attackEntity` and passes no target on a failed roll.
- Ours: bw-11 `BwReach*`, including the hit-registration step: `Client:Get("SwordHit")` is wrapped and `SendToServer(payload)` moves `payload.validate.selfPosition.value` toward `targetPosition.value` until the gap is just inside 14.4 (their `Shift`)
- Test: MATCH 18 Dec: hits landed at 16.1 and 17.7 studs (enemy health 66 -> 57 -> 48), each with the reported position moved; 16 normal hits also passed through the SwordHit hook untouched. Break/place reach not exercised
- Options:
  - Sword Reach: toggle, default on
  - Attack Range: slider 1–18 studs, default 18
  - Air reach hit chance: range slider 0–100, default 100–100 — Chance for a hit past normal reach to land while the target is off the ground, rolled fresh between the two values on every swing
  - Break Reach: toggle, default on
  - Break Range: slider 1–30 studs, default 18
  - Placement Reach: toggle, default on
  - Place Range: slider 1–60 studs, default 24
  - Sync to legit range: button — Puts every range back to what the game allows normally

### [~] SilentAim  (same launch hook as ProjectileAimbot, plus 'Server side only' through a namecall hook on ProjectileFire: not built yet)
- What: Silently redirects your fired projectiles onto the target without bending the aim line
- Uses: `Controllers.ProjectileController`, `InvokeServer`, `ProjectileFire`
- Method: Wraps `ProjectileController:calculateImportantLaunchValues`: the launch velocity is turned onto the chosen target (nearest by distance or to the mouse inside FOV / Range, chosen body part, Hit Chance / Headshot Chance rolled per shot, prediction scales, blacklist); 'Server side only' sends the aimed shot only to the server through a namecall hook on ProjectileFire.
- Ours: bw-61 `BwSilentAim*`: Distance / Mouse, Root / Head / Torso, FOV, Range, both chances, both predictions, blacklist. NOT built: Server side only, Show FOV circle, the other body parts / Closest / Random / Dynamic, Use Kit Items, Shoot pots, wall check
- Test: PRIVATE MATCH 18 Dec: the launch function is wrapped while on and put back after off. No enemy to shoot at: prove in the 1v1 session (ProjectileAimbot, same hook, already landed shots)
- Options:
  - (unnamed): targets picker (Players true, Walls true)
  - Target Mode: dropdown cY, default Distance — Which target in range gets shot first, Mouse picks the one closest to your crosshair
  - Target Part: dropdown {'Root','Head','Torso','Left arm','Right arm','Left leg', 'Right leg','Closest','Random','Dynamic'}, default Root — Closest aims at the body part nearest your mouse Random picks a body part per target and changes it every second Dynamic aims at the head with headshot bows (headhunter, tactical, or the Archer kit) and at the body with everything else
  - FOV: slider 1–1000 px, default 1000 — How far from your mouse a target can be on screen
  - Show FOV: toggle, default off — Draws a circle around your mouse showing the FOV range
  - FOV color: colour, sat 0, opacity 0.5
  - FOV thickness: slider 1–10, default 1
  - FOV filled: toggle, default off
  - Range: slider 1–1000 studs, default 1000 — How far away from you a target can be
  - Hit Chance: range slider 0–100, default 100–100 — Chance in % for each shot to be redirected, rolled fresh between the two values on every shot
  - Headshot Chance: range slider 0–100, default 0–0 — Chance in % for each redirected shot to aim at the head instead of Target Part
  - Horizontal prediction: slider 0–2, default 1 — Scales how far ahead of the target you aim sideways
  - Vertical prediction: slider 0–2, default 1 — Scales how far ahead of the target you aim while it rises or falls
  - Server side only: toggle, default off — Your shot flies exactly where you aimed on your own screen and only the server gets the aimed one Needs an executor with namecall hooks, otherwise it aims normally
  - Use Kit Items: toggle, default on — Also aims shots from kit items like frost staffs, the spellbook, chakrams, the lasso, Triton's harpoon and Ares's spear, off leaves those alone
  - Shoot pots: toggle, default on — Aims heal, poison and sleep splash potions, separate from Other Projectiles
  - Blacklist: text list, default {'telepearl'} — Projectiles that are never aimed, glue counts as gloop
  - Milo check: toggle, default on — Skips Milo players while they are disguised as a block

### [x] SilentAura
- What: Automatically aims and attacks nearby target
- Uses: `Controllers.AppController`, `Controllers.AudioManager`, `Controllers.AudioManager.playAudio`, `Controllers.ClientScript`, `Controllers.DaoController`, `Controllers.DaoController.chargingMaid`, `Controllers.MountAnimationController`, `Controllers.Store`, `Controllers.SwordController`, `Controllers.SwordController.playSwordEffect`, `Controllers.TinkerKitController`, `Storage.Attacking`, `Storage.Hand.Tool`, `Storage.Hand.Type`, `BasePart`, `BoxHandleAdornment`, `InventorySelectHotbarSlot`, `LastDamageTakenTime`, `LastDamagedByUser`, `StatusEffect_fury_potion`, `StunnedUntilTime`, `SwordHit`
- Method: Heartbeat: pick an enemy within reach (+ Extra swing distance for the swing only), then send the hit itself: `Client:Get("SwordHit"):SendToServer{weapon = tool, chargedAttack = {chargeRatio = 0}, entityInstance = character, validate = {raycast = {cameraPosition, cursorDirection}, targetPosition, selfPosition}}` (payload read from their HitregAdjuster `Send`). One hit per 0.3 s. Goes through Reach's SwordHit hook, so long hits get the position step.
- Ours: bw-14 `BwAura*`. NOT built: Aim speed / Aim perspective / Silent Aim / Show aim direction (ours never turns the character at all), Dynamic hits (36 per 10 s tick sync; ours is a flat 0.3 s), Attack colour
- Test: MATCH 18 Dec: 12 hits sent over two matches; in the counted match 2 of 2 landed, farthest 17.9 studs (with Reach on)
- Options:
  - (unnamed): targets picker (Players true, NPCs true)
  - Aim speed: slider 1–10, default 6 — How fast the Aura is going to aim
  - Swing time: slider 0–0.5, default 0.42
  - Extra swing distance: slider 0–6 studs, default 3 — Where you will start swinging, not attacking
  - Max angle: slider 1–360, default 180
  - Air hit chance: range slider 0–100, default 100–100 — Chance to land a hit while the target is off the ground, rolled fresh between the two values on every swing
  - Target mode: dropdown dm, default Health — How Aura should prioritize targets
  - Aim perspective: dropdown {'Dynamic', 'First person','Third person'}, default Dynamic — Which view the Aura turns you in Dynamic aims in both First person only aims while you are zoomed all the way in Third person only aims while you are zoomed out Hits still land either way
  - Require mouse down: toggle, default off
  - Dynamic hits: toggle, default on — Syncs your hits to the server tick for 36 hits every 10 seconds instead of a safe 34
  - Swing only: toggle, default off
  - Silent Aim: toggle, default on — Uses catvape's aiming technology to silently aim while looking legit
  - Show aim direction: toggle, default off — Draws an arrow at your feet pointing where Silent Aim is actually aiming you
  - Show target: toggle, default on
  - Target color: colour, hue 1, opacity 0.5
  - Attack color: colour, opacity 0.5
  - Limit to items: toggle, default off

### [x] Sprint
- What: Keeps you sprinting all the time, also after you respawn
- Uses: `Controllers.SprintController`
- Method: Wraps `SprintController.stopSprinting` so every stop is followed by `startSprinting`; a 0.25 s loop starts it again after a respawn.
- Ours: bw-10 `BwSprint`
- Test: MATCH 18 Dec (solo, bw-11): `sprinting == true`, WalkSpeed 20, Sprinting attribute true while idle and after fights

### [x] TriggerBot
- What: Automatically swings when hovering over a entity
- Uses: `Controllers.AppController`, `Controllers.DaoController.chargingMaid`, `Controllers.GameQueryUtil`, `Controllers.SwordController`, `Events.EntityDamageEvent`, `Storage.Hand.Tool`, `Storage.Hand.Type`, `Storage.Triggering`, `BoxHandleAdornment`, `IsCasting`
- Method: Each frame: ray from the camera through the cursor; an enemy under it (or inside the Angle cone) and within min(Range, reach of the held sword) -> the game's own `swingSwordAtMouse()` at CPS.
- Ours: bw-14 `BwTrigger*`. NOT built: Region check (their extra `swingSwordInRegion` test), Box Animation / Animation Speed / Target Color (the marker is a plain Highlight), Walls option of the targets picker
- Test: MATCH 18 Dec (Angle 360): 13 swings, 10 took health off the target; I survived the fight
- Options:
  - (unnamed): targets picker (Players true, NPCs true, Walls true)
  - Range: slider 1–18 studs, default 18 — Clamped by the reach of whatever you are holding
  - Angle: slider 0–360 degrees, default 0 — Swings at anything within this cone of where you are looking instead of only the one under your cursor, 360 reaches behind you
  - CPS: range slider 1–9, default 7–7
  - Limit to items: toggle, default on — Only swings when the sword is held
  - Region check: toggle, default on — Also swings when the game reports anything inside your sword region
  - Continue after kill: toggle, default off — Keeps swinging for a moment after the entity you were on dies, so a second one walking in gets hit right away
  - Continue time: slider 0.05–2 s, default 0.4
  - Require mouse down: toggle, default off
  - Select first hit: toggle, default off — Waits for the opponent to hit you first before attacking them
  - AFK check: toggle, default off — Stops attacking once you have not touched your mouse or keyboard for 30 seconds
  - Show target: toggle, default off
  - Box Animation: dropdown c2, default first entry
  - Animation Speed: slider 0–10, default 0.9
  - Target Color: colour, hue 0.6, opacity 0.5

### [x] Velocity
- What: Reduces knockback taken
- Uses: `Controllers.KnockbackUtil`, `Controllers.KnockbackUtil.applyKnockback`, `Events.EntityDamageEvent`, `ConstantManager_kbDirectionStrength`, `ConstantManager_kbUpwardStrength`, `knockback-util`
- Method: Wraps `KnockbackUtil.applyKnockback(root, dir, strength, options)`: scales `options.horizontal` / `options.vertical`, drops the call at 0/0. (Their fallback for executors without debug.getupvalue writes the `ConstantManager_kb*Strength` attributes on the `knockback-util` module instead; not needed on Potassium.)
- Ours: bw-10 `BwVelocity*`; the Chance range slider is two sliders (from/to); the targets picker is reduced to "enemy player within 50 studs"
- Test: MATCH 18 Dec: 57 real knockbacks went through the hook at 0%/0% and were dropped. How far I still moved was not measured
- Options:
  - Horizontal: slider 0–100 %, default 0
  - Vertical: slider 0–100 %, default 0
  - Chance: range slider 0–100, default 100–100 — Chance of the knockback reduction to take effect
  - Only when targeting: toggle, default off
  - (unnamed): targets picker (Players true)
  - AFK check: toggle, default off — Takes full knockback while you stand still and have not pressed anything for the AFK time
  - AFK time: slider 1–60 s, default 10


## Blatant (Match)

### [x] AntiFall
- Uses: `Controllers.AppController`, `Controllers.BlockController`, `Controllers.BlockEngine`, `Controllers.BlockPlacer.new`, `Controllers.ClientScript`, `Controllers.GameQueryUtil`, `Controllers.InventoryUtil`, `Controllers.MatchController`, `Controllers.MatchDraftController`, `Controllers.SprintController`, `Controllers.Store`, `Controllers.Store.Destroy`, `Controllers.Store.changed`, `Events.EntityDamageEvent`, `AddedToBackpackTime`, `AirTime`, `BodyHeightScale`, `BoolValue`, `BoxHandleAdornment`, `ClientFlameReady`, `Controllers`, `DontBlockSwordRaycast`, `FloorMaterial`, `ForceField`, `GetServerTimeNow`, `GrapplingHookFunctions`
- Method: Has a Mode dropdown the option scan missed: Teleport, Desync (default), Normal, Collide, Velocity. Teleport/Desync: keeps a ledger of safe spots while grounded, predicts a fall with their own `Predict` (position, velocity, feet height, void floor) and, on danger at the edge, after 0.2 s teleports to the last safe spot (Desync first stops outgoing physics with `setfflag('PhysicsSenderMaxBandwidthBps','0')` / `S2PhysicsSenderRate` for up to 2 s). Normal/Collide/Velocity: an invisible plane under the map. Also the same seat-weld recovery as AntiVoidFlag when the server owns the character.
- Ours: bw-24 `BwAntiFall*`: Teleport (simplified: last grounded spot over the map; back there after 0.2 s of falling with no map below and 4 studs under it), Collide, Velocity. NOT built: Desync (their default), Normal, their fall prediction, plane material / colour / opacity options, the options under each mode
- Test: MATCH 18 Dec, Teleport: steered off an edge 45 studs away for several seconds: put back 7 times, alive at the end standing on the edge. Collide and Velocity not tried
- Options:
  - Mode: dropdown {'Teleport','Desync','Normal','Collide','Velocity'}, default Desync — Teleport - Predicts a fall and teleports you back to the last safe spot Desync - Predicts a fall and stops your position from being sent to the server, then puts you back on safe ground Normal - Puts an invisible plane under the map and walks you back to the nearest safe block when you touch it Collide - Makes the plane under the map solid so you can walk on it Velocity - Launches you up when you …
  - Material: dropdown cH, default first entry
  - Color: colour, opacity 0.5
  - Work on flag: toggle, default off — AntiFall will work even if you get flagged
  - Show your desync position: toggle, default on
  - Visual Color: colour, sat 0, opacity 0.5

### [~] AntiVoidFlag
- What: Keeps you out of the void while you are lagged back, then puts you on the nearest ground
- Uses: `Storage.Map`, `HumanoidRootPart`
- Method: Loop: if I am NOT the network owner of my root and nothing of `workspace.Map` is below -> zero velocity, jump state, `replicatesignal(ReplicatedStorage.Assets.Effects.snowball_rider.Handle.Seat.RemoteCreateSeatWeld, humanoid)`; once owner again -> put on the nearest ground within 18 studs (4 directions) and `replicatesignal(Seat.RemoteDestroySeatWeld)`.
- Ours: bw-16 `BwAntiVoidFlag`
- Test: MATCH 18 Dec: it fired (1,656 loop passes with the weld asked, 1 "back on the map" move) during flights over the void, and I did not die; whether each of those was a real server pull-back was NOT established. Needs a deliberate test: get pulled back over the void and watch

### [~] CannonSpeed
- Uses: `Controllers.CannonHandController`, `launchSelf`
- Method: `debug.setconstant` on `CannonHandController.launchSelf`: the first positive number constant is the launch speed (200).
- Ours: bw-16 `BwCannon*`
- Test: Not exercised: no cannon item in a solo match so far (needs one bought or a mode that has it)
- Options:
  - Speed: slider 1–400 studs, default 200
  - Sync to legit speed: button

### [~] FastBreak
- What: Decreases block hit cooldown
- Uses: `Controllers.BlockBreakController`, `Controllers.BlockBreakController.blockBreaker`, `Storage.BreakCallbacks`
- Method: Sets the block breaker's hit cooldown: `BlockBreakController.blockBreaker:setCooldown(value)` (0.3 normally); 0.3 again while the block under the mouse (`getMouseInfo(1).target.blockInstance`) is a bed / beehive when those checks are on.
- Ours: bw-16 `BwFastBreak*`. NOT built: Use blacklist + Blocks list, Sync button (set the slider to 0.3)
- Test: MATCH 18 Dec: `blockBreaker.cooldown` read back as 0.25 in the match; no block broken with it yet. (Failed in the lobby in bw-15 because the breaker only exists in a match: now waits.)
- Options:
  - Sync to legit speed: button
  - Bed Check: toggle, default off — Doesn't increase speed if ur breaking a bed
  - Blacklist Beehive: toggle, default off — Doesn't increase speed if ur breaking a beehive
  - Use blacklist: toggle, default off
  - Blocks: text list
- Test (private match, 18 Dec late): NO MEASURABLE EFFECT: breaking one wool block by holding the mouse took 1.07, 1.07, 1.09 s with it off and 1.07, 1.07, 1.07 s with it on at 0.05 s (same setCooldown call as their file). The hold loop seems to have its own pace now; single fast clicks not tried

### [x] Fly
- What: Makes you go zoom
- Uses: `Controllers.BalloonController`, `Controllers.InventoryDraggingController`, `Controllers.SprintController`, `Controllers.Store`, `Storage.AirTime`, `Storage.Inventory`, `Storage.MatchState`, `ImageRectOffset`, `InflatedBalloons`
- Method: PreSimulation while network owner: vertical velocity held at -0.02 plus (Space - LeftShift) * Vertical Speed, horizontal as Speed; TP Down: after 1.7 s off the ground the root is put on the ground below for 0.11 s and returned. They also block `BalloonController.deflateBalloon` and inflate a balloon if you carry one.
- Ours: bw-16 `BwFly*`. NOT built: Pop Balloons / balloon handling, Show Progressbar, mobile jump button
- Test: MATCH 18 Dec: flew 136 studs and then 64 studs across the void to enemies (about 16 studs/s closing), 3 ground touches, never pulled into the void, arrived at 5 studs
- Options:
  - Speed: slider 1–23 studs, default 23
  - Vertical Speed: slider 1–150 studs, default 50
  - Wall Check: toggle, default on
  - TP Down: toggle, default on
  - Show Progressbar: toggle, default on — Shows a bar counting down to the next TP Down while you have no balloons

### [x] HighJump
- What: Lets you jump higher
- Method: Velocity: jump state + root Y velocity = value. Impulse: jump state + `ApplyImpulse((value - vy) * mass)`. CFrame / Instant: the root is lifted along the arc of a jump of that speed (per frame / at once). Auto disable: one jump, then off; otherwise every Space press on the ground.
- Ours: bw-17 `BwHighJump*`
- Test: MATCH 18 Dec: Velocity 50 gave a peak of +6.3 studs (50² / (2 × 196.2) = 6.4) and the switch turned itself off. PRIVATE MATCH 18 Dec: Impulse 50 = +23.3 studs, CFrame = +4.0, Instant = +5.4
- Options:
  - Mode: dropdown {'Impulse','Velocity','CFrame', 'Instant'}, default Impulse — Impulse - Pushes you upward with a force Velocity - Sets your upward speed directly CFrame - Moves you up over a few frames Instant - Puts you at the top of the jump right away
  - Velocity: slider 1–150 studs, default 50
  - Auto disable: toggle, default on — Jumps once and turns itself off, otherwise every jump is boosted while you hold space

### [~] HitBoxes
- What: Makes enemies easier to hit with your own swings
- Uses: `Controllers.SwordController`, `Controllers.SwordController.swingSwordInRegion`, `Storage.RemoteHooks.SwordHit`, `Storage.SwordDistance`, `HitBox`, `SelectionBox`, `WeldConstraint`
- Method: Sword: `debug.setconstant` on `SwordController.swingSwordInRegion`, the 3.8 constant becomes Expand / 3. Player: a non-solid Part `HitBox` of (3,6,3) + Expand × 0.2 welded to each enemy root (optionally shown).
- Ours: bw-17 `BwHitBoxes*`. NOT built: their `Set('HitBoxes', on)` call into the hit-registration helper (ours applies that step whenever Reach is on)
- Test: MATCH 18 Dec: Sword mode constant 3.8 -> 4.8 -> 3.8; Player mode put boxes on 7 enemies. With Sword mode on, TriggerBot landed 4 of 33 swings on an enemy; the same fight with it off was not run, so its own effect is not isolated
- Options:
  - Expand: slider 0–14.4 studs, default 14.4
  - Show box: toggle, default off — Draws the bigger hitbox on every enemy so you can see it

### [-] InfiniteFly
- What: Makes you go zoom
- Uses: `Controllers.BlockController`, `Storage.Desyncing`, `Storage.Map`, `BasePart`, `BillboardGui`, `InfiniteFlyFake`, `InfiniteFlyView`, `TextLabel`
- Method: READ, not built: a desync flight. The real root is kept at Y = 195 above the map (re-set whenever it sinks to within 4 studs of the camera part or ground is found below), your character is hidden and a local clone (`InfiniteFlyFake`) plus an invisible camera part show where you 'are'; refuses to start over ground; on switch-off it turns NoFall on, waits for the fall time / 2.55 and puts you on the ground centre. Options: Vertical Speed, Show distance
- Ours: not built
- Test: deferred to the end: a desync flight that parks the real character 195 studs up; flight was unreliable in my private matches (Fly lifted 0-4 studs), so it needs that sorted first
- Options:
  - Vertical Speed: slider 1–150 studs, default 50
  - Show distance: toggle, default on

### [x] InfiniteJump
- What: Lets you jump again while in the air
- Uses: `Storage.AirTime`, `Storage.Desyncing`
- Method: `UserInputService.JumpRequest`: Jump mode = `Humanoid:ChangeState(Jumping)` on every press; Velocity mode = every second press sets Y velocity to sqrt(2 g JumpHeight). TP down as in Fly (1.7 s).
- Ours: bw-17 `BwInfJump*`
- Test: MATCH 18 Dec: 4 real Space presses in the air (VirtualInputManager) took me 39.5 studs up; JumpRequest fires every frame while Space is held (75 counted), so holding Space climbs continuously. The earlier firesignal test was not a fair one. Velocity mode and TP down not tried
- Options:
  - Mode: dropdown {'Velocity','Jump'}, default Jump — Jump - Every jump press jumps again Velocity - Every second press gives you a normal jump's worth of upward speed
  - TP down: toggle, default off — After 1.7 seconds in the air, touches the ground for a moment and returns, so you don't get flagged for floating

### [~] KeepSprint
- What: Lets you sprint with a speed potion.
- Uses: `Controllers.SprintController`, `blockSprint`, `blockSprinting`
- Method: `debug.setconstant` on `SprintController.startSprinting`: the constant `blockSprint` becomes `blockSprinting`, so the speed-potion block is never read. Slot found by value (5 today).
- Ours: bw-10 `BwKeepSprint`
- Test: MATCH 18 Dec: constant edit held all match, no error; no speed potion used, so the effect itself is unseen

### [x] Killaura
- What: Attack players around you\nwithout aiming at them.
- Uses: `Knit.Controllers`, `Controllers.AudioManager`, `Controllers.BedwarsShop.ShopItems`, `Controllers.ChakramController`, `Controllers.ClientScript`, `Controllers.DaoController.chargingMaid`, `Controllers.IdUtil.generateId`, `Controllers.ItemSkinMeta.getItemSkinMeta`, `Controllers.MageKitUtil`, `Controllers.StatusEffectUtil`, `Controllers.Store`, `Controllers.SwordController`, `Events.EntityDamageEvent`, `Storage.AntiHit`, `BasePart`, `HandInvItem`, `InflatedBalloons`, `InventorySelectHotbarSlot`, `IsOwlTarget`, `LastDamageTakenTime`, `LastDamagedByUser`, `MageElementIndex`, `ProjectileFire`, `ProjectileHit`, `RightHand`, `RightWrist`
- Method: NOT read in full (107 KB); built from its option list on the SilentAura code. Known from the parts seen: it shares the SwordHit payload and their hit-registration timing library with HitregAdjuster, has Fast Hits (projectiles between sword hits) and per-kit extras (Sophia, Whim, Nazar, Umeko, Lasso), a target box with animations, particles and custom swing animations.
- Ours: bw-29 `BwKillaura*`: Swing range, Attack range (with the position step for hits past normal reach), Max angle, Air hit chance, Swing time, Attack speed (floor 0.29 s), Target mode (Distance / Health / Angle), Require mouse down, AFK check, No Swing, Face target, Limit to items, Swing only, Show target; with another item in hand the sword is selected on the server (`SetInvItem`). NOT built: Fast Hits + Projectiles + the five kit options, Legit Switch, Fire rate, Continue swing, Attackable check, GUI check, Box Animation + speeds + colours, Target particles + texture / colours / size, Show aim direction + colour, Custom Animation + mode / speed / No Tween
- Test: MATCH 18 Dec (Winstreak 1v1, bw-30): flew 35 studs to the opponent; in 4 s 6 hits sent, 2 landed (farthest 13.9 studs), 1 kill; I ended on 75 health. The first try in solo sent 10 with 0 landed because a bow was in hand (fixed by the server-side sword switch). Hits past 14.4 studs not seen yet in Killaura itself
- Options:
  - (unnamed): targets picker (Players true, NPCs true)
  - Swing range: slider 1–40 studs, default 40
  - Attack range: slider 1–19 studs, default 19 — Maximum distance to attack a target, including targets above or below you Measured where the server sees both of you, so a target running at you has less reach than one running away
  - Max angle: slider 1–360, default 360
  - Air hit chance: range slider 0–100, default 100–100 — Chance to land a hit while the target is off the ground, rolled fresh between the two values on every swing
  - Swing time: range slider 0.11–2, default 0.11–0.11 — Seconds between swing animations, rolled fresh between the two values on every swing
  - Attack speed: slider 0–1 s, default 0
  - Target Mode: dropdown c7, default first entry
  - Fast Hits: toggle, default off — Deals more damage quicker using projectiles
  - Projectiles: text list, default {'arrow','snowball'} — Projectiles to use for fasthits
  - Use sophia: toggle, default off — Also shoots sophia's frost staff, swapping it out of mist mode on its own
  - Use whim: toggle, default off — Also casts whim's magic book, follows whatever element you have cycled
  - Use nazar: toggle, default off — Also shoots nazar's life bow, crossbow and headhunter
  - Use umeko: toggle, default off — Also throws umeko's chakram, waiting for it to come back between throws
  - Use Lasso: toggle, default off — Also throws lassy's lasso, waiting out its cooldown between throws
  - Legit Switch: toggle, default off
  - Fire rate: slider 0–2 s, default 0.05
  - Continue swing: range slider 0–1000, default 0–0 — Keeps playing the swing animation for a random amount of ms after you stop targeting
  - Require mouse down: toggle, default off
  - AFK check: toggle, default off — Stops attacking once you have not touched your mouse or keyboard for 30 seconds
  - Attackable check: toggle, default off
  - No Swing: toggle, default off
  - GUI check: toggle, default off
  - Box Animation: dropdown c9, default first entry
  - Start Animation Speed: slider 0–10, default 0.9
  - End Animation Speed: slider 0–10, default 1.4
  - Target Color: colour, hue 0.6, opacity 0.5
  - Attack Color: colour, opacity 0.5
  - Target particles: toggle, default off
  - Texture: text box, default `rbxassetid://14736249347`
  - Color Begin: colour
  - Color End: colour
  - Face target: toggle, default off — Turns your character toward the target it attacks
  - Show aim direction: toggle, default off — Draws an arrow at your feet pointing where Face target is actually aiming you
  - Aim direction color: colour, hue 0.44, sat 1, value 1, opacity 1
  - Custom Animation: toggle, default off
  - Animation Mode: dropdown db, default first entry
  - Animation Speed: slider 0–2, default 1
  - No Tween: toggle, default off
  - Limit to items: toggle, default off — Only attacks when the sword is held
  - Swing only: toggle, default off — Only attacks while swinging manually
- Test (1v1 no. 2, 18 Dec): 15 of my hits registered in about 70 s (ReachDisplay last 8.13 studs); I took 10

### [x] LongJump
- What: Lets you jump farther
- Uses: `Controllers.AbilityController`, `Controllers.AnimationUtil`, `Controllers.AudioManager`, `Controllers.BlockBreakController.blockBreaker`, `Controllers.BlockController`, `Controllers.BlockPlacementController`, `Controllers.CatController`, `Controllers.ClientScript`, `Controllers.IdUtil`, `Controllers.ItemSkinMeta.getItemSkinMeta`, `Controllers.KnockbackUtil.calculateKnockbackVelocity`, `Controllers.SprintController`, `Controllers.SwordController`, `Controllers.SwordController.`, `AimCannon`, `CanDashNext`, `DamageBlock`, `DenyBlockBreak`, `HandInvItem`, `IsCasting`, `LaunchSelfFromCannon`, `ProjectileFire`, `SetInvItem`
- Method: READ, not built: it only moves you after self-inflicted knockback (their EntityDamageEvent where `fromEntity` is my own character) or a grappling hook: for 2.5 s the root is slid along the knockback direction at the knockback speed (`KnockbackUtil.calculateKnockbackVelocity`) x 1.1, velocity held at walk speed, then it freezes you in place until the next boost. The damage comes from per-item handlers (fireball, TNT, etc.: table not read yet) that throw the item at your own feet. Needs those handlers + a bought fireball to build and test
- Ours: bw-66 `BwLongJump`, `BwLongJumpSpeed` (1-37), `BwLongJumpCamera` (Blatant page). Holds you still, fires a fireball straight down at your feet (ProjectileFire) or places TNT in your own cell, and on your own damage event carries you forward for 2.5 s (CFrame += dir * boost * dt for the first 1.4 s, velocity dir*20 + 15 up); switches itself off after, or after 6 s without a blast. AutoPearl stands down while it runs. NOT built: grappling hook, cannon, jade hammer / dao / cat (kits), progress bar
- Test: PROVEN with a fireball in a private match (`/i fireball 8`, `/sethealth @s 500`): blast 0.4 s after switching on, 100 studs travelled flat in 3.0 s, peak +34 studs, 16 damage taken, switch back to off by itself, no hold left after (0.0 studs drift in 2 s). TNT path NOT tested (fireball is picked first).
- Options:
  - Speed: slider 1–37 studs, default 37
  - Camera Direction: toggle, default off
  - Show Progressbar: toggle, default on

### [x] NoFall
- What: Prevents taking fall damage.
- Uses: `Controllers.ClientScript`, `Storage.CannonFlight`, `Storage.Desyncing`, `Storage.Hand.Tool`, `Storage.Map`, `Storage.MatchState`, `Storage.RootPart`, `GroundHit`, `ProjectileFire`, `fall-damage-controller`
- Method: Has a Mode dropdown the option scan missed (Blatant / Legit). Blatant: disables the humanoid `StateChanged` connections whose source is `fall-damage-controller`; in a fall faster than 45 studs/s it sets velocity (0, 2.5, 0) + state Landed for one frame, restores the velocity and sends `Client:Get("GroundHit"):SendToServer(nil, Vector3(0, vy, 0), serverTime)` at most every 0.1 s. Legit: throws a fireball / telepearl at the ground (`ProjectileFire`) with tool switching.
- Ours: bw-18 `BwNoFall` = Blatant mode only. NOT built: Legit mode and all its options (Fall Damage, Health Trigger, Fireball, Telepearl, Legit switch, Switch back, Switch back delay)
- Test: MATCH 18 Dec: 46-stud fall with it on: health 100 -> 100 (4 resets); same fall with it off: 100 -> 56
- Options:
  - Fall Damage: slider 0–100 hp, default 0 — How much health a long fall still takes, 0 takes none NoFall lets the fall count again from the exact height that lands you on this much damage
  - Health Trigger: slider 0.1–100 hp, default 10 — Only uses an item when the fall would take at least this much health Counted from the highest point of the fall, including how much higher you are still going
  - Fireball: toggle, default on — Shoots a fireball at the ground so its knockback reaches you right before you land
  - Telepearl: toggle, default on — Throws a pearl at the ground so you teleport onto it before you land, used when a fireball can't make it in time
  - Legit switch: toggle, default on — Shows the switch to the item on your own screen too
  - Switch back: toggle, default on — Goes back to what you were holding after the throw
  - Switch back delay: range slider 0–2, default 0.1–0.2 — Random wait in seconds between both ends before switching back

### [~] NoSlow
- What: Prevents you from being slowed down
- Uses: `Controllers.SprintController`
- Method: Wraps `addModifier` of `SprintController:getMovementStatusModifier()` so `moveSpeedMultiplier` is never below 1, and removes slow modifiers already present.
- Ours: bw-10 `BwNoSlow`
- Test: MATCH 18 Dec: hook active all match, no error; no slow was triggered (not eaten/charged anything), so the effect itself is unseen

### [x] ProjectileAimbot
- What: Aims your projectiles at the target for you
- Uses: `Controllers.ProjectileController`
- Method: Wraps `ProjectileController.calculateImportantLaunchValues(self, info, ...)`; the returned table (`initialVelocity`, `positionFrom`, `gravitationalAcceleration`, `drawDurationSeconds`, `deltaT`) gets its `initialVelocity` turned toward the chosen target by their `Aim` helper (target mode, part, FOV, range, horizontal / vertical prediction). The game calls it every frame while a bow is drawn (for the preview line too).
- Ours: bw-26 `BwProjAim*`: nearest to crosshair within FOV + Range, Root or Head, drop and target velocity allowed for. NOT built: Target Mode list, other Target Parts, Show FOV circle + colour / thickness / filled, Hit Chance, Headshot Chance, the two prediction scales, Use Kit Items, Shoot pots, Blacklist, Milo check, AutoCharge, Walls
- Test: MATCH 18 Dec: bow in hand (hotbar key 3), 40 studs from an enemy, camera turned 25 degrees off the target, 4 shots by held clicks: the target lost health after re-aimed launches. (The landed counter is per call of the launch function, 272 calls for 4 arrows, so its number means nothing; fix it to count per released shot.)
- Options:
  - (unnamed): targets picker (Players true, Walls true)
  - Target Part: dropdown {'Root','Head','Torso','Left arm','Right arm','Left leg','Right leg','Closest','Random','Dynamic'}, default Root — Closest aims at the body part nearest your mouse Random picks a body part per target and changes it every second Dynamic aims at the head with headshot bows (headhunter, tactical, or the Archer kit) and at the body with everything else
  - FOV: slider 1–1000 px, default 1000 — How far from your mouse a target can be on screen
  - Show FOV: toggle, default off — Draws a circle around your mouse showing the FOV range
  - FOV color: colour, sat 0, opacity 0.5
  - FOV thickness: slider 1–10, default 1
  - FOV filled: toggle, default off
  - Range: slider 1–1000 studs, default 1000 — How far away from you a target can be
  - Horizontal prediction: slider 0–2, default 1 — Scales how far ahead of the target you aim sideways
  - Vertical prediction: slider 0–2, default 1 — Scales how far ahead of the target you aim while it rises or falls
  - Auto Charge: toggle, default on — Fires every shot at full charge, so it flies at full speed and deals full damage
  - Use Kit Items: toggle, default on — Also aims shots from kit items like frost staffs, the spellbook, chakrams, the lasso, Triton's harpoon and Ares's spear, off leaves those alone
  - Other Projectiles: toggle, default on — Aims everything that is not an arrow or a splash potion
  - Shoot pots: toggle, default on — Aims heal, poison and sleep splash potions, separate from Other Projectiles
  - Blacklist: text list, default {'telepearl'} — Projectiles that are never aimed, glue counts as gloop
  - Milo check: toggle, default on — Skips Milo players while they are disguised as a block

### [x] ProjectileAura
- What: Shoots people around you
- Uses: `Controllers.ClientScript`, `Controllers.IdUtil.`, `Controllers.SwordController`, `Storage.EquippedKit`, `Storage.Hand.Tool`, `BasePart`, `HandInvItem`, `ProjectileFire`, `SetInvItem`, `UpperTorso`
- Method: Loop (0.03 s): target in Range; for each carried launcher with ammo (item meta `projectileSource.ammoItemTypes`, `projectileType(ammo)`), solve the launch direction from `ProjectileMeta[projectile].launchVelocity` / `gravitationalAcceleration` (arrow: 240 / 35, lifetime 2.8 s) with the target's velocity, check the path is clear, put the launcher in hand on the server (`Client:Get('SetInvItem'):CallServerAsync{hand = tool}`), then `Client:Get('ProjectileFire'):CallServer(tool, ammo, projectile, origin, selfPosition, direction * speed, IdUtil.generateId(8), {shotId, drawDurationSec = max(1, maxStrengthChargeSec)}, serverTime - ping * 0.1)`; reply `.accepted`. Skipped within 0.5 s of a sword attack.
- Ours: bw-25 `BwProjAura*`. NOT built: targets picker options (NPCs, Invisible, Priority), Target Part Torso/Random/Dynamic, the item list filter, their local projectile visual + hit watcher, the bow hand offset (`BowConstants`), 'skip after a sword attack'
- Test: MATCH 18 Dec: bought a bow (24 iron) and 8 arrows (16 iron) with `BW.buy`, flew to 35 studs from an enemy: 3 shots sent, 3 accepted by the server, 1 took health off the target
- Options:
  - (unnamed): targets picker (Players true, Walls true)
  - Target Part: dropdown {'Root','Head','Torso','Random','Dynamic'}, default Root — Random picks a new part for every shot Dynamic aims at the head with headshot bows (headhunter, tactical, or the Archer kit) and at the body with everything else
  - Projectiles: text list, default {'arrow','snowball'}
  - Use Kit Items: toggle, default off — Also shoots kit items like frost staffs, the spellbook, chakrams and life bows, off leaves those alone
  - Fire Rate: range slider 0–1, default 0.05–0.12
  - AFK check: toggle, default off — Stops firing once you have not touched your mouse or keyboard for 30 seconds
  - Range: slider 1–50 studs, default 50

### [x] Speed
- What: Increases your movement with various methods
- Uses: `Controllers.SprintController`, `Controllers.StatefulEntityKnockbackController`, `Controllers.WindWalkerController`, `Controllers.WindWalkerController.updateSpeed`, `Storage.Attacking`, `Storage.CannonFlight`, `Storage.CannonFlight.Root`, `Storage.FallDirection`, `AutoJump`, `constantSpeedMultiplier`, `moveSpeedMultiplier`
- Method: Blatant: PreSimulation, velocity stays at walk speed (20) and the root CFrame is slid forward by (speed - 20) * dt along MoveDirection, ray-checked against walls, only while network owner and not climbing; sets `StatefulEntityKnockbackController.lastImpulseTime = math.huge` so knockback does not cancel it. Legit: a `{moveSpeedMultiplier = speed / 20}` modifier on the sprint controller's modifier list. (They also swap constant 7 of `WindWalkerController.updateSpeed` and add speed-potion modifiers into the maths.)
- Ours: bw-16 `BwSpeed*`. NOT built: Damage Boost / Auto calculate / Extra speed, the WindWalker constant swap, stacking with speed-potion modifiers; AutoJump uses "enemy within 20 studs" in place of their attacking flag
- Test: MATCH 18 Dec: with a real movement key held (VirtualInputManager) Blatant mode at 23 moved me 22.9 studs/s on the ground. (Runs steered by the test driver alone gave 14-20: with no key held the humanoid brakes, so those were not valid.) PRIVATE MATCH 18 Dec: Legit mode at 23 = 23.0 studs/s (WalkSpeed 23), plain walking 20.0. AutoJump not tried
- Options:
  - Mode: dropdown { 'Blatant','Legit'}, default Blatant — Blatant - Heatseeker, moves your root forward every frame Legit - Raises your walkspeed through the games own speed system
  - Speed: slider 1–23 studs, default 23
  - Wall Check: toggle, default on
  - AutoJump: toggle, default off
  - Always Jump: toggle, default off
  - Damage Boost: toggle, default off — Goes faster for a moment after you take knockback, while the server still allows it
  - Auto calculate: toggle, default on — Works the extra speed out from the knockback you took and your ping
  - Extra speed: slider 1–40 studs, default 10 — Added on top of your speed while the boost lasts

### [x] Spider
- What: Lets you climb straight up walls by walking into them
- Uses: `Storage.Desyncing`, `TrussPart`
- Method: PreSimulation: ray 2.5 studs along MoveDirection from the feet; an upright surface (normal.Y == 0) -> Y velocity = Speed (Velocity), impulse (Impulse) or CFrame += Speed * dt (CFrame); Part mode keeps an invisible 2x2x2 TrussPart on the wall in front of you. Optional Climbing state.
- Ours: bw-18 `BwSpider*`
- Test: MATCH 18 Dec: steered into a wall 28 studs away: 55 frames counted on the wall but the character ended 2.5 studs LOWER after 4 s. Not working as tested (or the wall was a low ledge): look again with a known tall wall
- Options:
  - Mode: dropdown {'Velocity','Impulse', 'CFrame','Part'}, default Velocity — Velocity - Sets your upward speed while touching a wall Impulse - Same as velocity but pushes with a force CFrame - Moves you up directly Part - Puts an invisible ladder in front of you
  - Climb state: toggle, default off — Puts your character in the climbing state while going up


## Render (Match)
- Test (private match, 18 Dec late): Velocity mode, real W key held against a wall 4 studs away: rose 16.9 studs in 4 s

### [x] Shaders
- What: Realistic lighting, weather, moon cycle, neon emission and optional Drawing post-processing
- Uses: `AbsoluteSize`, `AlphaMode`, `BackgroundTransparency`, `BasePart`, `BillboardGui`, `BloomEffect`, `CatvapeGhost`, `CelestialBodiesShown`, `CelestialTint`, `CharacterAppearance`, `CollisionWeather`, `ColorCorrectionEffect`
- Method: Time of day, weather, moon cycle, quality presets built from Lighting / Atmosphere / post effects, plus an optional Drawing-based bloom (168 KB).
- Ours: bw-65 SMALL version, switch `BwShaders`, `BwShadersTime` (Day/Midday/Afternoon/Evening/Night), `BwShadersWeather` (Clear/Cloudy/Overcast/Fog/Storm). Lighting values per time (clock, brightness, exposure, ambient, colour shift, shadow softness) scaled by the weather (sun strength, ambient strength, fog distance, tint) + our own ColorCorrection, Bloom and SunRays; the map\'s own post effects are switched off while it is on. NOT built: Drawing mode, rain / snow / lightning, clouds, sky and moon textures, Quality, Moon cycle
- Test: PROVEN in a private match: before clock 14.00 / brightness 2.00 / fog 100000; Evening+Clear 17.65 / 1.50; Night+Fog 23.40 / 0.44 / fog 180; Midday+Storm 12.00 / 0.39 / fog 432; dusk sky seen on a screenshot; after off every value back to 14.00 / 2.00 / 100000, same ambient, our effects gone, the map\'s 3 effects on again
- Options:
  - Mode: dropdown {'Roblox','Drawing' }, default Roblox — Drawing adds HLSL bloom and lens glare if your executor supports Drawing shaders
  - Time: dropdown {'Day','Midday','Afternoon', 'Evening','Night'}, default Day
  - Weather: dropdown {'Clear','Cloudy','Overcast','Fog','Rain','Thunderstorm','Superstorm','Snow'}, default Clear
  - Moon cycle: dropdown {'Auto','New','Waxing Crescent','First Quarter','Waxing Gibbous','Full','Waning Gibbous','Last Quarter','Waning Crescent'}, default Auto — Auto tracks the real lunar phase; applies in Night time
  - Quality: dropdown {'Low','Balanced','High', 'Ultra'}, default High

### [x] BedESP
- Uses: `Controllers.BlockController`, `BasePart`, `MaxHealth`, `TeamId`
- Method: Every bed: bounding box, name (team), health bar / text, distance, in the team colour; own bed hidden; optional distance limit.
- Ours: bw-53 `BwBedEsp*` (SelectionBox + text tag). NOT built: health bar, text background, per-part scales, custom colours
- Test: PRIVATE MATCH 18 Dec: 3 beds tagged with my own hidden, 4 with it shown: 'Orange bed 24/24 380m', 'Pink bed 24/24 380m', 'Yellow bed 24/24 537m', 'Blue bed 24/24 39m'
- Options:
  - Bounding box: toggle, default on
  - Box thickness: slider 1–4 px, default 1
  - Team color: toggle, default on — Colors the box and name with the bed's team color
  - Color: colour, sat 0
  - Name: toggle, default on
  - Name scale: slider 0.1–2, default 1
  - Health bar: toggle, default on
  - Health bar width: slider 1–6 px, default 2
  - Health text: toggle, default off
  - Health scale: slider 0.1–2, default 1
  - Distance: toggle, default on
  - Distance scale: slider 0.1–2, default 1
  - Distance color: colour, sat 0, value 0.85
  - Text background: toggle, default on
  - Scale: slider 0.1–1.5, default 1
  - Hide own bed: toggle, default on — Hides your own team's bed
  - Distance check: toggle, default off
  - Max distance: slider 10–1000 studs, default 250

### [x] BedPlates
- What: Displays blocks over the bed
- Uses: `Storage.Map`, `AbsoluteContentSize`, `BasePart`, `BillboardGui`, `ImageLabel`, `NoBreak`, `TextLabel`, `UIListLayout`
- Method: A plate above every bed with the icon and count of each block type covering it (cells around the bed scanned through the block store), a layer counter, background, scale, own bed optional; refreshed when blocks near a bed change.
- Ours: bw-54 `BwBedPlates*`: text lines instead of icons, cover counted on the first three pyramid layers, refreshed every 0.5 s. NOT built: counter colour
- Test: PRIVATE MATCH 18 Dec: no plate on a bare bed; after BedProtector covered my bed: '2 layers / Blue Wool x33'
- Options:
  - Background: toggle, default on
  - Layer Counter: toggle, default on
  - Counter Text Color: colour, sat 0, value 1
  - Scale: slider 0.5–2, default 1 — Scales the size of the bed defense icons
  - Exclude own bed: toggle, default off — Hides the bed defense plate above your own team's bed

### [x] Chams
- What: Highlights players and NPCs through walls
- Uses: `Controllers.StatefulEntityUtil`, `Controllers.StatefulEntityUtil.uuidToClientEntity`, `BasePart`, `CatvapeChams`, `CatvapeModels`, `EntityUUID`, `ForceField`, `HumanoidRootPart`, `MeshPart`, `ScreenGui`, `SpecialMesh`, `SpotLight`, `SurfaceAppearance`, `ViewportFrame`
- Method: Styles Highlight / Model / X-Ray / ForceField / Neon / Grid ...: fill + outline colours, through walls, teammates, separate colour for visible targets; Model styles redraw the character.
- Ours: bw-53 `BwChams*`: the Highlight style only (team colour). NOT built: the other styles, Visible color, NPC targets
- Test: PRIVATE MATCH 18 Dec through a test switch on myself: 1 Highlight on my character. Not seen on another player (alone)
- Options:
  - (unnamed): targets picker (Players true)
  - Style: dropdown {'Highlight','Model','X-Ray','ForceField', 'Neon','Grid','Scanlines','Hex'}, default X-Ray
  - Model distance: slider 25–1000 studs, default 250 — Players farther than this are skipped by the Model and X-Ray styles. Model only draws players that are behind something, so it needs Through walls
  - Model players: slider 1–20, default 6 — Most players drawn at once in Model style, nearest first, because each one costs frame time
  - Model transparency: slider 0–100 %, default 0 — 0 draws the real model with the game renderer. Above 0 fades the whole model evenly with a screen overlay, which looks softer
  - Fill: toggle, default on
  - Fill color: colour, hue 0, sat 0.73
  - Fill transparency: slider 0–100 %, default 50
  - Outline: toggle, default on
  - Outline transparency: slider 0–100 %, default 0
  - Through walls: toggle, default on
  - Teammates: toggle, default on — Off leaves your own team out
  - Visible color: toggle, default off — Targets in plain sight get their own fill color, hidden ones keep the normal one. Not in Model and X-Ray
  - Visible fill color: colour, hue 0.33, sat 0.73
- Test (1v1, 18 Dec): 1 highlight on the real opponent's character

### [~] CropESP
- Uses: `BasePart`, `HarvestableCrop`
- Method: A label (item display name) on everything tagged `HarvestableCrop`, with text colour, background transparency and scale.
- Ours: bw-54 `BwCropEsp*` (text colour fixed white)
- Test: starts without error; the map had 0 harvestable crops, so no label has been seen
- Options:
  - Transparency: slider 0–1, default 0.5
  - Scale: slider 0.1–1.5, default 1

### [x] ESP
- Uses: `Controllers.InventoryUtil.getInventory`, `Controllers.StatefulEntityUtil`, `Controllers.StatefulEntityUtil.`, `Controllers.Store`, `BasePart`, `EntityUUID`, `EqBoots`, `EqChest`, `EqEnchant`, `EqHand`, `EqHelm`, `EqRank`, `EspLegacy`, `FetchRanks`, `HealthBorder`, `HealthLine`
- Method: Modern style: 2D box (corners / full / rounded / dot), name tag with inline distance + health, health bar, device logo, held item, enchant and rank icons, highlighted players; Legacy style: Drawing-based 2D / 3D / skeleton with equipment and inventory counts.
- Ours: bw-53 `BwEsp*`: a text tag over the head (name, health, distance, held item) in the team colour. NOT built: boxes, health bar, device / enchant / rank icons, Legacy style, inventory counts, highlighted players
- Test: PRIVATE MATCH 18 Dec with Show self: tag read 'UnveiledVIM 100/100 0m / Wood Sword'; gone after off. Not seen on another player (alone)
- Options:
  - Style: dropdown {'Modern','Legacy'}, default Modern — Modern is the current look Legacy is the old script ESP and NameTags
  - (unnamed): targets picker (Players true)
  - Show self: toggle, default off
  - Distance check: toggle, default off
  - Max distance: slider 10–1000 studs, default 250
  - Bounding box: toggle, default on
  - Box style: dropdown {'Corners','Full','Rounded','Dot'}, default Corners — Dot swaps the box for a small dot in their team color, box thickness sets its size
  - Box color: colour, sat 0
  - Box thickness: slider 1–4 px, default 1
  - Name: toggle, default on
  - Name color: colour, sat 0
  - Name scale: slider 0.1–2, default 1
  - Inline tag: toggle, default on — Puts the distance and health inside the name tag like the old NameTags, off shows them under the box
  - Use displayname: toggle, default on
  - Device: toggle, default false — Shows the player's device logo (PC, controller or mobile) on the left of their nametag
  - Health bar: toggle, default on
  - Health bar width: slider 1–6 px, default 2
  - Health text: toggle, default off
  - Health scale: slider 0.1–2, default 1
  - Distance: toggle, default on
  - Distance scale: slider 0.1–2, default 1
  - Distance color: colour, sat 0, value 0.85
  - Background transparency: slider 0–1, default 0.6
  - Scale: slider 0.1–1.5, default 1
  - Held item: toggle, default off — Shows the item they are holding above their name
  - Enchant: toggle, default off — Shows the icon of the enchant they have active
  - Rank: toggle, default off — Shows their ranked division icon, fetched once per player
  - Icon scale: slider 0.2–2, default 1
  - Mode: dropdown { '2D','3D','Skeleton'}, default 2D
  - Filled: toggle, default off
  - Box name: toggle, default off — The name the old ESP drew over the box, separate from the name tag
  - Show background: toggle, default off
  - Font: font picker
  - Transparency: slider 0–1, default 0.5
  - Equipment: toggle, default off — Shows what they are holding, their armor and their kit
  - Inventory: toggle, default off — Shows how many of each listed item they are carrying
  - Inventory items: text list, default {'fireball','glue_projectile','telepearl','tnt'} — Item types to count, empty shows everything they hold
  - Drawing: toggle, default off
  - Highlighted players: text list (placeholder `Username...`) — Highlights matching usernames or display names in a custom ESP color
  - Highlight color: colour, hue 0.85, sat 0.9, value 1
- Test (1v1, 18 Dec): on a real opponent 348 studs away the tag read 'Vex  100/100  348m'

### [x] FPSBooster
- Uses: `Controllers.AppController`, `Controllers.KillEffectController`, `Controllers.KillEffectController.killEffects`, `Controllers.NametagController`, `Controllers.NametagController.addGameNametag`, `Storage.Map`, `ArmorSlot`, `BasePart`, `EnvironmentDiffuseScale`, `EnvironmentSpecularScale`, `GlobalShadows`, `IsBackpack`, `LocalTransparencyModifier`, `MeshPart`, `NoArmorHide`, `PostEffect`, `ProjectileTargeting`, `SurfaceAppearance`
- Method: Cosmetics / accessories of others hidden, animations frozen, clouds folder removed, render quality lowest, shadows, lights, post effects, water, terrain grass, reflections, compatibility lighting, kill effects, visualizers, particles, explosions, nametags; everything restored on off.
- Ours: bw-54 `BwFps*`: accessories, clouds, quality, shadows, lights, post effects, water, grass, reflections, particles, explosions. NOT built: Cosmetics (skins), Freeze animations, Compatibility lighting, Kill effects, Visualizer, Nametags
- Test: PRIVATE MATCH 18 Dec: 54 settings changed (quality 21 -> 1, shadows off, clouds removed); after off quality 21 and shadows back. FPS gain not measured
- Options:
  - Cosmetics: toggle, default on — Hides everyone else's skins, the biggest win of the four. Bodies and held items stay visible
  - Accessories: toggle, default off — Hides everyone else's avatar hats, hair and other accessories. Held items, armor and backpacks stay visible
  - Freeze animations: toggle, default off — Stops everyone else animating, they slide around instead. Unverified on your machine, A/B it yourself
  - Clouds: toggle, default on — Removes the cloud decoration, around 700 parts on most maps
  - Render quality: toggle, default on — Drops the engine render quality to its lowest level
  - Lights: toggle, default on — Turns off every point, spot and surface light in the map
  - Post effects: toggle, default on — Turns off sun rays, depth of field and colour correction, whole render passes the card does every frame. The GUI blur is left alone
  - Water: toggle, default on — Flattens terrain water, no waves and no reflection. Only does anything on maps that have water
  - Terrain grass: toggle, default on — Removes decorative terrain grass meshes on maps that use them
  - Reflections: toggle, default on — Turns off sky reflections and shiny part reflections. The sky reflections stay off when the game turns them back on
  - Compatibility lighting: toggle, default on — Drops the map to compatibility lighting, the cheapest renderer Roblox has
  - Kill effects: toggle, default off — Stops other peoples kill effects from playing
  - Visualizer: toggle, default off — Turns off the games own visual effect helpers
  - Particles: toggle, default on — Stops every particle, trail and beam in the map from rendering
  - Explosions: toggle, default on — Hides TNT, fireball and other explosion effects. The blast itself still happens
  - Nametags: toggle, default off — Hides the game nametags once the match starts

### [x] HeadBlockESP
- What: Shows the range where overhead blocks will stop your head when bridging up
- Uses: `Controllers.BlockController`, `Controllers.GameQueryUtil`, `Storage.Map`, `BasePart`, `CatvapeHeadBlockCeiling`, `CatvapeHeadBlockCeilingHighlight`, `CatvapeHeadBlockRange`, `CatvapeHeadBlockRangeHighlight`, `PlayerGui`
- Method: Around you (Range blocks) every column with a solid block within Height blocks above gets a flat marker at foot level (widened by your hitbox with Hitbox margin) and optionally a marker on the ceiling block; drawn through walls with Highlights.
- Ours: bw-54 `BwHeadBlock*`: neon marker parts, refreshed every 0.5 s. NOT built: Through walls highlight, fill colour, the terrain blockcast for non-block ceilings
- Test: PRIVATE MATCH 18 Dec: 48 markers in the roofed base, 58 after Block-In put a roof over me
- Options:
  - Range: slider 1–10, default 5
  - Height: slider 2–8, default 4
  - Hitbox margin: toggle, default on — Expands the danger zone by your character's width so you see every position that clips your head
  - Ceiling blocks: toggle, default on — Also highlights the lowest overhead blocks that cause each blocked zone
  - Through walls: toggle, default on — Draws the blocked range and ceiling blocks through obstacles
  - Fill color: colour, hue 0, sat 0.85, value 1, opacity 0.35

### [x] ItemESP
- Uses: `Storage.Map`, `BasePart`, `ItemDrop`, `ItemDrops`, `PlacedByUserId`
- Method: A tag on every item drop (name, icon, amount, distance, box), optional traps / pots / beehives, an allow list.
- Ours: bw-53 `BwItemEsp*`: name, amount, distance, allow list. NOT built: icons, boxes, traps, pots, beehives, text background / shadow
- Test: PRIVATE MATCH 18 Dec: 12 drops in the world, 12 tagged, e.g. 'Iron x100'
- Options:
  - Name: toggle, default on — Shows the item name
  - Name scale: slider 0.1–2, default 1
  - Text color: colour, sat 0
  - Icons: toggle, default off — Shows the item icon
  - Icon scale: slider 0.2–2, default 1
  - Amount: toggle, default on — Shows stack amount or beehive bee count
  - Amount scale: slider 0.1–2, default 1
  - Distance: toggle, default off — Shows the distance of the item
  - Distance color: colour, sat 0, value 0.85
  - Text background: toggle, default off
  - Background transparency: slider 0–1, default 0.6
  - Text shadow: toggle, default on — Draws a dark copy of the text behind it so it reads on bright floors
  - Scale: slider 0.1–1.5, default 1
  - Traps: toggle, default off — Also shows traps and landmines, which have no visual at all
  - Your traps: toggle, default on — Also shows the ones your own team placed
  - Trap list: text list, default {'Gloop','Grave','Landmine','Lucky Trap','Snap Trap', 'Spikes','Tesla'}
  - Pots: toggle, default off — Also shows desert pots
  - Beehives: toggle, default off — Also shows beehives with their owner and how many bees are in them
  - Boxes: toggle, default off — Draws a box around each entry
  - Box style: dropdown {'Corners','Full','Rounded'}, default Corners
  - Box color: colour, sat 0
  - Box thickness: slider 1–4 px, default 1
  - Allowed items: text list — Only shows the items in this list, by name or item id. Leave it empty to show every item

### [-] KitDisplay
- What: Lets you see everyone's kit in the match draft
- Uses: `Controllers.ClientScript`, `Controllers.MatchController`, `Controllers.Store`, `Controllers.Store.changed`, `Controllers.StreamerModeController`, `BodyContainer`, `DisguiseDisplayName`, `GuiObject`, `ImageLabel`, `KitDisplayOriginalName`, `KitDisplayRow`, `KitDisplayUserId`, `KitImage`, `MatchDraftApp`, `MatchDraftPlayerCard`, `NickHiderOriginalText`, `PartyBadge`
- Method: _to be written when rebuilt_
- Ours: not built
- Test: only does anything in a ranked match draft, which I do not queue: left for the user to decide with the kit list
- Options:
  - Show previous kits: toggle, default on — Shows the kits each player used in their last 8 games, newest first
  - Parties: toggle, default on — Tags players who are partied together (P1, P2...) using match party data, recent shared-team history, and Roblox friends

### [-] KitESP
- Uses: `Storage.EquippedKit`, `BasePart`, `GargoyleStatueFigure`, `HarvestableCrop`, `PlayingAsKits`, `SheepModel`, `hidden-metal`, `treeOrb`
- Method: _to be written when rebuilt_
- Ours: not built
- Test: kit feature (gargoyle statues, Taliyah eggs, grove orbs ...): waits for the user's kit list
- Options:
  - Distance: toggle, default off — Shows how far away each object is
  - Distance scale: slider 0.1–2, default 1
  - Distance color: colour, sat 0, value 0.85
  - Text shadow: toggle, default on — Draws a dark copy of the text behind it so it reads on bright floors
  - Icon scale: slider 0.2–2, default 1
  - Boxes: toggle, default off — Draws a box around each object
  - Box style: dropdown {'Corners','Full','Rounded'}, default Corners
  - Box color: colour, sat 0
  - Box thickness: slider 1–4 px, default 1
  - Gargoyle statues: toggle, default off — Shows Gargoyle statues even when you are not playing Gargoyle
  - Taliyah eggs: toggle, default off — Shows Taliyah eggs even when you are not playing Taliyah
  - Grove orbs: toggle, default off — Shows Grove spirit orbs even when your kit attribute has not synced yet

### [-] KitSkinChanger
- Uses: `Controllers.AudioManager`, `Controllers.ItemSkinMeta`, `Events.EntityDamageEvent`, `Events.InventoryChanged`, `Storage.Hand`, `Storage.Tools.Sword`, `ArmorInvItem_`, `ArmorInvItem_0`, `ArmorInvItem_1`, `ArmorInvItem_2`, `HandInvItem`, `HumanoidRootPart`, `InventoryFolder`, `ObjectValue`, `UpperTorso`
- Method: _to be written when rebuilt_
- Ours: not built
- Test: SKIPPED under the no-Robux-content rule: shows paid kit skins you do not own (match and lobby versions)
- Options:
  - Kit: dropdown cq.Kits, default All
  - Kit skin: dropdown cq.AllSkins, default None
  - Kit item skins: toggle, default on — Also applies the kit skin's weapon, tool, and armor skins

### [-] SkinChanger
- What: Reskins the items and blocks you hold
- Uses: `Controllers.AudioManager`, `Controllers.InventoryViewmodelController`, `Controllers.ItemSkinMeta`, `Controllers.ItemSkinMeta.getItemSkinMeta`, `Controllers.Store`, `Events.EntityDamageEvent`, `Events.InventoryChanged`, `Storage.Hand.Tool`, `Storage.Hand.Type`, `Storage.Tools.Sword`, `Storage.Tools.Sword.tool`, `BasePart`, `ItemSkin`, `MeshPart`, `RightGripAttachment`, `SkinHidden`, `WeldConstraint`, `item-skin`, `item-skin-types`
- Method: Lets you pick, per item family, any item skin (or special claw models) and shows it on the items you hold: ItemSkin attribute + store entry, model parts swapped from ReplicatedStorage.Items, skin sounds.
- Ours: not built
- Test: SKIPPED under the no-Robux-content rule: it shows paid item skins you do not own (on your screen only). Tell me if you want it anyway
- Options:
  - cy[cU]: dropdown cV, default first entry

### [x] StorageESP
- What: Displays items in chests
- Uses: `AbsoluteContentSize`, `BillboardGui`, `ChestFolderValue`, `ImageLabel`, `ObjectValue`, `TextLabel`, `UIListLayout`
- Method: Above every chest: the icons and amounts of the listed items inside it.
- Ours: bw-53 `BwStorageEsp*`: text lines (item name x amount) instead of icons; empty list = everything
- Test: PRIVATE MATCH 18 Dec: after putting my iron in the team crate: 1 chest tagged 'Iron x210'
- Options:
  - Item: text list
  - Background: toggle, default on
  - Background Color: colour, value 0, opacity 0.5


## Utility (Match)

### [~] FakeLag
- What: Fakes lag to the server, can be used to avoid some anti-cheats
- Uses: `BoxHandleAdornment`, `PhysicsSenderMaxBandwidthBps`, `S2PhysicsSenderRate`
- Method: Cycle: `setfflag('PhysicsSenderMaxBandwidthBps','0')` + `S2PhysicsSenderRate '0'` for a random Latency (250-400 ms), then the normal values for ~5 frames; a box marks the last position the server got; a bar shows the hold.
- Ours: bw-50 `BwFakeLag*`. NOT built: Show bar, Visual Color
- Test: PRIVATE MATCH 18 Dec: setfflag exists on this executor; 5 hold cycles in 2.2 s, normal values restored after off. Whether the server really sees the lag was not measured (nobody to watch me)
- Options:
  - Mode: dropdown {'Dynamic'}, default first entry
  - Show bar: toggle, default on
  - Show your desync position: toggle, default on
  - Visual Color: colour, sat 0, opacity 0.5

### [~] StaffDetector
- Uses: `AbsoluteSize`, `ClanTag`, `ImageLabel`, `StaffViewer`, `StaffViewerPopover`, `StringValue`, `TextLabel`, `UIListLayout`, `UISizeConstraint`
- Method: For every player: known staff user ids, rank >= 100 in group 5774246 (role name shown), staff clan tags (gg, gg2, dv, dv2), staff chat tags (MOD, ADMIN, AC MOD ...). First detection -> Notify / switch profile / Uninject (unload after 9 s). Player viewer lists spectators and roles (compact or full card).
- Ours: bw-53 `BwStaff*`: the four checks, Notify and Uninject, a plain text viewer. NOT built: Profile action, the card-style viewer / Compact, one switch per check on the page (they are settings)
- Test: PRIVATE MATCH 18 Dec, judging myself through a test switch: nothing flagged normally; with a staff clan tag faked on me -> flagged 'Clan (gg)'. Never seen on a real staff member; group-rank and chat-tag checks not exercised
- Options:
  - Mode: dropdown b4, default Notify — What to do when a staff member is detected
  - Profile: dropdown GetProfiles(), default default — Profile to switch to when Action is set to Profile
  - Player viewer: toggle, default off — Shows a list of all spectators, and their roles (not 100% accurate)
  - Compact: toggle, default on — Shows a compacted version of the player viewer, with only the number count of each roles (you can still view each player by hovering over the role)
  - b7: toggle, default on — `Enables the {c.lower(b7)} staff check`

### [~] AntiSuffocate
- What: Teleports you up out of blocks that are placed on top of you
- Uses: `Controllers.BlockController`
- Method: Loop (0.05 s): a block in the cell 4.5 studs above your soles for 0.25 s -> root CFrame raised in 3-stud steps until the cells at +0.5, +2.5, +4.5 are free (max 30), velocity zeroed.
- Ours: bw-31 `BwAntiSuffocate`
- Test: Not exercised (needs me buried in blocks: place wool over my head in a test)
- Test (private match, 18 Dec late): could not make the condition: a block 'placed' in my own head cell was not created (0 lifts)

### [-] AutoMatchDodge
- What: Holds you on the loading screen so you can leave a match before it counts
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `Controllers.MatchController`, `Controllers.MatchDraftController`, `Controllers.SettingsController`, `Controllers.Store`, `Storage.MatchState`, `FetchRanks`, `GetSettings`, `MatchDraftApp`, `PlayerConnected`, `PlayingAsKits`, `RequestProfileData`, `SettingsUpdateAll`, `UserInputType`
- Method: Their loader holds the join on the loading screen with a namecall hook installed before the game loads; in the match it scores every opponent from fetched stats (win rate, K/D, rank, kit, level...) and, in ranked queues by default, tells you to leave when more than one opponent scores higher, or when your team is smaller; otherwise it releases the load after Load timeout.
- Ours: not built
- Test: skipped for now: it needs a hook that runs before the game loads (our hub starts later) and by default only acts in ranked queues, which I do not queue. Come back at the end
- Options:
  - Mode: dropdown {'Auto','Manual'}, default Auto — Auto loads in after the timeout unless a check says to dodge, Manual waits for you to press Load
  - Load: button — Loads into this match now
  - Load timeout: slider 1–90, default 45 — Loads into the match after this long unless a check says to dodge
  - Skill check: toggle, default on — Dodges when more than one opponent looks "better" than you from their stats (not 100% accurate)
  - Rank check: toggle, default on — Only dodges in ranked queues, any other match just loads
  - Player check: toggle, default off — Dodges when your team has fewer players than an enemy team
  - Players whitelist: text list — Players that will be on your team if they are in the server

### [x] AutoPearl
- What: Automatically throws a pearl onto nearby ground after falling a certain distance.
- Uses: `Controllers.Store`, `Storage.CannonFlight`, `Storage.ClutchUntil`, `Storage.Desyncing`, `Storage.Hand.Tool`, `Storage.Inventory.hotbarSlot`, `Storage.Map`, `Storage.Pearling`, `InflatedBalloons`, `InventorySelectHotbarSlot`, `ProjectileShooter`
- Method: Loop: falling below the last ground spot with no ground under you (or falling fast with nothing within 60 studs), not while Fly / LongJump / AntiFall / InfiniteJump / Clutch are handling it: after Throw delay the telepearl is put in hand and fired (their projectile helper) at ground found on rings 0..36 studs around you, re-thrown if it fails; Pearl check blocks a second throw while yours flies; then Switch back (delay / wait for landing).
- Ours: bw-49 `BwAutoPearl*` (pearl put in hand on the server with SetInvItem); bw-64 added the path-clear check on the throw (arc walked in 0.05 s steps, must reach the target or stop within 5 studs of it). NOT built: Legit switch, Wait for landing
- Test: PROVEN 18 Dec in a private match with bw-64 (pearls from `/i telepearl 16`): stepped off a bridge 40 studs above the island over the void -> pearl thrown 0.17 s after leaving (9 studs below the bridge), 1.03 s after leaving I stood on the island, 26 studs back from where I fell, same life, 15 -> 14 pearls. Before the path check (bw-63) two same drops both ended in death although the server accepted the throw. Not tested: Limit to item, throw delay, switch back; "off" was not proven by a death.
- Options:
  - Pearl check: toggle, default on — Won't throw another pearl while one of yours is still flying
  - Limit to item: toggle, default off — Only throws while you're holding a pearl
  - Throw delay: range slider 0–1, default 0–0 — Random wait in seconds after falling into the void before pulling out and throwing the pearl
  - Legit switch: toggle, default on — Shows the switch to the pearl on your own screen too
  - Switch back: toggle, default on — Goes back to what you were holding after the throw
  - Switch back delay: range slider 0–2, default 0.1–0.2 — Random wait in seconds between both ends before switching back
  - Wait for landing: toggle, default off — Holds the pearl until it lands, then switches back

### [~] AutoPearlAggro
- What: Throws your pearl to the spot an enemy's pearl will land on, the moment they throw it Skips pearls that fall into the void, land closer to you than the thrower stood, or that your pearl can't reach
- Uses: `Controllers.ClientScript`, `Storage.Hand.Tool`, `Storage.Map`, `ProjectileLaunchClient`, `ProjectileShooter`
- Method: Enemy pearl launches (`ProjectileLaunchClient` / ProjectileLaunched): follow their arc to where it lands; if that is within Distance limit, at least 12 studs away and not closer to me than the thrower stood, my pearl is fired there (double speed with Fast pearl, repeated at normal speed if refused), with cooldown, min health, pearl check, switch back.
- Ours: bw-61 `BwPearlAggro*`. NOT built: Legit switch, Wait for landing, Pearl check, the repeat at normal speed
- Test: PRIVATE MATCH 18 Dec: listens while on, stops after off. Needs an enemy throwing a pearl and me holding one: not exercised
- Options:
  - Legit switch: toggle, default on — Shows the switch to the pearl on your own screen too
  - Switch back: toggle, default on — Goes back to what you were holding after the throw
  - Switch back delay: range slider 0–2, default 0.1–0.2 — Random wait in seconds between both ends before switching back
  - Wait for landing: toggle, default off — Holds the pearl until it lands, then switches back
  - Pearl check: toggle, default on — Won't throw another pearl while one of yours is still flying
  - Distance limit: slider 10–200 studs, default 150 — Ignores enemy pearls that land farther away than this
  - Min health: slider 0–100, default 0 — Won't follow a pearl while your health is below this, 0 turns the check off
  - Cooldown: slider 0–5 s, default 1 — Shortest wait between two throws
  - Fast pearl: toggle, default on — Throws your pearl at double speed so you land sooner If the server ever refuses it, the throw is repeated at normal speed
  - Limit to item: toggle, default off — Only throws while you're holding a pearl

### [x] AutoQueue
- What: Automatically queues after the match ends.
- Uses: `Controllers.QueueController`, `Controllers.Store`, `Events.EntityDeathEvent`, `Events.MatchEndEvent`
- Method: _to be written when rebuilt_
- Ours: see test
- Test: ours exists since bw-12: lobby AutoQueue (`BwAutoQueue` + mode) joined every test match; after a match ends you are sent to the lobby and it queues again there
- Options:
  - Delay: slider 0–10 s, default 0 — How long to wait after the match ends, or after your final death when you are solo, before queueing
  - Random: toggle, default off — Chooses a random mode

### [~] AutoShoot
- Uses: `Controllers.AbilityController.cooldownController`, `Controllers.ClientScript`, `Controllers.GameAnimationUtil`, `Controllers.IdUtil.generateId`, `Controllers.Store`, `Controllers.SwordController`, `Controllers.ViewmodelController`, `Controllers.ViewmodelController.playAnimation`, `Storage.Hand.Tool`, `Storage.Hand.Type`, `Storage.Inventory.hotbar`, `Storage.Inventory.hotbarSlot`, `InventorySelectHotbarSlot`, `ProjectileFire`
- Method: While the held item is a sword swung within the last 0.2 s (for Charge Delay): each launcher on the hotbar whose ammo is in Projectiles (arrow, snowball; kit items optional) and that is off cooldown is switched to and fired at the first enemy inside FOV (ProjectileFire with a solved arc), then the sword is selected again; Fire Rate / Switch Delay are random waits.
- Ours: bw-50 `BwAutoShoot*` (ranges are settings, only FOV is on the page; server-side hand switch). NOT built: Use Kit Items, Auto Frosty, wall check
- Test: starts without error; needs an enemy in front of me while swinging: not exercised
- Options:
  - (unnamed): targets picker (Players true, Walls true)
  - Projectiles: text list, default {'arrow','snowball'}
  - Use Kit Items: toggle, default off — Also shoots items that belong to a kit, like frost staffs, spellbooks and chakrams
  - Auto Frosty: toggle, default off — Also shoots sophia's frost staff, swapping it out of mist mode on its own
  - Fire Rate: range slider 0–1, default 0.05–0.12
  - Charge Delay: range slider 0–2, default 0.25–0.75 — How long your sword has to swing for before auto swapping
  - Switch Delay: range slider 0–1, default 0.02–0.04
  - FOV: slider 1–360 degrees, default 360 — Only shoots enemies inside this angle around where your camera looks, 360 shoots whatever your character faces

### [x] AutoVoidDrop
- What: Drops your iron, gold, diamonds and emeralds when you fall into the void so your team can pick them up
- Uses: `Controllers.ClientScript`, `Storage.Map`, `Storage.MatchState`, `ClientDropTime`, `DropItem`, `InflatedBalloons`, `OwlLiftForce`, `ProjectileShooter`, `ResetCharacter`
- Method: Loop: once Y is below (lowest map block - 44) and no balloon / Fly / owl (`OwlLiftForce`) / pearl would save you, each of iron, diamond, emerald, gold is dropped with `Client:Get('DropItem'):CallServer{item = tool, amount}`; with Reset on, `Client:Get('ResetCharacter'):SendToServer()` follows.
- Ours: bw-31 `BwVoidDrop*`. Pearl check only looks at a carried telepearl (theirs also watches pearls in flight)
- Test: PRIVATE MATCH 18 Dec: carrying 73 iron I walked off an edge; 2 s later (106 studs down) the iron was dropped with DropItem and the character reset (Reset on). Owl / pearl checks not exercised
- Options:
  - Owl check: toggle, default on — Keeps your items while an owl is carrying you
  - Reset: toggle, default off — Resets your character right after dropping so you respawn sooner

### [~] CheatDetector
- What: Watches everyone else for cheats, and only says something once it can rule out lag, knockback and kits
- Uses: `Controllers.BlockController`, `Controllers.InventoryUtil.getInventory`, `Events.EntityDamageEvent`, `Storage.MatchState`, `AntiFall`, `BasePart`, `BreakStrikes`, `ChestFolderValue`, `ChestSteal`, `FastBreak`, `ForceField`, `InflatedBalloons`, `KillauraStrikes`, `LastTeleported`, `PlacedByUserId`, `ReachStrikes`
- Method: Per other player, with strikes that build and decay (Lenient / Balanced / Strict thresholds), skipped when my ping is high or they were just hit / teleported: Speed (ground distance over walk speed + margin), Fly (same height in mid air, nothing within 18 studs below), AntiFall (stops or rises over the void without upward speed), Killaura / Reach (from damage events: hit without swing, hit from too far), FastBreak, Scaffold, ChestSteal (chest contents changing with nobody near), Device (UserInputType attribute GAMEPAD / CONSOLE).
- Ours: bw-51 `BwCheat*`: Speed, Fly, AntiFall, Device. NOT built: Killaura, Reach, FastBreak, Scaffold, ChestSteal checks
- Test: PRIVATE MATCH 18 Dec, judging myself through a test switch (nobody else there), Strict: 0 flags standing still; a faked GAMEPAD device was flagged at once; 3.6 s of running with my Speed on (23 studs/s, inside the limit) was not flagged. Fly / AntiFall checks not exercised; never seen on a real other player
- Options:
  - Strictness: dropdown {'Lenient','Balanced','Strict'}, default first entry — Lenient never guesses, Strict catches more but can flag a laggy player
  - cK: toggle, default on — cK=='Device'and'Flags players whose device is set to console'or nil
- Test (1v1, 18 Dec): flagged the opponent once: 'may be cheating (device is set to console)' (he really reports a console device, so that check does what it says; whether to call that cheating is their wording). No speed / fly flag on a normal player
- Test (1v1 no. 2, 18 Dec): a whole 2-minute fight against a normal player: 0 flags (quiet, as it should be)

### [x] Clutch
- What: Automatically places blocks to save you from the void or fatal falls.
- Uses: `Controllers.BlockController`, `Controllers.BlockCpsController.lastPlaceTimestamp`, `Controllers.BlockPlacementController`, `Controllers.Store`, `Storage.BlockPlacer`, `Storage.CannonFlight`, `Storage.ClutchUntil`, `Storage.Desyncing`, `Storage.Hand`, `Storage.Hand.Tool`, `Storage.Inventory.`, `Storage.Inventory.hotbar`, `Storage.Inventory.hotbarSlot`, `Storage.Inventory.inventory.items`, `AutoPearl`, `ClutchBlockCount`, `DenyBlockPlace`, `InflatedBalloons`, `InventoryAddToHotbar`, `InventorySelectHotbarSlot`, `IsCasting`, `ProjectileShooter`, `TextLabel`
- Method: While falling: void under you / the fall would kill / fallen more than x blocks -> aims (silently or by turning the camera) at the cell under your feet and places blocks until you stand; can staircase back up, limit blocks per save, return to the last slot, damp your slide.
- Ours: bw-49 `BwClutch*`: places the block under the feet directly (no aiming). NOT built: camera aim (Silent aim off, Speed, Reset angle), Return to last slot, Clutch move delay, Allow staircase up, Show block count
- Test: PRIVATE MATCH 18 Dec: walked off the island edge at y 31 with NoFall off -> caught on my own wool at y 13 (18 studs lower), 1 wool used, health still 100. It catches late; lethal-fall and x-blocks triggers not exercised
- Options:
  - On lethal fall: toggle, default on — Clutches when a fall onto solid ground would kill you
  - On more than x blocks: toggle, default off — Triggers once you have fallen more than the configured number of blocks
  - Blocks: slider 1–20 BlockSuffix, default 5
  - Silent aim: toggle, default on — Places blocks without moving your visible camera
  - Speed: slider 1–30, default 15 — How fast your camera rotates toward blocks when Silent aim is off
  - Reset angle: toggle, default on — Returns your camera back to its original angle after clutching
  - Reset angle delay: slider 0–20 TickSuffix, default 3 — Delay in ticks before returning your camera angle
  - Return to last slot: toggle, default on — Switches back to the item you were holding after clutching
  - Return delay: slider 0–20 TickSuffix, default 3 — Delay in ticks before returning to your previous hotbar slot
  - Clutch move delay: slider 0–10 TickSuffix, default 0 — Briefly dampens horizontal momentum after landing a clutch so you don't slide off
  - Fail delay: slider 0–1000 ms, default 100 — Delay before retrying after a failed placement
  - Allow staircase up: toggle, default on — Places blocks beneath you as you jump so you can climb back up onto the island
  - Show block count: toggle, default off — Shows your remaining usable blocks below the crosshair
  - Limit blocks: toggle, default off — Caps how many blocks Clutch can place in a single save
  - Max blocks: slider 1–16 BlockSuffix, default 4
  - Held whitelist: toggle, default off — Only clutches while you are already holding a usable block

### [x] DeviceSpoofer
- What: Spoofs the device you show up as to the server
- Uses: `Controllers.ClientScript`, `Controllers.UserInputController`, `SendUserInputType`
- Method: Wraps `UserInputController:getUserInputType()` to answer the chosen device and sends `SendUserInputType{userInputType='MOBILE'|'PC'|'GAMEPAD'}`; the real one is sent again when switched off.
- Ours: bw-49 `BwDeviceSpoofer*`
- Test: PRIVATE MATCH 18 Dec: the game's own device answer PC -> MOBILE -> PC after off, MOBILE sent to the server without error. What other players see was not checked (alone in the match)
- Options:
  - Device: dropdown {'Mobile','PC','Gamepad'}, default first entry

### [~] InfiniteKrystal
- What: Keeps Krystal's skating momentum maxed out
- Uses: `Controllers.GlacialSkaterController`, `Storage.EquippedKits`
- Method: Wraps `GlacialSkaterController.updateMomentum`: sets `self.momentum = 1000` and `lastMomentumReport` before each call; Kit check = only with the glacial_skater kit.
- Ours: bw-31 `BwKrystal*`
- Test: Not exercised (needs the Krystal kit: check whether it is owned)
- Options:
  - Kit check: toggle, default on — Only keeps momentum maxed while you have the Krystal kit

### [-] KitExtender
- What: Pushes kit movement abilities further than the game intends
- Uses: `Controllers.AbilityController`, `Storage.EquippedKits`, `CatController`, `DaoController`, `HumanoidRootPart`, `JadeHammerController`, `VoidAxeController`, `VoidDragonController`, `dashForward`, `dismountWall`, `flapWings`, `useJadeHammer`, `useVoidAxe`
- Method: _to be written when rebuilt_
- Ours: not built
- Test: kit feature: waits for the user's kit list (USER 18 Dec 15:35)
- Options:
  - cE. Name: toggle, default off — cE.Tooltip
  - `{cE.Name} multiplier`: slider 1–5 x, default 2
  - Kaida summon range: toggle, default off — Lifts the cap on how far away the summon circle can land
  - Summon range: slider 45–120 studs, default 75
  - Kit check: toggle, default on — Only extends an ability while you have the kit it belongs to

### [x] MatchHistoryViewer
- What: Opens the match history viewer
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `MatchHistoryApp`, `RequestMatchHistory`, `match-history`, `match-history-moderation-app`, `offline-player-util`
- Method: Opens the game's MatchHistoryModerationApp for my own account through the AppController, then fills it from `RequestMatchHistory:CallServer(myName)`.
- Ours: bw-51 `BwMatchHistory` (a one-shot switch)
- Test: PRIVATE MATCH 18 Dec: window opened, 10 matches returned and shown; closed again. Lobby not tried (same code)

### [~] NickHider
- Uses: `Controllers.GamePlayerUtil.getGamePlayer`, `GuiObject`, `PlayerGui`, `PlayerKitFrame`, `PlayerName`
- Method: Collects my name / display name (everyone's with Hide others) and replaces them in every TextLabel / TextButton / TextBox under PlayerGui, CoreGui, the hub's gui and my character (re-applied when the text changes); wraps the game player object's getUsername / getDisplayName / getClanTag / getLevel; Hide kit hides my kit icon in the tab list.
- Ours: bw-50 `BwNickHider*` (name comes from the setting `BwNickHiderName`, no text box yet). NOT built: Hide kit
- Test: PRIVATE MATCH 18 Dec: starts, the game's lookups are wrapped, 1 text replaced; but no label in my PlayerGui showed my name at that moment, so the on-screen effect has not really been seen. Re-check with the tab list open
- Options:
  - Name: text box, default `hidden`
  - Hide others: toggle, default off — Hides every player's username and level
  - Hide chat tags: toggle, default off — Hides your clan tag wherever it shows
  - Hide level: toggle, default off — Hides your level wherever it shows
  - Hide kit: toggle, default off — Hides your kit icon in the tab list

### [x] PickUpRange
- What: Picks up items from a farther distance
- Uses: `Controllers.AudioManager`, `BasePart`, `ClientDropTime`, `ItemDrop`, `PickupItemDrop`
- Method: Loop (0.1 s): every part tagged `ItemDrop` within Range (not just dropped by me: `ClientDropTime`) -> `Client:Get('PickupItemDrop'):CallServerAsync{itemDrop = part}`; plays the pickup sound.
- Ours: bw-31 `BwPickUp*` (no sound)
- Test: PRIVATE MATCH 18 Dec: walking toward an iron drop and asking each step, the server answered false at 9.3 and 8.3 studs and TRUE at 7.1 studs (the drop came to me without touching it). So the call works and the server's own limit is between 7.1 and 8.3 studs: the Range slider's top value of 10 gains nothing past about 8
- Options:
  - Range: slider 1–10 studs, default 10
  - Feet Check: toggle, default off

### [x] Scaffold
- What: Helps you make bridges/scaffold walk.
- Uses: `Controllers.BlockController`, `Controllers.BlockCpsController`, `Storage.Hand`, `Storage.Inventory.inventory.items`, `ImageLabel`, `SelectionBox`, `TextLabel`
- Method: Blocks are on a 3-stud grid: `BlockEngine:getBlockPosition(world)` -> cell, `getStore():getBlockAt(cell)`. Each frame the cell under the feet (and Expand cells ahead along MoveDirection) is filled with their own `BlockPlacer.new(BlockEngine, 'wool_white')`: `placer.blockType = item; placer:placeBlock(cell)`, wool first, at the game's place rate. Tower: Space held -> block under you + lift.
- Ours: bw-20 `BwScaffold*` (own BlockPlacer instance: the controller's exists only while a block is held). NOT built: Tower mode 'Block up' (Jump only), Visual + Outline Color, HUD Position + Block Count HUD
- Test: MATCH 18 Dec: walked 40 studs straight out over the void in 3.6 s with no height loss, 6 wool used (16 -> 10). TOWER WORKS (private match 18 Dec, bw-32: Space held 4 s = +9.0 studs on 3 blocks, 3 wool used; default on again). The earlier failures: TOWER STILL DOES NOT WORK after the bw-22 rewrite (third test: 8 placements in 4 s, no height gained, and I ended boxed in with blocks on 3 sides of my cell, humanoid stuck in Climbing); default stays OFF. Earlier: TOWER DOES NOT WORK (same day, second test): holding Space for 2.5 s used 21 wool and lifted me 0.3 studs; its default is OFF in ours until fixed (theirs first finds the lowest free cell under the feet, needs a neighbouring block, and never places the same cell twice within 0.5 s: `Climb` in their chunk). Downwards and Expand > 1 not tried
- Options:
  - Expand: slider 1–6, default 1
  - Tower: toggle, default on — Goes up while you hold jump
  - Tower mode: dropdown {'Jump','Block up'}, default Jump — Jump - Pushes you up and scaffolds under you Block up - Places blocks into you so they lift you, without jumping, and keeps you centered while standing still
  - Downwards: toggle, default on
  - Diagonal: toggle, default on
  - Limit to items: toggle, default off
  - Require mouse down: toggle, default off
  - Visual: toggle, default off — Renders an overlay on the block about to be placed
  - Outline Color: colour, value 0
  - HUD Position: text box, default `0,60`
  - Block Count: toggle, default off — Open the menu and drag the HUD to move it

### [x] SetEmote
- Uses: `Controllers.EmoteController`, `Controllers.GameAnimationUtil`, `BillboardGui`, `ImageLabel`, `MoveDirection`, `PlayingEmote`
- Method: Finds the emote in EmoteMeta, sets my character's `PlayingEmote` attribute, plays its begin sound and its animation (or shows its picture above my head), stops after 6 s or when I move.
- Ours: bw-51 `BwSetEmote` + setting `BwSetEmoteName` (default nightmare; no drop-down yet). NOT built: begin sound, stop-on-move
- Test: PRIVATE MATCH 18 Dec: 'nightmare' -> attribute set and its animation playing on my character. What other players see was not checked (alone)
- Options:
  - Emote: dropdown cC, default nightmare

### [~] StunDisabler
- What: Stops lassos, debuffs and traps from taking control of you
- Uses: `Controllers.ClientScript.`, `Controllers.ClientScript.Get`, `Controllers.VignetteController`, `Controllers.VignetteController.enableOnScreenEffects`, `StatusEffect_dizzy`, `StatusEffect_werewolf_fear`, `StepOnTeleportBlock`, `StepOnVoidPortal`, `TriggerInvisibleLandmine`, `dizzy-status`, `werewolf-fear-status`
- Method: Anti lasso: an Accessory with a `Rope` child added to my character -> my root is anchored until it is destroyed (+0.5 s), with Chance / Only when targeting. Anti effect: `RunService:UnbindFromRenderStep('dizzy-status' / 'werewolf-fear-status')` when those status effects start; VignetteController.enableOnScreenEffects = false + destroyAllVignettes. Trap disabler: the remote lookup `Client:Get(name)` answers a do-nothing object for TriggerInvisibleLandmine / StepOnTeleportBlock / StepOnVoidPortal.
- Ours: bw-50 `BwStun*` (options are read when it is switched on)
- Test: PRIVATE MATCH 18 Dec, mechanics only: landmine report swallowed while on and real again after off (teleport-block report untouched, its default); vignettes true -> false -> true; the dizzy handler ran when I set the dizzy attribute on myself. No lasso, toad, werewolf or trap was there to prove it against the real thing
- Options:
  - Anti lasso: toggle, default on — Prevents you from getting pulled by lasso projectile.
  - Chance: slider 0–100 %, default 100
  - Only when targeting: toggle, default off
  - Anti effect: toggle, default on — Throws away the parts of a debuff the game plays on your own client
  - Dizzy: toggle, default on — Stops the dizzy toad swinging your walk direction around, the slow itself is on the server
  - Werewolf fear: toggle, default on — Stops the werewolf tail walking you away from it
  - Vignettes: toggle, default on — Clears the coloured screen border frozen, decay, soaked and the rest put over your view
  - Trap disabler: toggle, default on — Drops the reports the game makes you send when you walk into a trap
  - Landmines: toggle, default on — Stops invisible landmines from detonating on you
  - Teleport blocks: toggle, default off — Stops teleport blocks from moving you
  - Void portals: toggle, default off — Stops void portals from moving you, this also blocks your own


## World (Match)

### [~] FastProxPrompt
- What: Shortens how long you have to hold proximity prompts
- Method: Signal: on `ProximityPromptService.PromptButtonHoldBegan` a timer of HoldDuration x Modifier% then `fireproximityprompt(prompt)`; cancelled on hold end. Property: on PromptShown the prompt's HoldDuration is multiplied, restored on PromptHidden.
- Ours: bw-34 `BwFastPrompt*`
- Test: Starts without error in the private match; no prompt was held with it yet
- Options:
  - Mode: dropdown {'Signal' ,'Property'}, default Signal — Signal - Fires the prompt early and leaves it alone Property - Writes the shorter hold time onto the prompt
  - Modifier: slider 0–100 %, default 50

### [x] Freecam
- What: Flies your camera around and through walls without moving your character WASD to move, E and Q for up and down, shift to slow down
- Uses: `CameraType`, `ImageButton`, `ImageRectOffset`, `JumpButton`, `PlayerGui`, `PlayerModule`, `TouchControlFrame`, `TouchGui`
- Method: Finds the game's camera controller (upvalue of a CameraType-changed listener), wraps `activeCameraController.GetSubjectPosition` to return a point moved with WASD / E / Q (Shift = quarter speed); the movement keys are sunk with ContextActionService so the character stays put.
- Ours: bw-49 `BwFreecam*` (touch jump-button handling for phones not built)
- Test: PRIVATE MATCH 18 Dec, speed 50: 1 s of forward + up moved the camera 72 studs while the character moved 0.0; switched off -> camera back on the character
- Options:
  - Speed: slider 1–150 studs, default 50

### [~] PhasePlace
- What: Allows you to place blocks through opponents
- Uses: `BasePart`, `BlockEngine_Select_IgnorePlaceMode`
- Method: Sets the attribute `BlockEngine_Select_IgnorePlaceMode = true` on every part of every other player's character (new parts and respawns too); cleared when off.
- Ours: bw-34 `BwPhasePlace`
- Test: Starts without error; needs another player standing in the way to show the effect

### [x] PromptExtender
- What: Lets you use proximity prompts from further away
- Uses: `MaxActivationDistance`, `ProximityPrompt`
- Method: Every ProximityPrompt in workspace (and new ones) gets MaxActivationDistance + Extra; restored when switched off.
- Ours: bw-34 `BwPromptReach*`
- Test: PRIVATE MATCH 18 Dec: 20 prompts changed; a sample (broken_enchant_table) went 6 -> 11 studs and back to 6 when switched off
- Options:
  - Extra activation range: slider 0–10 studs, default 5

### [~] Anti-AFK
- What: Lets you stay ingame without getting kicked
- Uses: `Controllers.ClientScript`, `AfkInfo`
- Method: Disables the `Player.Idled` connections and the Heartbeat connection whose constants include `AfkInfo`, then sends `Client:Get('AfkInfo'):SendToServer{afk = false}`.
- Ours: bw-31 `BwAntiAfk`
- Test: Not exercised (the lobby probe returned before reaching it)

### [x] AutoTool
- Uses: `Controllers.AppController`, `Controllers.BlockBreakController`, `Controllers.BlockPlacementController`, `Controllers.BlockPlacementController.blockPlacer`, `Events.InventoryChanged`, `Storage.BlockPlacer`, `Storage.BreakCallbacks`, `Storage.Hand.Tool`, `BindableEvent`, `NoBreak`, `block-break`
- Method: When you start breaking (Break) or aim at (Look) a block: the block's item-meta gives `block.breakType`; the carried tool with the best `breakBlock[breakType]` is selected on the hotbar; Look can put the old item back when you look away.
- Ours: bw-40 `BwAutoTool*` (ray from the mouse position, 30 studs; hotbar slot chosen with the store's InventorySelectHotbarSlot, SetInvItem if the tool is not on the hotbar)
- Test: PRIVATE MATCH 18 Dec, Look mode: holding the stone sword and aiming at a marble pillar -> wood pickaxe in 0.02 s; aiming at nothing -> stone sword back in 0.02 s. Break mode (mouse held) not exercised
- Options:
  - Mode: dropdown {'Look','Break'}, default Break — Look swaps while you are still aiming at the block, Break swaps on the first hit like it used to
  - Switch back: toggle, default off — Puts the item you were holding back once you look away

### [x] BedAssist
- Uses: `Controllers.AppController`, `Controllers.BlockBreakController`, `Controllers.BlockBreakController.blockBreaker`, `Controllers.BlockController`, `Controllers.GameQueryUtil`, `Storage.Hand.Tool`, `Storage.MatchState`, `BedShieldEndTime`, `BoxHandleAdornment`, `DenyBlockBreak`, `NoBreak`
- Method: Near an enemy bed (Range, inside View angle): a cheapest-path search (Dijkstra over neighbouring blocks, cost = hits needed with the held tool) picks the block to break next; Camera mode turns the camera to it at Aim speed, Silent mode re-aims the game's own block-break ray instead (wraps blockBreaker.hitBlock / getMouseInfo); Auto mine hits once aimed; Mine bed continues onto the bed; path boxes drawn.
- Ours: bw-48 `BwBedAssist*`. Simpler: the block to break is the first one a straight line from my head to the bed meets (no path search); Silent mode simply sends the hit (no ray wrap); the path visual outlines only the current block. NOT built: Show aim direction + colour
- Test: PRIVATE MATCH 18 Dec, Silent, Mine bed off, as the other team next to my BedProtector cover: 2 cover blocks destroyed in 5 s (8 hits), bed health stayed 24. Camera mode and Mine bed on not exercised here (bed breaking itself is proven under Nuker)
- Options:
  - Mode: dropdown dt, default dt[1] — Mouse - Moves your mouse onto the block Camera - Turns your camera, only while you are in first person Silent - Leaves your camera alone, turns your character and sends your mining clicks to the block
  - Show aim direction: toggle, default off — Draws an arrow at your feet pointing where Silent mode is actually aiming you
  - Aim direction color: colour, hue 0.44, sat 1, value 1, opacity 1
  - Aim speed: slider 1–20, default 7
  - Range: slider 1–30 studs, default 18 — Never goes past the game's normal mining reach
  - View angle: slider 5–180 degrees, default 60 — How far from your crosshair a block can be, 180 allows every direction
  - Auto mine: toggle, default on — Mines once the aim is on the block, turn off to only get the aim
  - Mine bed: toggle, default on — Mines the bed once it is visible, turn off to stop when the defense is open
  - Limit to tools: toggle, default on — Only works while you hold something that breaks blocks
  - Path visual: toggle, default on — Highlights every block on the path into the bed (blue = breaking now, green = next blocks, red = bed)

### [x] BedProtector
- What: Builds a defense around your bed or patches holes in your bed defense
- Uses: `Controllers.AnimationUtil.`, `Controllers.AnimationUtil.playAnimation`, `Controllers.BlockController`, `Controllers.BlockCpsController`, `Controllers.BlockCpsController.lastPlaceTimestamp`, `Storage.Hand.Tool`, `Storage.Hand.Type`, `Storage.Inventory.inventory.items`, `Storage.PlaceCPS`, `BasePart`, `TeamId`
- Method: Build: for layer 1..Layers the offsets of a stepped pyramid around the bed (in the bed's own space) are filled with blocks, strongest block on the inner layer (Prefer strongest: on every layer), only points within Place Range of you, at the game's place rate. Patch: listens to the block-break event and puts back blocks enemies broke inside Defense Radius (whitelist wool/obsidian). Auto Layer counts existing layers.
- Ours: bw-48 `BwBedProtector*`, Build mode only. NOT built: Patch mode (+ Whitelist, Defense Radius, No Animation), Auto Switch, Auto Layer
- Test: PRIVATE MATCH 18 Dec, On Key, 2 layers, 10 studs from my bed: 20 wool placed in 2.1 s (layer 1: 10 of 12 cells filled, layer 2: 17 of 24; the rest were outside the 15-stud Place Range)
- Options:
  - Mode: dropdown {'Build','Patch'}, default Build — Build places layers of your strongest blocks around the bed Patch puts back the blocks an enemy broke out of your defense
  - Trigger: dropdown {'Toggle','On Key'}, default Toggle
  - Place Range: slider 1–60, default 15
  - Wool only: toggle, default off — Only uses wools to defend the bed.
  - Auto Switch: toggle, default off
  - Prefer strongest: toggle, default off — Always uses the strongest block you carry Build puts it on every layer instead of only the first, Patch uses it even when you still have the block that was broken
  - Blacklist: text list, default {'siege_tnt','tnt'}
  - Auto Layer: toggle, default off — Counts the layers already placed around your bed and keeps that many filled
  - Layers: slider 1–6, default 2 — How many layers go around your bed. Your strongest block goes closest to it, and your weakest one is reused when you have fewer block types than layers
  - Whitelist: text list, default {'wool','obsidian'}
  - Defense Radius: slider 3–30 studs, default 15 — How far out from the bed still counts as your defense
  - No Animation: toggle, default off — Hides the arm swing every patched block would otherwise play

### [x] Block-In
- What: Automatically blocks you in by building walls around you
- Uses: `Controllers.BlockController`, `Controllers.BlockCpsController.lastPlaceTimestamp`, `Controllers.BlockPlacementController`, `Controllers.BlockPlacementController.disabled`, `Storage.Inventory.hotbar`, `Storage.Inventory.inventory.items`, `Storage.Map`, `Storage.PlaceCPS`, `BasePart`, `IsCasting`
- Method: Origin = your block cell; pattern = floor if missing, 4 sides at foot height, 4 at head height, roof (enemy-facing sides first); placed with their Place helper at the place rate. On bind: once (Auto Patch keeps refilling); When near: while on an enemy bed (14 studs). Legit turns you toward each side and uses your CPS; Blatant can hold you centred. Block priority lowest cost / hardest, Switch + Return to last slot, Wool only, Blacklist.
- Ours: bw-48 `BwBlockIn*`. NOT built: Legit turning, Switch / Return to last slot (blocks are placed without holding them), enemy-facing order
- Test: PRIVATE MATCH 18 Dec, Blatant, On bind: 9 of 9 cells around me filled (4 + 4 sides, roof) with 9 wool, then switched itself off. When near / Auto Patch not exercised
- Options:
  - Mode: dropdown {'On bind','When near'}, default On bind — On bind blocks you in once per keypress, When near keeps you blocked in while you are on an enemy bed
  - Bed checker: toggle, default off — `Won't turn on, and turns itself off with a warning, whenever you are not within { cZ} studs of an enemy bed that has blocks around it`
  - Auto Patch: toggle, default off — On bind only. Stays on after blocking you in and refills any wall block that gets broken, or rebuilds around you when you drop to a lower level, until you turn the module off yourself. In Legit mode your character silently turns toward each side block it patches and back afterwards
  - Placement mode: dropdown {'Legit','Blatant'}, default Legit — Legit uses your placement speed and lets you move freely, Blatant builds at the normal limit with optional centering
  - Center: toggle, default on — Holds you in the middle of your block while it builds, so no side gets skipped
  - Block priority: dropdown {'Lowest cost','Hardest'}, default Lowest cost
  - Switch: toggle, default on
  - Return to last slot: toggle, default on
  - Wool only: toggle, default off
  - Blacklist: text list, default {'cannon','siege_tnt','tnt'}

### [x] ChestSteal
- What: Grabs items from near chests.
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `Controllers.GameQueryUtil`, `Controllers.Store`, `Storage.MatchState`, `BasePart`, `ChestApp`, `ChestFolderValue`, `ChestGetItem`, `ObservedChestFolder`, `SelectionBox`, `SetObservedChest`, `team-crate`
- Method: Loop: chests tagged `chest` within Range (not my team's with Team check; only in SkyWars queues with Only Skywars): `Inventory/SetObservedChest(folder)`, then `Inventory/ChestGetItem(folder, item)` for every Accessory in the chest's `ChestFolderValue` folder, then the observed chest is put back. Legit mode only does it while the chest window is open; a box is drawn on the chest.
- Ours: bw-36 `BwChestSteal*`. NOT built: Legit mode, the box (Fill Color, Animate, Animation time), Visualize
- Test: PRIVATE MATCH 18 Dec, 8 emeralds in a team crate 16 studs away: Only SkyWars on -> left alone; off with Team check on (my own crate) -> left alone; Team check off -> all 8 taken in 0.2 s
- Options:
  - Range: slider 0–18 studs, default 18
  - Fill Color: colour, sat 0, opacity 0.25
  - Animate: toggle, default on — Glides the box onto the next chest instead of snapping to it
  - Animation time: slider 0.01–0.5 s, default 0.08
  - Legit mode: toggle, default off
  - Team check: toggle, default on — Leaves your own team's chest alone
  - Only Skywars: toggle, default on

### [~] CrosshairPlace
- What: Mobile: makes the Auto Bridge button place blocks wherever your crosshair aims, just like PC
- Uses: `Controllers.AppController`, `Controllers.BlockCpsController`, `Controllers.BlockPlacementController`, `Controllers.BlockPlacer`, `Controllers.BlockSelector`, `Storage.Hand.Type`, `GuiButton`, `ImageButton`, `ImageLabel`, `IsCasting`, `MobileUI`, `PlayerGui`, `image-id`
- Method: For phones: wraps `BlockPlacer.autoBridge` so the Auto Bridge button places at the block the screen centre aims at (via `BlockSelector:getMouseInfo(0, {ray})`), and wraps `getMouseInfo` so the placement outline follows the crosshair; holding the button repeats at Place CPS.
- Ours: bw-48 `BwCrosshairPlace*` (the two wraps). NOT built: hooking the phone's Auto Bridge button for Hold to place / Place CPS
- Test: PRIVATE MATCH 18 Dec on PC: with wool in hand the outline wrap ran 84 times in 1.5 s without error. The Auto Bridge button only exists on phones, so the placing half cannot be exercised here
- Options:
  - Hold to place: toggle, default on — Keeps placing blocks at your crosshair while holding the Auto Bridge button
  - Place CPS: range slider 1–20, default 12–12 — Blocks per second while holding the Auto Bridge button
  - Crosshair preview: toggle, default on — Moves the block placement outline to your crosshair on mobile
  - Auto bridge fallback: toggle, default false — Falls back to normal auto-bridging when your crosshair is not aiming at a block

### [~] KitSpy
- Uses: `Controllers.ClientScript`, `Controllers.InventoryUtil.getInventory`, `BasePart`, `BeeRemoved`, `FishCaught`
- Method: Metal Detector: an enemy's SHOVEL_DIG animation -> 0.5 s later lists what entered their backpack in the last 3 s. Beekeeper: a `bee` tag removed + `BeeRemoved` event -> nearest enemy within 20 studs 'picked up a bee'. Fisherman: `FishCaught{catchingPlayer, dropData.drops}`.
- Ours: bw-49 `BwKitSpy*` (messages go to the hub's toast + log)
- Test: PRIVATE MATCH 18 Dec: starts without error, dig animation id resolved (rbxassetid://9378575104). No enemy with those kits to watch: the three messages have not been seen
- Options:
  - Metal Detector: toggle, default on — Tells you what they dug up when the dig animation plays
  - Beekeeper: toggle, default on — Tells you when someone picks up a bee
  - Fisherman: toggle, default on — Tells you what someone fished up

### [x] Nuker
- What: Break blocks around you automatically
- Uses: `Controllers.BlockController`, `Controllers.GameQueryUtil`, `Storage.Hand.Tool`, `Storage.Map`, `BasePart`, `BedShieldEndTime`, `BillboardGui`, `BoxHandleAdornment`, `ImageLabel`, `LuckyBlock`, `NoHealthbar`, `PlacedByUserId`, `TextLabel`, `tesla-trap`
- Method: Candidates: beds, tesla traps, beehives, iron ore, custom names; skipped: my team's (`Team<N>NoBreak`), my own blocks (unless Own blocks), team-mates' blocks, shielded beds. Target = lowest health / nearest (or nearest the crosshair); Legit mode breaks the blocks covering a bed (their own path search) and only inside View angle. Each hit: right tool put in hand (`SetInvItem`), then `BlockEngineRemotes.Client:Get('DamageBlock'):CallServerAsync{blockRef={blockPosition}, hitPosition=blockPosition*3, hitNormal=up}` -> 'damaged' / 'destroyed' / 'cancelled'; Break delay between hits.
- Ours: bw-47 `BwNuker*`. Simpler than theirs: Legit mode takes the first block a straight line from my head to the bed meets (no path search); sort is by distance only. NOT built: Player check, Legit switch + Switch delay, healthbar / effects / target box / animation, Update rate
- Test: PRIVATE MATCH 18 Dec, Legit off: my own team's bed 14 studs away -> 0 hits; after moving myself to another team -> bed destroyed in 4.4 s (12 hits). Custom block list (bw-44): own wool untouched with Own blocks off, broken with it on. Tesla traps, beehives, iron ore and Legit mode on a covered bed not exercised
- Options:
  - Beds: toggle, default on
  - Tesla traps: toggle, default on
  - Beehives: toggle, default on
  - Iron ore: toggle, default on
  - Custom blocks: text list (placeholder `Block name...`) — Extra blocks to break by name, like wool_white
  - Range: slider 1–30 studs, default 30
  - Break delay: slider 0–0.3 s, default 0.25 — Wait after each hit before the next one
  - Update rate: slider 1–120 hz, default 60 — How many times a second Nuker looks for blocks
  - Closest to crosshair: toggle, default off — Ignores the sort and always takes the block nearest your crosshair, seeing straight through players
  - Sort by: dropdown {'Health','Distance'}, default Health
  - Own blocks: toggle, default off — Also breaks blocks you placed yourself
  - Player check: toggle, default off — Skips a block while a player stands between you and it, so you dont mine through them
  - Legit mode: toggle, default on — Breaks the blocks covering a bed instead of the bed itself, and only breaks what you are actually looking at
  - View angle: slider 5–180 degrees, default 60 — How far off your crosshair a block can sit in legit mode, 180 breaks anything in range
  - Limit to tools: toggle, default off — Only breaks while you're holding a tool
  - Legit switch: toggle, default off — Shows the switch to the right tool on your own screen too
  - Switch delay: range slider 0–1, default 0.15–0.3 — Random wait in seconds between both ends before swapping to the tool a block needs Only applies when your hand has to change, 0 on both ends swaps instantly
  - Healthbar & effects: toggle, default on
  - Custom healthbar: toggle, default on
  - Show block breaking: toggle, default off
  - Target box: toggle, default on — Draws the red, blue and green boxes on the block being broken and the blocks in the way Turn off to keep them out of recordings
  - Animation: dropdown {'No Animation','Minimal' ,'Full'}, default first entry — Minimal plays the tiny stub you get while macroing, Full plays the whole swing

### [~] PhaseMine
- What: Allows you to mine through opponents
- Uses: `Controllers.GameQueryUtil`, `BasePart`
- Method: Calls `GameQueryUtil:setQueryIgnored(part, true)` on every part of every other player's character; false again when off.
- Ours: bw-34 `BwPhaseMine`
- Test: Starts without error; needs another player in the way


## Inventory (Match)

### [x] ArmorSwitch
- What: Puts on / takes off armor when toggled for baiting
- Uses: `Storage.Inventory.inventory.armor`, `Storage.Inventory.inventory.items`
- Method: Toggle mode: every 0.1 s, armour on while a target is within Range, off otherwise; On Key: flips once. Off = `quick_move` transaction on the armour slot (`InventoryDraggingController:transact{operation='quick_move', slot={container='armor', index=0..2}}`); on = the same quick_move on the slot holding the best piece (highest damageReductionMultiplier per slot).
- Ours: bw-40 `BwArmorSwitch*`
- Test: PRIVATE MATCH 18 Dec (bw-42, moves sent with `InventoryDraggingController:sendTransaction(tx, nil)` as their file does, found after the user pointed me back at their loader files): On Key flipped all three leather pieces off / on / off / on, 0.2-0.3 s each, read from the server's slot list; Toggle mode with nobody within 30 studs took them off. Toggle putting armour on when an enemy comes near: not exercised (no enemy)
- Options:
  - Mode: dropdown {'Toggle','On Key'}, default first entry
  - (unnamed): targets picker (Players true, NPCs true)
  - Range: slider 1–30 studs, default 30

### [x] AutoBank
- Uses: `Controllers.AppController`, `Controllers.BedwarsShop.getShopItem`, `Controllers.BedwarsShopController`, `Controllers.ClientScript`, `Controllers.Store`, `Storage.Inventory.inventory.items`, `Storage.MatchState`, `BasePart`, `BedwarsItemShop`, `BedwarsItemShopApp`, `BedwarsPurchaseItem`, `CallServer`, `CallServerAsync`, `ChestApp`, `ChestGetItem`, `ChestGiveItem`, `GuiObject`, `HotbarHealthbarContainer`, `ImageLabel`
- Method: Loop 0.1 s, within Range of a `personal-chest`, match running: every whitelisted stack (wool = any wool colour) -> `Inventory/ChestGiveItem(personalFolder, tool)` unless a shop / chest menu is open; a type whose banked amount went down (you took it out) is left alone 6 s. Withdraw at shop: near a shop, `ChestGetItem` for every whitelisted banked item. Purchases: the `BedwarsPurchaseItem` call (and team upgrades) is wrapped: when pocket < price <= pocket + bank, the currency is withdrawn first. Display resources: banked counts above the hotbar. Keybind 'Withdraw now'.
- Ours: bw-44 `BwAutoBank*` (whitelist is a comma list; display is one text line, not icons; team-upgrade purchases are not covered from the bank; no 'Withdraw now' key)
- Test: PRIVATE MATCH 18 Dec, 14 studs from my chest: 54 iron + 8 emeralds banked in 0.4 s, line showed 'Bank: emerald 8 · diamond 0 · iron 54'; then with 0 iron in my pocket a wool purchase went through (iron pulled from the bank, 16 wool received). Withdraw at shop not exercised
- Options:
  - Whitelist: text list, default {'emerald','diamond', 'iron'} — Items to store in your personal chest, wool covers every wool color
  - Range: slider 1–20 studs, default 19 — Max distance to a personal chest; the server rejects chest remotes past 20 studs
  - Display resources: toggle, default on — Shows your personal chest resource counts above the hotbar
  - Withdraw at shop: toggle, default false — Withdraws banked items near a shop within chest range, useful with AutoBuy

### [x] AutoBuy
- What: Automatically buys items when you go near the shop
- Uses: `Controllers.AppController`, `Controllers.AudioManager`, `Controllers.BedwarsShop`, `Controllers.BedwarsShop.getShopItem`, `Controllers.BedwarsShop.getTeamWoolById`, `Controllers.BedwarsShopController`, `Controllers.BedwarsShopController.alreadyPurchasedMap`, `Controllers.ClientScript`, `Controllers.ShopOverride.getBedwarsShopOverrides`, `Controllers.Store`, `Events.InventoryChanged`, `Storage.EquippedKit`, `Storage.Inventory.inventory.armor`, `Storage.Inventory.inventory.items`, `BasePart`, `BedwarsAddItemPurchased`, `BedwarsItemShop`, `BedwarsItemShopApp`, `BedwarsPurchaseItem`, `PlayingAsKits`, `RequestPurchaseTeamUpgrade`, `TeamUpgradeApp`, `TeamUpgradeShopkeeper`
- Method: Loop: within 20 studs of a `BedwarsItemShop` part (its name is the shopId) / a `TeamUpgradeShopkeeper`, not while the round is over: for each ladder (armour leather>iron>diamond>emerald chestplate, sword wood>stone>iron>diamond>emerald (kit variants: dao, ice/infernal/light sword), axe, pickaxe) it takes the tier after the one you own from `BedwarsShop.getShopItem(type, player)` and, when the currency is enough, calls `BedwarsPurchaseItem{itemType, shopId}`. Smart check holds iron tools back until iron armour and a stone sword. Upgrades: `RequestPurchaseTeamUpgrade(id)` for each ticked upgrade while the tier's cost is affordable (owned tier from `state.Bedwars.teamUpgrades[team]`). Item list entries priority/item/amount/after buy up to an amount. GUI check: only with the shop menu open (off = pauses while it is open).
- Ours: bw-40 `BwAutoBuy*`. Upgrades are one comma list (`BwAutoBuyUpgradeList`, default ARMOR,DAMAGE) instead of one switch each; Items is a comma list of item/amount without priority/after; kit sword ladders not built; kit-only shop items are skipped
- Test: PRIVATE MATCH 18 Dec: Buy Sword on, 50 iron: wood -> stone sword in 0.3 s. Defaults (Buy Armor), 104 iron: leather armour bought and worn in 0.4 s. Axe, pickaxe, upgrades (no diamonds reached) and the item list not exercised
- Options:
  - Buy Sword: toggle, default off
  - Buy Axe: toggle, default off
  - Buy Pickaxe: toggle, default off
  - Buy Upgrades: toggle, default on
  - `Buy {c7}`: toggle, default (c4=='ARMOR'or c4=='DAMAGE')
  - Only Bedwars: toggle, default on — Only buys in BedWars modes, including Kit Fusion and Hyper Kits
  - GUI check: toggle, default off — On: only buys while the shop menu is open. Off: pauses while the shop menu is open so it never fights your own purchases
  - Smart check: toggle, default on — Buys iron armor before iron axe
  - Item: text list (placeholder `priority/item/amount/after`)

### [x] AutoChestSplit
- What: Puts your split items into your personal chest as soon as you stand at one
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `Storage.Inventory.inventory.items`, `Storage.MatchState`, `BasePart`, `BedwarsItemShopApp`, `ChestApp`, `ChestGiveItem`, `PlayerGui`, `PrivateInventory`, `TeamUpgradeApp`, `personal-chest`, `team-crate`
- Method: Loop (0.1 s): within Range of a `personal-chest` (and, with Enemy base only, when the nearest `team-crate` is not my team's), every listed item with at least Minimum is stored with `Client:GetNamespace('Inventory'):Get('ChestGiveItem'):CallServer(personalFolder, tool)`; the folder is `PlayerGui.PrivateInventory[<name>_personal]` (fallback `ReplicatedStorage.Inventories`). Not while a shop / chest app is open.
- Ours: bw-36 `BwChestSplit*` (Items is a comma-separated setting, no list widget yet; the 'app open' pause is not built)
- Test: PRIVATE MATCH 18 Dec: 11 studs from my personal chest with Items = iron: 100 iron went into the chest in 0.4 s (chest then held iron x100)
- Options:
  - Items: text list, default {'diamond','emerald'} — Which items count as the split, by item id
  - Range: slider 1–18 studs, default 18 — How close to the chest you have to be, the server stops taking items at about 20
  - Minimum: slider 1–64, default 1 — Leaves the stack alone until you have at least this many
  - Enemy base only: toggle, default on — Only stores items at a chest in an enemy base, judged by whose crate is closest
  - Delay: slider 0–5 s, default 0.5

### [~] AutoConsume
- Uses: `Controllers.ClientScript`, `Controllers.GameAnimationUtil`, `Controllers.ViewmodelController`, `Events.InventoryChanged`, `Storage.Inventory.inventory.items`, `BasePart`, `CollectCollectableEntity`, `ConsumeItem`, `MaxHealth`, `MushroomType`, `StartConsume`, `StatusEffect_golden_apple`, `StatusEffect_speed`
- Method: When health% <= Health Percent: orange / golden apple / apple; no speed effect: speed potion (up to 4 tries); shield empty: big / mini shield potion. Eating = `StartConsume{item}`, wait the item's consumeTime, `ConsumeItem{item}`. Mushrooms: `CollectCollectableEntity{id, collectableName}` for `forest_environment_plant` in Range by type (0 heal, 1 shield, 2 speed, 3 dizzy).
- Ours: bw-40 `BwAutoConsume*` (polls every 0.15 s instead of listening to attribute changes; mushroom pick-up animation not built)
- Test: NOT PROVEN, needs a kit: every eatable in the shop (apple, golden apple, pie) requires the baker kit and the server answers false without it (tried with 8 emeralds); no potions in this shop
- Options:
  - Health Percent: slider 1–99 %, default 70
  - Speed Potions: toggle, default on
  - Apple: toggle, default on
  - Shield Potions: toggle, default on
  - Mushrooms: toggle, default off — Eats mushrooms for you when you are in range
  - Speed: toggle, default on — Speed mushrooms
  - Heal: toggle, default on — Heal mushrooms
  - Shield: toggle, default on — Shield mushrooms
  - Dizzy: toggle, default off — Dizzy mushrooms
  - Range: slider 1–12 studs, default 10
  - Delay: slider 0.05–1 s, default 0.1
  - Animation: toggle, default on — Plays the pickup animation

### [-] AutoFish
- What: Automatically fishes with fishing rod
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `Controllers.FishingMinigameController`, `Controllers.FishingMinigameController.startMinigame`, `Controllers.FishingRodController`, `Controllers.GameQueryUtil`, `Controllers.ProjectileController`, `Storage.Hand.Tool`, `Storage.Map`, `FishFound`, `FishZone`, `PlayerGui`, `ProjectileShooter`, `WaitingForFish`
- Method: Plays the fisherman kit's fishing: watches for my `fisherman_bobber`, wraps FishingMinigameController.startMinigame (Instant) or plays the Marker / FishZone bar (Legit, with Reaction / Clicks / Complete delay), cancels blacklisted loot by jumping, Auto Cast finds water within 17 studs.
- Ours: not built here. The bar-playing half already exists for the winter event (bw-9 Fishing page)
- Test: kit not owned: needs the fisherman kit's rod
- Options:
  - Blacklisted loot: text list, default {'iron'} — Jumps to cancel the catch when every item the fish drops is blacklisted
  - Show loot drops: toggle, default off — Notifies ur next lootdrops
  - Auto Minigame: toggle, default on — Automatically completes the minigame
  - Minigame mode: dropdown { 'Instant','Legit'}, default first entry — Instant wins the moment the minigame opens, Legit plays the bar out itself
  - Complete delay: range slider 0–25, default 0.1–0.9
  - Reaction: range slider 0–1, default 0.06–0.19 — How long it takes to notice the fish moved away before it lets go
  - Clicks: range slider 3–20, default 8–13 — How fast it taps to hover the bar on the fish
  - Auto Cast: toggle, default off — Finds a spot to fish at and casts there, ignoring where ur camera looks
  - Cast delay: range slider 0–5, default 0.3–1.2
  - GUI Check: toggle, default off — Waits while a game menu like the shop or ur inventory is open before casting or playing the minigame

### [x] AutoHotbar
- What: Automatically arranges your hotbar
- Uses: `Controllers.Store`, `Events.InventoryChanged`, `Storage.Inventory.hotbar`, `Storage.Inventory.inventory.items`, `Storage.Tools.Sword`, `Storage.Tools.stone`, `Storage.Tools.wood`, `ImageButton`, `ImageLabel`, `ScrollingFrame`, `TextBox`, `TextButton`, `TextLabel`, `UIGridLayout`
- Method: On inventory change (Toggle) or once (On Key): for each slot of the chosen layout, the wanted item (diamond_sword / diamond_pickaxe / diamond_axe / wood_bow / wool_white stand for best sword / pickaxe / axe / bow / smallest block stack) is found in the slot list and moved with `swap_hotbar{slot, target={container='hotbar', index}}`; Clear Hotbar: `quick_move` everything else off the hotbar. Layouts are edited in their own hotbar editor.
- Ours: bw-44 `BwAutoHotbar*`; the layout is the setting `BwAutoHotbarLayout` ("1=diamond_sword,2=wool_white,..."), no editor window and only one layout
- Test: PRIVATE MATCH 18 Dec, On Key, layout 1=block 2=sword 3=pickaxe: [sword pickaxe wool] -> [wool sword pickaxe], 3 moves. Toggle mode and Clear Hotbar not exercised
- Options:
  - Activation: dropdown {'Toggle','On Key'}, default first entry
  - Clear Hotbar: toggle, default off — Moves everything that is not in your hotbar list out of the hotbar

### [x] AutoSteal
- What: Takes the loot out of enemy team crates and puts it in your personal chest
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `Storage.Inventory.inventory.items`, `BasePart`, `ChestApp`, `ChestFolderValue`, `ChestGetItem`, `ChestGiveItem`, `ObservedChestFolder`, `PlayerGui`, `PrivateInventory`, `SetObservedChest`, `personal-chest`, `team-crate`
- Method: Loop: enemy `team-crate` within Range: SetObservedChest + ChestGetItem for every item, each taken type remembered 5 s; when a `personal-chest` is within Range those types are stored with ChestGiveItem. GUI check: only while a chest menu is open.
- Ours: bw-40 `BwAutoSteal*`
- Test: PRIVATE MATCH 18 Dec (put 8 emeralds in my team crate, then moved myself to another team with the host panel so the crate counted as an enemy's): crate emptied and the 8 emeralds stored in my personal chest 16 studs away, all in 0.5 s
- Options:
  - Range: slider 1–18 studs, default 18
  - GUI check: toggle, default off — Only steals while a chest menu is open

### [~] FastConsume
- What: Makes you use/consume quicker
- Uses: `PlayerGui`, `ScreenGui`
- Method: Wraps `ClickHold.startClick`: the hold completes after max(duration x Multiplier / 40, duration - 0.2 s) (40 = normal speed; the server discards anything more than about 0.25 s early) and draws its own progress bar.
- Ours: bw-34 `BwFastConsume*`: the duration is shortened for the game's own startClick (no custom bar); slider is 0-40 where theirs is 0-100 with 40 = normal
- Test: Starts without error; not proven: `BW.buy("apple")` returned false in the private squads match (find the right item name or another consumable)
- Options:
  - Multiplier: slider 0–100, default 0 — 40 is normal speed, lower is faster The server throws away anything finished more than about 0.25s early, so it never goes past 0.2s faster


## Legit (Match)

### [x] Clock
- What: Draws a clock with the current real-world time
- Uses: `Events.Died`, `BasePart`, `BoxHandleAdornment`, `ForceField`, `HandInvItem`, `HttpService`, `HumanoidRootPart`, `ImageLabel`, `InflatedBalloons`, `InventoryAddToHotbar`, `InventoryFolder`, `InventorySelectHotbarSlot`, `ItemDrop`
- Method: A draggable widget with an analog or digital clock of the real time and the date.
- Ours: `BwClock`: digital only, one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: '16:06:01  Fri 18 Dec'
- Options:
  - Clock Type: dropdown {'Analog', 'Digital'}, default first entry
  - Show date: toggle, default on
  - Render background: toggle, default on
  - Background Color: colour, hue 0.8333, sat 0.0385, value 0.102, opacity 0.4

### [x] Compass
- What: Shows a compass indicating your direction
- Uses: `ImageLabel`, `TextLabel`
- Method: A widget showing the direction the camera faces.
- Ours: `BwCompass`: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: 'Compass  N  0°'
- Options:
  - Render background: toggle, default on
  - Background Color: colour, hue 0.8333, sat 0.0385, value 0.102, opacity 0.4

### [x] Coords
- What: Shows your current XYZ coordinates
- Uses: `TextLabel`
- Method: A widget with your X Y Z, horizontal or vertical.
- Ours: `BwCoords` + Display Type: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: 'XYZ  104, 40, 360'
- Options:
  - Display Type: dropdown {'Horizontal','Vertical'}, default first entry
  - Render background: toggle, default on
  - Background Color: colour, hue 0.8333, sat 0.0385, value 0.102, opacity 0.4

### [~] FFlagEditor
- Method: Applies a saved list of `Name=Value` Roblox flags with setfflag (prefixes stripped), imports / exports json (also packed to the clipboard), reset.
- Ours: bw-60 `BwFFlagEditor`: flags from the setting `BwFFlags` and from `BedWars/fflags.json`. NOT built: list editor, export, reset
- Test: starts and applies 0 flags with an empty list. I did not set a real flag on your client on my own
- Options:
  - Flags: text list — One flag per entry as Name=Value, click a flag to leave it out without deleting it Saved with your profile, so it travels with an exported config
  - FFlags: text box
  - Import from file: button
  - Export to file: button
  - Reset: button

### [x] FPS
- What: Shows the current framerate
- Uses: `TextLabel`
- Method: A label with the framerate.
- Ours: `BwFps`: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built (font option too)
- Test: PRIVATE MATCH 18 Dec: '60 FPS'
- Options:
  - Font: font picker

### [x] FPSUnlocker
- Method: `setfpscap(9999)`, the old cap put back when switched off.
- Ours: bw-55 `BwFpsUnlocker`
- Test: PRIVATE MATCH 18 Dec: cap 239 -> 9999 -> restored to 239

### [x] Keystrokes
- What: Shows when your movement keys or mouse buttons are pressed, as well as mouse clicks per second
- Uses: `ImageLabel`, `MouseIcons`, `TextLabel`
- Method: A widget of W A S D (or arrows), space bar, both mouse buttons and clicks per second.
- Ours: `BwKeystrokes*`: a text line ([W] when held, LMB / RMB clicks per second): one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: ' W  A  S  D  SPACE   LMB 0  RMB 0' (no key was held during the read)
- Options:
  - Key Style: dropdown {'Keyboard','Arrow'}, default first entry
  - Show Spacebar: toggle, default on
  - Show CPS Only: toggle, default off

### [x] Memory
- What: A label showing the memory currently used by roblox
- Method: A label with Roblox's memory use.
- Ours: `BwMemory`: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: '3791 MB'

### [x] MotionBlur
- What: Adds smooth camera motion blur when turning
- Uses: `BlurEffect`, `CatMotionBlur`, `CatMotionLink`, `In-game`, `PlayerGui`, `ScreenGui`
- Method: In-game: a BlurEffect whose size follows how fast the camera turns (Strength, Max blur, Smoothness) plus your movement (Movement amount). Shader app: hands the motion to an outside program through two coloured pixels.
- Ours: bw-60 `BwMotionBlur*`: In-game mode. NOT built: Shader app mode
- Test: PRIVATE MATCH 18 Dec: spinning the camera gave a peak blur of 13.6 (cap 14); the effect is removed after off
- Options:
  - Mode: dropdown {'In-game','Shader app'}, default first entry — Shader app hands the camera motion to motionblur.exe, which smears the picture along your turn. Without that program running it does nothing
  - Strength: slider 0.5–10, default 3 — How long a smear camera movement leaves
  - Movement amount: slider 0–10, default 0 — How much your own speed adds to the blur
  - Max blur: slider 2–30, default 14 — Caps blur size during fast flicks
  - Smoothness: slider 2–120, default 100 — How closely the blur follows the camera, lower lets it trail behind

### [x] Ping
- What: Shows the current connection speed to the game server
- Method: A label with the ping.
- Ours: `BwPing`: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: '33 ms'

### [x] Speedmeter
- What: A label showing the average velocity in studs
- Method: A label with your average speed in studs.
- Ours: `BwSpeedmeter`: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: '0.0 studs/s' standing still (moving value not read)

### [-] TexturePacks
- What: Gives you custom looks for items and uis
- Uses: `AbsoluteSize`, `BasePart`, `BaseScript`, `BillboardGui`, `CooldownId`, `DiamondShield`, `EmeraldShield`, `EmeraldShieldKit`, `EntityUtil`, `FatCat`, `ForceField`, `ImageLabel`
- Method: Sword / item texture packs (11 named packs) swapped onto held items and an optional custom hotbar UI; 159 KB of pack data in their file.
- Ours: not built
- Test: skipped for now: it is mostly their own image-asset tables; come back at the end if wanted
- Options:
  - Sword packs: toggle, default on
  - Texture pack: dropdown {'Normal','Acidic','Devourer','Enlightened','FatCat','Fury','Makima','Marin-Kitsawaba', 'Moon4Real','Nebula','Onyx','Prime','Simply','Vile','VioletsDreams','Wichtiger'}, default first entry
  - Hotbar: toggle, default off
  - Hotbar scale: slider 1–3, default 2 — Custom hotbar UI Scale

### [x] BedAlarm
- What: Notifies when an enemy is near your bed
- Uses: `Controllers.AudioManager`, `Controllers.BedAlarmController`, `Controllers.NotificationController`, `BasePart`, `TeamId`
- Method: Loop: an enemy within Range of my bed -> the game's info notification, its bed-alarm sound (near / far), intruder outlines via BedAlarmController:addIntruderPlayerHighlight; quiet for 3 s; Pearl detection predicts where an enemy's thrown pearl lands.
- Ours: bw-58 `BwBedAlarm*`. NOT built: Pearl detection
- Test: PRIVATE MATCH 18 Dec, with me counted as the intruder through a test switch: 1 alarm, the game's alarm sound played; no further alarm after off. Not seen with a real enemy
- Options:
  - Highlight intruders: toggle, default on — Outlines the intruders through walls (just like bedwars own bed alarm)
  - Pearl detection: toggle, default on — Also alarms the moment an enemy throws a pearl that lands at your bed
  - Range: slider 1–100 studs, default 70
  - Volume multiplier: slider 0.1–2, default 1.4

### [~] BedBreakEffect
- Uses: `Controllers.ClientScript`, `BedBreakEffectTriggered`, `BedwarsBedBreak`
- Method: On `BedwarsBedBreak`: fires the game's own `BedBreakEffectTriggered` client handler (firesignal) with the effect you picked.
- Ours: bw-60 `BwBedBreakEffect` + setting `BwBedBreakEffectName` (first effect when empty; no drop-down)
- Test: starts without error and resolves an effect ('snake'); no bed was broken while it was on, so the effect has not been seen
- Options:
  - Effect: dropdown cr, default first entry

### [x] BlockOverlay
- Uses: `Controllers.GameQueryUtil`, `BasePart`, `SelectionBox`
- Method: Watches workspace for the game's selection part (anchored, invisible Part with a SelectionBox), hides its box and shows our own box (fill / outline colour, thickness), gliding to the next block.
- Ours: bw-58 `BwBlockOverlay*`: white outline + faint fill, thickness. NOT built: colours, Animate
- Test: starts and cleans up; with a pickaxe in hand looking at the (unbreakable) base floor the game showed no selection part, so the takeover was not seen. Re-test with a block in hand outside the base
- Options:
  - Fill Color: colour, sat 0, opacity 0.25
  - Outline Color: colour, sat 0
  - Thickness: slider 0.01–0.2, default 0.04
  - Animate: toggle, default on — Glides the overlay onto the next block instead of snapping to it
- Test (private match, 18 Dec late): with wool in hand looking at the floor the game showed its selection part and ours took it over (1)

### [x] CrossHair
- What: Swaps the first person crosshair for a game image or one you build yourself
- Uses: `Controllers.ViewmodelController`, `CanvasGroup`, `OverrideMouseIconBehavior`
- Method: Custom: four lines + dot built from Length / Gap / Rotation / Dot / T Style / Outline; Image: a game image or an image id; Mouse: also replaces the mouse pointer.
- Ours: bw-57 `BwCrossHair*`: Custom mode. NOT built: Image mode (+ Image, Image ID), outline colour
- Test: PRIVATE MATCH 18 Dec: 4 lines + dot drawn at the screen centre; gone after off
- Options:
  - Mode: dropdown {'Custom', 'Image'}, default Custom — Custom - Draws your own crosshair from the options below Image - Uses one of the game's crosshairs or any image id
  - Mouse: toggle, default off — Uses the crosshair as your mouse too, in third person and menus
  - Image: dropdown {'PC','Mobile','Turret','Mouse lock', 'Image ID'}, default PC
  - Image ID: text box
  - Length: slider 0–40 px, default 8 — 0 hides the lines, pair it with Dot for a dot only crosshair
  - Gap: slider 0–40 px, default 4
  - Rotation: slider 0–90 degrees, default 0
  - Dot: slider 0–10 px, default 0 — Size of the center dot, 0 hides it
  - T Style: toggle, default off — Hides the top line
  - Outline: toggle, default on
  - Outline Color: colour, value 0, opacity 0.6

### [x] DamageIndicator
- Uses: `Controllers.DamageIndicatorController`, `EnumItem`, `GothamBlack`, `baseColor`, `textSize`
- Method: Finds the settings table (textSize, baseColor ...) among the upvalues of `DamageIndicatorController.spawnDamageIndicator` and the Font constant; sets size, colour, outline, hold time, font; restores on off.
- Ours: bw-58 `BwDamageIndicator*`: size, colour hue, outline, hold. NOT built: Font
- Test: PRIVATE MATCH 18 Dec: the game's damage-number size 28 -> 40 while on -> 28 after off (read from the game's own table). A restyled number itself has not been seen (no hit)
- Options:
  - Font: dropdown cz, default first entry
  - Color: colour, hue 0.01, sat 0.73
  - Size: slider 8–64 px, default 28
  - Outline: toggle, default on

### [x] FOV
- What: Changes how wide your camera sees
- Uses: `Controllers.FovController`, `Controllers.Store`, `FieldOfView`
- Method: Keeps the camera's FieldOfView at the slider value.
- Ours: bw-57 `BwFov`, `BwFovValue`
- Test: PRIVATE MATCH 18 Dec: 77 -> 110 -> 77 after off
- Options:
  - FOV: slider 30–120 degrees, default 90

### [x] HitColor
- What: Changes the color of the flash players get when they take damage
- Uses: `Events.EntityDamageEvent`
- Method: On every damage event (`require(PlayerScripts.TS.lib.network).EntityDamageEventZap.On`) the hit entity's `_DamageHighlight_` Highlight gets your fill colour / opacity; reset to red 0.4 on off.
- Ours: bw-58 `BwHitColor*` (hue + opacity settings)
- Test: starts without error; needs someone to take damage: my two attempts to hurt myself by falling did not produce a damage event. Prove in the 1v1 session
- Options:
  - Color: colour, hue 0, sat 1, value 1, opacity 0.6
- Test (1v1, 18 Dec): 6 flashes recoloured; the opponent's damage flash was the chosen blue (0, 0.4, 1) instead of red

### [-] HitFix
- Uses: `Controllers.GameQueryUtil`, `Controllers.SwordController`
- Method: In `SwordController.swingSwordAtMouse`: constant 'Raycast' -> 'raycast' and the workspace upvalue -> GameQueryUtil, so the swing's aim ray uses the game's query helper.
- Ours: bw-59 `BwHitFix` (switches itself off with a message)
- Test: NOT NEEDED ANY MORE, seen live 18 Dec: the game's swingSwordAtMouse already holds GameQueryUtil and has no workspace 'Raycast' left, so there is nothing to patch

### [x] NoClickDelay
- What: Removes the 9 clicks a second cap the client puts on swinging
- Uses: `Controllers.DrillTabletController`, `Controllers.DrillTabletController.isClickingTooFast`, `Controllers.SwordController`
- Method: Replaces `SwordController.isClickingTooFast` with a check against your own clicks-per-second limit; Swing lock makes `getSwordSwingDisabled` answer false; Drill does the same for the drill tablet.
- Ours: bw-55 `BwNoClickDelay*`
- Test: PRIVATE MATCH 18 Dec: of 30 swing checks in one second the game allowed 10 normally, 17 with it on (limit 20), 10 again after off. Swing lock / Drill not exercised
- Options:
  - Delay: slider 1–30 CPS, default 20 — Highest clicks per second a swing still goes through at
  - Swing lock: toggle, default off — Also lets you swing while a kit ability has swinging turned off, like sigrid on her elk
  - Drill: toggle, default on — Removes the same cap on the drill tablet

### [x] PotionStatus
- What: Shows your currently active effects
- Uses: `Controllers.StatusEffectUtil`, `AbsoluteContentSize`, `ImageLabel`, `TextLabel`, `UIListLayout`
- Method: A widget listing your active status effects with icons and timers; positive ones optional.
- Ours: bw-58 `BwPotionStatus*`: a text line in the readout column, no icons / timers / background
- Test: PRIVATE MATCH 18 Dec: 'Effects  none' -> 'Effects  speed' when a speed effect attribute was set on my character
- Options:
  - Show Positive Effects: toggle, default on
  - Render background: toggle, default on
  - Background Color: colour, value 0, opacity 0.5

### [x] ReachDisplay
- What: Shows how far away you were from the last player you hit
- Uses: `Events.EntityDamageEvent`
- Method: On a damage event caused by me: distance between me and the hit entity, shown for 1 s.
- Ours: bw-58 `BwReachDisplay` (a line in the readout column)
- Test: line shows 'Reach  0.00 studs'; needs me to hit a player. Prove in the 1v1 session
- Test (1v1, 18 Dec): after Killaura hit the opponent the line read 'Reach  13.53 studs'

### [x] TimeChanger
- What: Changes the time of day in your world
- Uses: `Controllers.LightingController`
- Method: Keeps Lighting.ClockTime at the slider value.
- Ours: bw-57 `BwTimeChanger*`
- Test: PRIVATE MATCH 18 Dec: clock 14.0 -> 0.0 -> 14.0 after off
- Options:
  - Time: slider 0–24, default 12

### [x] ViewModel
- What: Moves, resizes and restyles your first person hand
- Uses: `Controllers.InventoryViewmodelController`, `Controllers.ScaleModel.scaleTool`, `Controllers.Store`, `Controllers.ViewmodelController`, `Controllers.ViewmodelController.`, `Controllers.ViewmodelController.playAnimation`, `Storage.MatchState`, `BasePart`, `ConstantManager_DEPTH_OFFSET`, `ConstantManager_HORIZONTAL_OFFSET`, `ConstantManager_VERTICAL_OFFSET`, `HumanoidRootPart`, `LowerTorso`, `RightHand`, `RightWrist`, `viewmodel-controller`
- Method: Offsets: attributes `ConstantManager_DEPTH_OFFSET / HORIZONTAL_OFFSET / VERTICAL_OFFSET` on the viewmodel-controller script; Size: `Viewmodel:ScaleTo` (+ torso joint correction, held tools rescaled); Rotation X/Y/Z on the right wrist; No Bobbing drops the FP_WALK animation; Visuals highlights the held item.
- Ours: bw-60 `BwViewModel*`. NOT built: Visuals (+ colours), the torso-joint correction and tool rescale when sized
- Test: PRIVATE MATCH 18 Dec: offsets 0/0/0 -> -0.8/0.8/-0.2 -> 0/0/0 after off; hand model scale 1.5 while on -> 1 after off. Rotation and No Bobbing not looked at
- Options:
  - Depth: slider 0–2, default 0.8
  - Horizontal: slider 0–2, default 0.8
  - Vertical: slider -0.2–2, default -0.2
  - Size: slider 0.1–2, default 1
  - cR: slider 0–360 degrees, default 0
  - No Bobbing: toggle, default on
  - Visuals: toggle, default off — Highlights the item held in your hand
  - Fill Color: colour, sat 0, opacity 0.5
  - Outline Color: colour, value 0

### [x] WinEffect
- What: Allows you to select any clientside win effect
- Uses: `Controllers.ClientScript`, `Events.MatchEndEvent`, `WinEffectTriggered`
- Method: At the end of a match: calls the game's `WinEffectTriggered` client handlers (getconnections) with the effect you picked and you as the winner.
- Ours: bw-60 `BwWinEffect` + setting `BwWinEffectName` (first effect when empty; no drop-down); match end is read from the store's matchState
- Test: PRIVATE MATCH 18 Dec: played through the game's handlers by a test call ('dust_devil'), no error. I did not look at the screen, and a real match end has not triggered it yet
- Options:
  - Effects: dropdown cs, default first entry


## Kits (AutoKit)
- Test (1v1 no. 2, 18 Dec): played once by itself when a real match ended (matchState 2). I did not look at the screen

### [ ] Abaddon
- Uses: `Controllers.AbilityController`, `BasePart`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Hives: slider 1–10, default 3 — Stops once this many of your hives are already standing nearby
  - Range: slider 5–100 studs, default 40 — How far out hives still count toward the limit
  - Delay: slider 0.1–5, default 1.5

### [ ] Adetunde
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `FrostyHammerApp`, `UpgradeFrostyHammer`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - `Adetunde buy {cy}`: toggle, default on
  - Last upgrade: dropdown cx, default None — Saves this upgrade for last, so your crystals go into the others until they are maxed
  - GUI check: toggle, default off — Only upgrades when the frosty hammer menu is open

### [ ] Agni
- Uses: `Controllers.AbilityController`, `Storage.Map`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Void save: toggle, default on — Boosts the moment you drop off the map with nothing below you
  - Escape: toggle, default on — Boosts away once you are low and somebody is on you
  - Health: slider 1–100 %, default 35
  - Range: slider 1–60 studs, default 20

### [ ] Arachne
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 30
  - Enemy count: slider 1–8, default 1 — Enemies in range before summoning

### [ ] Beekeeper
- Uses: `Controllers.ClientScript`, `Storage.Hand.Tool`, `Storage.Hand.Tool.Name`, `AutoBeekeeper`, `PickUpBee`, `PlacedByUserId`, `ProximityPrompt`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Collect bees: toggle, default on
  - Collect range: slider 1–22 studs, default 20
  - Collect delay: slider 0–2, default 0.1
  - Limit to item: toggle, default off — Only collects when you hold the bee net
  - Deposit bees: toggle, default off — Automatically puts the bees into a beehive
  - Deposit range: slider 1–14 studs, default 14
  - Deposit delay: slider 0–2, default 0.1

### [ ] BountyHunter
- Uses: `Controllers.AbilityController`, `Controllers.AbilityController.enabledAbilities`, `Controllers.BountyHunterUtil`, `Controllers.BountyHunterUtil.getBountyHunterLevel`, `Controllers.Store`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Auto track: toggle, default on — Uses the tracking ability whenever it comes off cooldown, the marker lasts 15 seconds
  - Delay: slider 0–5 s, default 0.5
  - Auto reroll: toggle, default off — Rerolls the bounty when your target is dead, gone or further away than the range below
  - Reroll range: slider 10–500 studs, default 250

### [ ] Builder
- Uses: `Controllers.BlockController`, `Controllers.ClientScript`, `Controllers.GameAnimationUtil`, `Storage.Hand.Tool`, `BuilderFortify`, `FortifyBlock`, `NoBreak`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Bed check: toggle, default off — Only fortifies blocks that are close to your bed
  - Animation: toggle, default on — Plays the hammer sound and animation
  - Limit to items: toggle, default on — Only fortifies when you are holding the hammer
  - Blacklist: text list (placeholder `block`), default {'cannon','wool'}

### [ ] Caitlyn
- Uses: `Controllers.BedwarsController`, `Controllers.ClientScript`, `Controllers.Store`, `Controllers.TeamController`, `Events.EntityDamageEvent`, `BleedSource`, `BloodAssassinSelectContract`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Minimum health: slider 1–100, default 30 — How low their health has to be before you contract them
  - Target mode: dropdown cJ, default Distance — Who gets your contract when more than one player you hit has one up, sorted the same way as killaura
  - Range: slider 1–50 studs, default 50
  - Target priorities: toggle, default off — Takes the contract with the best reward and easiest kill in range right away, instead of waiting for contract mode and target mode
  - Drop contract: toggle, default off — Drops your contract once 60 seconds have passed since taking it (the soonest the game allows) so you can take a new one. It is kept while the target is alive within range, and dropped when they die

### [ ] Card
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–100 studs, default 60 — Throws cards at anyone this close to you
  - Delay: slider 0.1–3, default 0.4 — Time to wait between card throws

### [ ] Cobalt
- Uses: `Controllers.BatteryEffectsController`, `Controllers.ClientScript`, `ConsumeBattery`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Cogsworth
- Uses: `Controllers.ClientScript`, `Controllers.GatherBotBasicController`, `GatherBotCollectItems`, `HeldItemAmount`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Collect bots: toggle, default on — The games own collect prompt stops at 10 studs, the server never checks it
  - Steal enemy bots: toggle, default off — Also empties gather bots that somebody else placed
  - Range: slider 5–500 studs, default 250
  - Delay: slider 0.1–3, default 0.3
  - Overclock: toggle, default on — Overclocks when an enemy is close
  - Overclock range: slider 1–60 studs, default 25

### [ ] Conqueror
- Uses: `Controllers.BlockController`, `Controllers.Store`, `Events.EntityDamageEvent`, `Storage.Inventory.hotbarSlot`, `BasePart`, `InventorySelectHotbarSlot`, `flag-kit`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Banner: dropdown {'Fire','Defense','Heal'}, default first entry — Which banner to put down, Fire gives the damage buff
  - Place on: dropdown {'On attack','On near'}, default first entry — On attack waits until you trade hits, On near drops it as soon as someone walks up
  - Range: slider 5–100 studs, default 30 — How close an enemy has to be for On near
  - Cooldown: slider 1–60 s, default 30 — Time before it puts another one down, a banner lasts 30 seconds
  - Legit switch: toggle, default off — Holds the banner through the hotbar and puts your item back after

### [ ] Crocowolf
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 30
  - Enemy count: slider 1–8, default 1 — Enemies in range before transforming

### [ ] Cyber
- Uses: `Controllers.AudioManager`, `Controllers.ClientScript`, `Storage.Hand.Tool`, `Storage.Hand.Tool.Name`, `Storage.Map`, `BasePart`, `DropDroneItem`, `FireGuidedProjectile`, `HeldItem`, `HeldItemAmount`, `ItemDrops`, `PickupItemDrop`, `PlayerUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Drop mode: dropdown {'Player','Generator'}, default Player — Where the stolen items get dropped to
  - Whitelist: text list, default {'emerald','diamond'}
  - Visualize: toggle, default on — Shows which item the drone is going for and how far away it is
  - Steal split: toggle, default on — Steals the generator split of other teams
  - Limit to item: toggle, default off — Only runs when you are holding the drone

### [ ] DaveyAim
- What: Aims a nearby cannon at your cursor and launches you onto a safe spot
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Davey
- Uses: `Controllers.AnimationUtil`, `Controllers.BlockBreakController`, `Controllers.BlockController`, `Controllers.CannonController`, `Controllers.CannonController.startAiming`, `Controllers.CannonHandController`, `Controllers.CannonHandController.launchSelf`, `Controllers.ClientDamageBlock`, `Controllers.ClientScript`, `Controllers.GameQueryUtil`, `Controllers.SwordController`, `Controllers.ViewmodelController`, `Events.InventoryChanged`, `Storage.AntiHit`, `AimCannon`, `AimPrompt`, `AutoDavey`, `BasePart`, `BedPlating`, `BedPlatingAmount`, `BedPlatingExpireTime`, `BedPlatingTotal`, `BillboardGui`, `DamageBlock`, `DaveyAim`, `DenyBlockBreak`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Jump on impact: toggle, default off — Jumps right after the cannon launches you
  - Break on impact: toggle, default on — Breaks the cannon when it launches you
  - Legit switch: toggle, default off — Switches to the right tool like a normal player
  - Limit to items: toggle, default off — Only breaks when you hold a tool
  - Aim Mode: dropdown {'Blatant','Legit'}, default Blatant — Blatant snaps the cannon immediately, legit turns your camera first
  - Position Mode: dropdown {'Mouse','Camera'}, default Mouse — Where to aim from
  - Search Range: slider 1–18 studs, default 10
  - Place Cannon: toggle, default on — Puts a cannon down on the nearest free block when there is none in range
  - Auto Switch: toggle, default on — Holds the cannon before placing it
  - Launch Cannon: toggle, default on — Launches you automatically, turn this off to aim and launch yourself
  - Safe Landing: toggle, default on — Finds the nearest safe clear block near your cursor and lets you click under a block to cannon up onto it
  - Flight Assist: toggle, default on — Keeps your arc locked onto the target and stops horizontal slide on landing; turn off for pure cannon physics
  - Show Target: toggle, default on — Highlights the block you are landing on until you land
  - Kit check: toggle, default on — Only aims while you are using the Davey kit

### [ ] DragonSword
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 25
  - Enemy count: slider 1–8, default 1 — Enemies in range before using the ultimate

### [ ] Drill
- Uses: `Controllers.ClientScript`, `Controllers.DrillTabletController`, `BasePart`, `DrillAttack`, `ExtractFromDrill`, `PlacedByUserId`, `PlayerUseDrillController`, `RootPart`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Auto collect: toggle, default on — Takes the diamonds and emeralds out of your drills
  - Notify on collect: toggle, default off
  - Auto attack: toggle, default on — Makes your drills shoot at nearby enemies
  - Range: slider 1–10 studs, default 10
  - Legit range: toggle, default on — Uses the normal drill range instead of the range slider
  - Attack delay: slider 0.1–1, default 0.3
  - Collect delay: slider 0.1–3, default 0.5
  - Sort: dropdown cI, default Distance

### [ ] Elder
- Uses: `Controllers.AudioManager`, `Controllers.ClientScript`, `Controllers.EldertreeController`, `Controllers.GameAnimationUtil`, `Controllers.ViewmodelController`, `ConsumeTreeOrb`, `TreeOrbSecret`, `maxActivationDistance`, `treeOrb`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Streamer mode: toggle, default off — Useful for when ur screensharing, holds the prompt for you instead
  - Animation: toggle, default on — Plays the collect animation
  - Sync to legit range: button
  - Delay: slider 0–1, default 0.2

### [ ] Eldric
- Uses: `Controllers.AbilityController`, `Controllers.ClientScript`, `Storage.Hand.Tool`, `Storage.Hand.Tool.Name`, `WarlockLinkTarget`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 24
  - Sync to legit range: button
  - Priority: dropdown {'Enemies', 'Teammates'}, default first entry — Which side the staff links first when both are in range
  - Heal teammates: toggle, default on — Links a hurt teammate when no enemy is in range

### [ ] Elektra
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 25
  - Face target: toggle, default on — Turns you at them first so the dash actually goes through them

### [ ] Ember
- Uses: `Controllers.ClientScript`, `Storage.Hand.Tool`, `HellBladeRelease`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Delay: slider 0–1, default 0.1
  - Range: slider 1–22 studs, default 22
  - Limit to item: toggle, default off

### [ ] Evelynn
- Uses: `Controllers.ClientScript`, `Controllers.SpiritAssassinController`, `EvelynnSoul`, `SpiritSecret`, `UseSpirit`, `maxActivationDistance`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–120 studs, default 60 — How far away a spirit can be for you to eat it
  - Sync to legit range: button — Sets the range to the one the game normally allows
  - Delay: slider 0–2 s, default 0.1 — How long to wait between eating spirits

### [ ] Falconer
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–150 studs, default 80
  - Delay: slider 0.1–5, default 1 — How long to wait between sending the falcon
  - Recall when clear: toggle, default on — Calls the falcon back once nobody is in range

### [ ] Farmer
- Uses: `Controllers.BlockController`, `BasePart`, `CropHarvest`, `HarvestableCrop`, `ItemDrop`, `PickupItemDrop`, `PickupReadyTime`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Collect drops: toggle, default on — Picks up the crops and seeds lying on the ground
  - Range: slider 1–60 studs, default 25 — The games own harvest prompt stops at 6 studs, so the server may refuse anything much further out
  - Sync to legit range: button

### [ ] Flora
- Uses: `Controllers.AbilityController`, `Storage.Map`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Mode: dropdown {'Void','Any Drop'}, default Void — Void - only when there is no floor at all under you Any Drop - also for long falls onto the map
  - Ground check: slider 5–200 studs, default 40 — How far down to look for ground in Any Drop mode
  - Fall speed: slider 1–100, default 20 — How fast you have to be dropping before it glides

### [ ] Freiya
- Uses: `Controllers.AbilityController`, `IceQueenStacks`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 40
  - Delay: slider 0–2 s, default 0
  - Stacks: slider 1–10, default 3 — Ice stacks an enemy needs before detonating

### [ ] GingerbreadMan
- Uses: `Controllers.BlockController`, `Controllers.LaunchPadController`, `Controllers.LaunchPadController.attemptLaunch`, `Storage.PlaceCPS`, `Storage.Tools`, `Storage.Tools.Sword`, `BasePart`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Place pads: toggle, default on — Drops a bounce pad into the cell below you whenever it is empty, so a jump lands you straight back onto one
  - Place delay: slider 0–1, default 0
  - Break launch pad: toggle, default on — Breaks the launch pad after it launches you
  - Jump after launch: toggle, default off
  - Legit switch: toggle, default off — Switches to the right tool before breaking the pad
  - Own pads only: toggle, default on
  - Successful launch only: toggle, default on — Only reacts when the pad actually launched you
  - Range: slider 1–30 studs, default 30
  - Break delay: slider 0–1, default 0.05

### [ ] Grim
- Uses: `Controllers.GrimReaperController`, `ConsumeGrimReaperSoul`, `GrimReaperChannel`, `GrimReaperSoulSecret`, `GrimSoul`, `MaxHealth`, `maxActivationDistance`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–120 studs, default 12
  - Sync to legit range: button
  - Health: slider 1–100, default 25 — Only eats a soul once your health drops to this share of your maximum
  - Delay: slider 0–2 s, default 0.1

### [ ] Grove
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Hannah
- Uses: `Controllers.ClientScript`, `Controllers.StatusEffectUtil`, `HannahExecuteInteraction`, `HannahPromptTrigger`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Target mode: dropdown cz, default Health
  - Range: slider 1–30 studs, default 30
  - Only killaura target: toggle, default off — Only executes targets that killaura is attacking

### [ ] Hephaestus
- Uses: `Controllers.AbilityController`, `Controllers.SwordController`, `Controllers.TinkerKitController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Summon tinker: toggle, default off — Calls the machine back whenever you are not mounted on it

### [ ] Jade
- Uses: `Controllers.AbilityController`, `Controllers.JadeHammerController`, `Storage.Hand.Tool`, `Storage.Map`, `AutoJade`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Height: slider 3–60 studs, default 15 — Slams once the ground is this close beneath you
  - Fall speed: slider 0–100, default 10 — Only slams once you are dropping this fast
  - Legit switch: toggle, default off — Takes the hammer out through the hotbar instead of silently
  - Switch delay: slider 0–1 s, default 0.05
  - Limit to items: toggle, default off — Only slams if the hammer is already in your hand

### [ ] Kaida
- Uses: `Controllers.AbilityController`, `Controllers.AbilityIndicatorUtil`, `Controllers.AppController`, `Controllers.ClientScript`, `Controllers.KaidaUtil`, `Controllers.SummonerClawController`, `Controllers.SummonerClawHandController`, `Storage.Hand.Tool`, `Storage.Inventory.inventory.items`, `SummonerClawAttackRequest`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Target mode: dropdown cQ, default first entry
  - Swing range: slider 1–32 studs, default 32
  - Attack range: slider 1–32 studs, default 32
  - Auto summon: toggle, default off — Charges and drops the summon circle on its own
  - Summon at: dropdown { 'Target','Camera'}, default first entry — Target drops the circle on the closest enemy, Camera drops it where you are looking
  - Charge: slider 1–100 %, default 100 — How far to charge before releasing, 100% is the full radius for your spell level
  - Summon range: slider 1–120 studs, default a.floor(b2.Instances.
SummonerKitBalance and y(b2.Instances.SummonerKitBalance.SPELL_CAST_RANGE)=='number'and b2.Instances.SummonerKitBalance.SPELL_CAST_RANGE or 45) — Capped at the range the game allows, which KitExtender can raise
  - Swing during ability: toggle, default on — Continue claw attacks while the ability is charging
  - Limit to items: toggle, default off — Only attacks while the claw is held
  - Require mouse down: toggle, default off

### [ ] Kaliyah
- Uses: `Controllers.AbilityController`, `Controllers.DragonSlayerController`, `Controllers.SprintController`, `maxActivationDistance`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - No slow: toggle, default on — Stops you from being slowed down after punching
  - Range: slider 1–20 studs, default 18
  - Sync to legit range: button
  - Stacks: slider 1–3, default 1 — How many emblems a target needs before the punch fires, 3 stacks deals 25 damage against a wall instead of 10
  - Delay: slider 0–1, default 0.1

### [ ] Krystal
- Uses: `Controllers.AbilityController`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Lani
- Uses: `Controllers.ClientScript`, `PaladinAbilityRequest`, `PaladinStartTime`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Selected player: dropdown {'None'}, default first entry — Player to use the ability on
  - Use enemy: toggle, default off — Uses the ability on the selected enemy instead of your teammate
  - Delay: slider 1–20, default 5 — How long to wait before using the ability

### [ ] Lasso
- Uses: `Controllers.ClientScript`, `Controllers.IdUtil`, `Controllers.SwordController`, `Storage.Hand`, `Storage.Hand.Tool`, `Storage.Map`, `ProjectileFire`, `ProjectileHit`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 22 — How far away someone can be for you to throw the lasso
  - Fire rate: range slider 0–1, default 0.05–0.12 — Extra random wait between lasso throws
  - Switch delay: slider 0–1 s, default 0.02 — How long to wait after throwing before switching back

### [ ] Lucia
- Uses: `Controllers.ClientScript`, `BasePart`, `DepositCoins`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Legit range: toggle, default off — Only deposits candy when your pinata is within 6 studs of you, off deposits from any distance

### [ ] Lumen
- Uses: `Controllers.SwordController`, `Storage.Hand.Tool.Name`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–120 studs, default 60
  - Full charge: toggle, default on — Holds the swing until it is fully charged, an upgraded lumen only fires the multi beam at full charge
  - Delay: slider 0–2 s, default 0.1

### [ ] Marina
- Uses: `Controllers.AbilityController`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–65 studs, default 50

### [ ] Marrow
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Mode: dropdown {'Both','Low Health','Enemy Near'}, default Both
  - Range: slider 1–40 studs, default 12
  - Health: slider 1–100 %, default 45 — Drops the clouds once you fall under this

### [ ] Martin
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–22 studs, default 22
  - Delay: slider 0–2 s, default 0

### [ ] Melody
- Uses: `Controllers.ClientScript`, `Storage.Hand.Tool`, `Storage.Inventory.hotbarSlot`, `InventorySelectHotbarSlot`, `PlayGuitar`, `StopPlayingGuitar`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Self heal: toggle, default on
  - Range: slider 1–51 studs, default 51 — The guitar reaches 51 studs, which is what this defaults to
  - Use hotbar: toggle, default off — Visibly swaps onto the guitar slot before healing instead of playing it silently

### [ ] Metal
- Uses: `Controllers.AudioManager`, `Controllers.ClientScript`, `Controllers.GameAnimationUtil`, `Controllers.HiddenMetalController`, `Storage.Hand.Tool`, `Storage.Hand.Tool.Name`, `CollectCollectableEntity`, `hidden-metal`, `hidden-metal-prompt`, `maxActivationDistance`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Limit to item: toggle, default off — Only collects when you are holding the metal detector
  - Streamer mode: toggle, default off — Actually does the metal prompt thing for you
  - Animation: toggle, default on — Plays the metal collect animation
  - Range: slider 1–20 studs, default cz
  - Sync to legit range: button
  - Delay: slider 0–1, default 0.2

### [ ] Mimic
- Uses: `Controllers.AbilityController`, `Controllers.AudioManager`, `Controllers.ClientScript`, `Controllers.MimicController`, `MimicBLockPickPocketPlayer`, `MimicBlockPickPocketPlayer`, `MimicBlockPickPocketReady`, `maxActivationDistance`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–30 studs, default cx
  - Sync to legit range: button
  - Hide when clear: toggle, default off — Goes back into the block once nobody is in range

### [ ] Miner
- Uses: `Controllers.ClientScript`, `BasePart`, `DestroyPetrifiedPlayer`, `PetrifyId`, `petrified-player`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Legit range: toggle, default off — Only breaks petrified players within 6 studs of you, off breaks them from any distance

### [ ] Mushroom
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Ingredient: dropdown {'Mushrooms','Flowers','Thorns'}, default first entry — What to top the flask up with
  - Delay: slider 0.1–5, default 0.5

### [ ] Nahila
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Health: slider 1–100, default 60 — Heals at or below this much health
  - Heal teammates: toggle, default on
  - Ally range: slider 1–60 studs, default 25

### [ ] Nazar
- Uses: `LifeForce`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Health: slider 1–100, default 70 — Consumes once your health drops below this
  - Life force: slider 1–150, default 35 — Life force you need stored before consuming
  - Range: slider 1–60 studs, default 25
  - Consume life force: toggle, default on — Converts stored life force into health when hurt
  - Empower attacks: toggle, default on — Turns on empowered attacks when an enemy is close and turns them off after

### [ ] Necromancer
- Uses: `Controllers.ClientScript`, `ActivateGravestone`, `ArmorType`, `BowType`, `GravestonePlayerUserId`, `GravestonePosition`, `GravestoneSecret`, `SwordType`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–40 studs, default 12
  - Delay: slider 0.1–3, default 0.3 — How long to wait between claiming gravestones

### [ ] Noelle
- Uses: `Storage.Hand.`, `Storage.Hand.Tool.Name`, `RequestMoveSlime`, `SlimeData`, `SlimeModelFolder`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Notify on direct: toggle, default off
  - Limit to item: toggle, default off
  - Frosty slime target: dropdown {'None'}, default first entry — Player to send frosty slimes to
  - Heal slime target: dropdown { 'None'}, default first entry — Player to send heal slimes to
  - Sticky slime target: dropdown {'None'}, default first entry — Player to send sticky slimes to
  - Void slime target: dropdown {'None'}, default first entry — Player to send void slimes to

### [ ] Nyx
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Pyro
- Uses: `UpgradeFlamethrower`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Delay: slider 0–2 s, default 0.1 — Wait between each upgrade it buys
  - `Pyro buy {cx}`: toggle, default on

### [ ] Ragnar
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Ramil
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Target mode: dropdown cy, default Distance
  - Range: slider 1–25 studs, default 25
  - Use moving tornado: toggle, default off — Also uses the moving tornado when a target is in tornado range
  - Tornado range: slider 1–35 studs, default 25

### [ ] Raven
- Uses: `Controllers.ClientScript`, `Controllers.RavenController`, `Storage.EquippedKits`, `BodyForce`, `SpawnRaven`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Teleport: button — Spawns a raven and teleports it to the player nearest your mouse

### [ ] SheepHerder
- Uses: `Controllers.ClientScript`, `SheepData`, `SheepModel`, `TameSheep`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–200 studs, default 20
  - Infinite range: toggle, default off — Tames every sheep on the map, the server may still reject far ones
  - Delay: slider 0–1, default 0.1

### [ ] ShielderUlt
- Uses: `Controllers.InfernalShieldController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Enemy count: slider 1–8, default 1 — Enemies in range before slamming
  - Delay: slider 0.5–10, default 2

### [ ] Sigrid
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Only in combat: toggle, default off — Waits until somebody is nearby instead of resummoning on cooldown
  - Charge attack: toggle, default off — Charges at whoever is in range when you are riding the elk
  - Range: slider 1–80 studs, default 40

### [ ] Silas
- Uses: `Controllers.AbilityController`, `UpdateRebellionAura`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Swap aura: toggle, default on — Uses the damage aura near enemies and the healing aura near hurt allies
  - Press the attack: toggle, default on — Uses the shield ability when an enemy gets close

### [ ] Skoll
- Uses: `Controllers.AbilityController`, `Controllers.ClientScript`, `Controllers.VoidHunterKitController`, `Controllers.VoidHunterKitController.`, `Controllers.VoidHunterKitController.onAbilityUsed`, `AutoSkoll`, `TotalShield`, `VoidHunter_MarkAbilityRequest`, `VoidHunter_TargetMarkRemoved`, `VoidHunter_TargetMarked`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Target mode: dropdown cF, default first entry
  - Range: slider 1–100 studs, default 50 — Fenrir travels 39 studs a second and lives 3 seconds
  - Aim wolf: toggle, default on — Throws Fenrir straight at your target instead of wherever your camera points
  - Auto detonate: toggle, default on — Sets the mark off, which costs you the damage buff on them
  - Detonate at: dropdown {'Low health','Instantly','Before it expires'}, default first entry — Low health finishes them off, Before it expires keeps the buff until the mark runs out
  - Health: slider 1–100 %, default 30 — Blows the mark for 20 damage once they drop under this

### [ ] Smoke
- Uses: `Controllers.ClientScript`, `ConsumeItem`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 25
  - Health: slider 1–100 %, default 50 — Pops the bomb at or below this much health
  - Delay: slider 0.5–15, default 5

### [ ] Sophia
- Uses: `Controllers.ClientScript`, `Controllers.IdUtil`, `Storage.Hand.Tool`, `Storage.Hand.Type`, `ProjectileFire`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 22
  - Fire rate: range slider 0–1, default 0.05–0.12 — Extra random wait between staff shots
  - Switch delay: slider 0–1 s, default 0.02 — How long it holds the staff before swapping back

### [ ] StarCollector
- Uses: `Controllers.GameAnimationUtil`, `Controllers.StarCollectorController`, `Controllers.ViewmodelController`, `stars_ProximityPrompt`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Animation: toggle, default on — Plays the collect animation
  - Range: slider 1–20 studs, default 12
  - Delay: slider 0–1, default 0.2

### [ ] Styx
- Uses: `Controllers.StyxKitController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Taliyah
- Uses: `Controllers.BedwarsShop.getShopItem`, `Controllers.BedwarsShopController`, `Controllers.ClientScript`, `Controllers.Store`, `Controllers.TaliyahUtil`, `BedwarsAddItemPurchased`, `BedwarsItemShop`, `BedwarsPurchaseItem`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Iron: toggle, default on — Sells your chicken when the currency is iron
  - Emerald: toggle, default on — Sells your chicken when the currency is emerald
  - Diamond: toggle, default on — Sells your chicken when the currency is diamond
  - Amount: slider 1–1000, default 2 — Only sells if the currency is selling for the selected amount

### [ ] Terra
- Uses: `Controllers.BlockKickerKitController`, `Controllers.BlockKickerKitController.getKickBlockProjectileOriginPosition`, `AutoTerra`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Distance: slider 1–1000 px, default 1000 — How far from your mouse a target can be on screen for your kicked block to aim at them

### [ ] Trap
- Uses: `Controllers.AbilityController`, `Controllers.BlockController`, `Controllers.BlockPlacementController`, `Controllers.GameQueryUtil`, `Controllers.Store`, `Controllers.TrapperController`, `Controllers.TrapperUtil`, `Storage.Hand.Tool`, `Storage.Inventory.hotbarSlot`, `DontBlockAbilityRaycast`, `InventorySelectHotbarSlot`, `IsCasting`, `PlacedByUserId`, `SnapTrapState`, `TrapperSurfaceNormal`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Mode: dropdown {'Bed ring','Enemies'}, default first entry — Bed ring surrounds a bed, Enemies throws ahead of nearby targets so the trap lands where they are going
  - Type: dropdown {'Auto','Snap','Venom','Explosive'}, default first entry — Auto uses your selected stocked trap on enemies and the Traps list around beds
  - Bed: dropdown {'Your bed','Enemy bed'}, default first entry
  - Radius: slider 1–5, default 2
  - Bed range: slider 4–60 studs, default 20 — How close the bed has to be before placing
  - Amount: slider 1–8, default 3 — How many traps to throw each time around a bed
  - Place range: slider 1–45 studs, default 30 — How far you can throw, capped at the game's throw range
  - Delay: slider 0.35–10 s, default 0.5 — Wait between enemy throws or bed rings, never faster than the game's cooldown
  - Ignore behind walls: toggle, default off — Skips enemies you can't see, the throw path is always checked
  - Auto detonate: toggle, default on — Sets off your armed explosives when an enemy is inside the blast and will still be there
  - Switch back: toggle, default on — Goes back to your old hotbar slot after placing an inventory trap, Trapper throws never change your held item
  - Trap notify: toggle, default off
  - List: text list (placeholder `item`), default { 'snap_trap','venom_trap','explosive_trap','invisible_landmine','spike_trap','tesla_trap','grave_trap','lucky_block_trap'} — Bed ring trap priority, Trapper traps use your kit stock and other traps use your inventory

### [ ] Triton
- Uses: `Controllers.ClientScript`, `Controllers.IdUtil`, `Storage.Hand.Tool`, `Storage.Hand.Tool.Name`, `Storage.Map`, `ProjectileFire`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Fall speed: slider 10–200 studs, default 60 — How fast you have to be falling before it throws
  - Search range: slider 4–60 studs, default 40 — How far out it looks for ground to land on
  - Legit switch: toggle, default on — Shows the item switch on your screen
  - Switch back: toggle, default on — Goes back to your last item after throwing
  - Switch back delay: range slider 0–2, default 0.1–0.2
  - Limit to item: toggle, default off — Only throws when you are already holding the trident

### [ ] Trixie
- Uses: `Controllers.AbilityController`, `Controllers.AbilityController.cooldownController`, `Controllers.AbilityController.cooldownController.setOnCooldown`, `Controllers.AbilityController.useAbility`, `AutoTrixie`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Warp to target: toggle, default on — Turns you at the closest enemy before warping so the portal lands on them
  - Warp range: slider 5–80 studs, default 40
  - Rewind on low health: toggle, default on — Rifts you back out when your health gets low
  - Health: slider 1–100 %, default 40
  - Infinite warp: toggle, default off — Removes Rift Warp's clientside cooldown

### [ ] Uma
- Uses: `Controllers.AbilityController`, `Controllers.AudioManager`, `Controllers.ClientScript`, `Controllers.GameAnimationUtil`, `Controllers.IdUtil`, `Storage.Hand.Tool`, `Storage.Map`, `ItemDrop`, `ProjectileFire`, `ReadySummonedAttackSpirits`, `ReadySummonedHealSpirits`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–80 studs, default 50
  - Animation: toggle, default on
  - Auto summon: toggle, default off — Summons spirits for you when you run out
  - Use heal spirit: toggle, default on
  - Use attack spirit: toggle, default on
  - Target item drops: toggle, default on
  - Diamond: toggle, default on

### [ ] Vanessa
- Uses: `Controllers.TripleShotProjectileController`, `AutoVanessa`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] VoidKnight
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Keep: slider 0–64, default 0 — Resources left untouched in your inventory
  - Range: slider 1–60 studs, default 30
  - Iron: toggle, default on
  - Emeralds: toggle, default on
  - Ascend: toggle, default on — Uses void ascension when an enemy is close

### [ ] VoidRegent
- Uses: `Controllers.AbilityController`, `Controllers.BlockController`, `Controllers.VoidAxeController`, `Storage.Hand.Tool`, `Storage.Map`, `AutoVoidRegent`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Height: slider 3–60 studs, default 15 — Slams once the ground is this close beneath you
  - Fall speed: slider 0–100, default 10 — Only slams once you are dropping this fast
  - Legit switch: toggle, default off — Takes the axe out through the hotbar instead of silently
  - Switch delay: slider 0–1 s, default 0.05
  - Limit to items: toggle, default off — Only slams if the axe is already held
  - Auto clutch: toggle, default off — Dashes the void axe back towards solid ground when you fall off the map
  - Clutch range: slider 10–60 studs, default 45 — How far to look for ground to dash back to
  - Clutch depth: slider 10–150 studs, default 60 — Nothing beneath you within this counts as the void
  - Clutch fall speed: slider 0–100, default 10 — Only clutches once you are dropping this fast
  - Clutch face ground: toggle, default on — Turns you towards the ground first, the dash always goes where you face

### [ ] Vulcan
- Uses: `Controllers.Store`, `Controllers.TurretCameraController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–1000 studs, default 500

### [ ] Warden
- Uses: `Controllers.JailorController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 25

### [ ] Warrior
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–40 studs, default 14
  - Enemy count: slider 1–8, default 1 — Enemies in range before striking

### [ ] Whim
- Uses: `Controllers.ClientScript`, `Controllers.IdUtil`, `Controllers.MageController`, `Controllers.MageKitUtil.MageElementMeta`, `Controllers.MageKitUtil.changeMageKitAppearance`, `Controllers.MageKitUtil.getUnlockedMageElements`, `Controllers.Store`, `Controllers.SwordController`, `Storage.Hand.Type`, `Storage.Inventory.`, `Storage.Map`, `BasePart`, `ElementTome`, `InventorySelectHotbarSlot`, `LearnElementTome`, `MageElementIndex`, `ProjectileFire`, `ProjectileHit`, `TomeSecret`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Cast spells: toggle, default on — Casts the magic book at whoever you are hitting
  - Range: slider 1–60 studs, default 22
  - Fire rate: range slider 0–1, default 0.05–0.12
  - Switch delay: slider 0–1 s, default 0.02
  - Read tomes: toggle, default on — Reads every Tome of the Elements it can reach so Whim unlocks its spells
  - Tome range: slider 1–500 studs, default 10 — The prompt the game gives you stops at 10 studs
  - Tome delay: slider 0.1–5 s, default 0.5 — How often it looks for a tome
  - Notify: toggle, default on — Tells you which element you picked up

### [ ] Whisper
- Uses: `Controllers.AbilityController`, `Controllers.ClientScript`, `Controllers.OwlAbilityController`, `Controllers.OwlKitController`, `Controllers.OwlKitController.`, `Controllers.OwlKitController.onAbilityUsed`, `AutoWhisper`, `HumanoidRootPart`, `IsOwlTarget`, `MaxHealth`, `SummonOwl`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Heal: toggle, default on — Heals the player your owl is on when their health gets low
  - Health: slider 1–100 %, default 99
  - Fly: toggle, default on — Lifts the player your owl is on once they fall well below where they last stood over the void, so it never fires on normal jumps or when bridging
  - Auto owl: toggle, default off — Sends the owl to the teammate you pick as soon as the ability is up
  - Teammate: dropdown cJ, default first entry — Who the owl gets summoned onto
  - FOV: slider 1–1000, default 150
  - Range circle: toggle, default off — Shows the FOV as a circle around your mouse
  - Circle color: colour
  - Circle transparency: slider 0–1, default 0.5
  - Circle thickness: slider 1–10, default 1 — How wide the circle's outline is, has no effect when the circle is filled
  - Circle filled: toggle, default off

### [ ] Xurot
- Uses: `Controllers.ClientScript`, `DragonBreath`, `VoidDragonAction`, `VoidDragonDeactive`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–200 studs, default 120
  - Delay: slider 0.1–3, default 0.5 — How long to wait between breaths

### [ ] Yeti
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 30
  - Enemies: slider 1–8, default 1 — How many enemies need to be in range before it roars

### [ ] Yuzi
- Uses: `Controllers.DaoController`, `AutoYuzi`, `enterChargingState`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Zeno
- Uses: `Controllers.AbilityController`, `Controllers.WizardStaffController`, `Controllers.WizardUtil`, `Storage.Hand.Tool`, `Storage.Inventory.inventory.items`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Target mode: dropdown cG, default Distance
  - Limit to item: toggle, default on — Only casts when you are holding a staff
  - AFK check: toggle, default off — Stops casting once you have not touched your mouse or keyboard for 30 seconds
  - Use lightning strike: toggle, default on
  - Zeno use lightning storm: toggle, default off
  - Auto shockwave: toggle, default off — Uses the shockwave ability when a target is near
  - Range: slider 1–60 studs, default 35
  - Delay: slider 0–10, default 0.5

### [ ] Zephyr
- Uses: `Controllers.JumpHeightController`, `NotifyAirJump`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Lead: slider 0.05–0.5 s, default 0.15 — How long before the pull down it jumps

### [ ] Zola
- Uses: `Controllers.ClientScript`, `Events.EntityDamageEvent`, `AttemptSoulLink`, `SoulLinkFormed`, `SoulLinkRemoved`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–50 studs, default 30


## Utility (Lobby)

### [-] AutoMatchDodge
- What: Holds you on the loading screen of your next match so you can leave before it counts, its checks are set in the match
- Uses: `Storage.Inventory`, `Storage.Inventory.inventory`, `Controllers.InventoryViewmodelController`, `Controllers.Store`, `Storage.Inventory`, `Storage.Inventory.inventory`, `Controllers.Store`, `Controllers.InventoryViewmodelController`, `Controllers.Store`, `Storage.Inventory`, `Storage.Inventory.inventory`, `AbsoluteContentSize`, `AbsolutePosition`, `AbsoluteSize`, `AimAssist`, `Anti-AFK`, `AntiEffect`, `AntiFall`, `AntiFall/Mode`, `AntiHit`, `AntiLasso`, `AntiSuffocate`, `AntiVoidFlag`
- Method: Their loader holds the join on the loading screen with a namecall hook installed before the game loads; in the match it scores every opponent from fetched stats (win rate, K/D, rank, kit, level...) and, in ranked queues by default, tells you to leave when more than one opponent scores higher, or when your team is smaller; otherwise it releases the load after Load timeout.
- Ours: not built
- Test: skipped for now: it needs a hook that runs before the game loads (our hub starts later) and by default only acts in ranked queues, which I do not queue. Come back at the end

### [x] AutoGamble
- What: Automatically opens lucky crates
- Uses: `Controllers.CrateAltarController`, `Controllers.Store`, `RewardCrate/SpawnRewardCrate` (via `pickCrate`), `RewardCrate/OpenRewardCrate`, `RewardCrate/CrateOpened`
- Method: lobby only. Reads `Consumable.inventory` for owned items whose name ends in `crate` (status `inventory`), puts one on altar 1 with the game's own `CrateAltarController:pickCrate(type, 1)`, then sends `OpenRewardCrate{crateId, altarId}` for each of my crates standing in `activeCrates[1]` (a LIST of crate objects with `.attributes`). `CrateOpened` gives the reward for the toast. Never buys: only types already in the inventory are sent.
- Ours: switch `BwAutoGamble` (Utility page), built bw-63 on the user's request of 18 Dec 18:20
- Test: PROVEN in the lobby: 6 owned level_up_crate, all 6 opened (5 in 52 s in the final run: hmm_ok, gingerbread_iron_sword, balloon_diamond_sword, BED_COIN_600, kitskin_crate_fragment), inventory 0 crates after, no error. `kitskin_crate_fragment` is NOT a crate (name match now `crate` at the end). Not tested: behaviour with zero crates beyond idling.

### [x] AutoQueue
- What: Automatically queues after the match ends.
- Uses: `Controllers.QueueController`, `Controllers.Store`, `Events.EntityDeathEvent`, `Events.MatchEndEvent`
- Method: _to be written when rebuilt_
- Ours: see test
- Test: ours exists since bw-12: lobby AutoQueue (`BwAutoQueue` + mode) joined every test match; after a match ends you are sent to the lobby and it queues again there
- Options:
  - Delay: slider 0–10 s, default 0 — How long to wait after the match ends, or after your final death when you are solo, before queueing
  - Random: toggle, default off — Chooses a random mode

### [~] AutoShoot
- Uses: `Controllers.AbilityController.cooldownController`, `Controllers.ClientScript`, `Controllers.GameAnimationUtil`, `Controllers.IdUtil.generateId`, `Controllers.Store`, `Controllers.SwordController`, `Controllers.ViewmodelController`, `Controllers.ViewmodelController.playAnimation`, `Storage.Hand.Tool`, `Storage.Hand.Type`, `Storage.Inventory.hotbar`, `Storage.Inventory.hotbarSlot`, `InventorySelectHotbarSlot`, `ProjectileFire`
- Method: While the held item is a sword swung within the last 0.2 s (for Charge Delay): each launcher on the hotbar whose ammo is in Projectiles (arrow, snowball; kit items optional) and that is off cooldown is switched to and fired at the first enemy inside FOV (ProjectileFire with a solved arc), then the sword is selected again; Fire Rate / Switch Delay are random waits.
- Ours: bw-50 `BwAutoShoot*` (ranges are settings, only FOV is on the page; server-side hand switch). NOT built: Use Kit Items, Auto Frosty, wall check
- Test: starts without error; needs an enemy in front of me while swinging: not exercised
- Options:
  - (unnamed): targets picker (Players true, Walls true)
  - Projectiles: text list, default {'arrow','snowball'}
  - Use Kit Items: toggle, default off — Also shoots items that belong to a kit, like frost staffs, spellbooks and chakrams
  - Auto Frosty: toggle, default off — Also shoots sophia's frost staff, swapping it out of mist mode on its own
  - Fire Rate: range slider 0–1, default 0.05–0.12
  - Charge Delay: range slider 0–2, default 0.25–0.75 — How long your sword has to swing for before auto swapping
  - Switch Delay: range slider 0–1, default 0.02–0.04
  - FOV: slider 1–360 degrees, default 360 — Only shoots enemies inside this angle around where your camera looks, 360 shoots whatever your character faces

### [x] AutoVoidDrop
- What: Drops your iron, gold, diamonds and emeralds when you fall into the void so your team can pick them up
- Uses: `Controllers.ClientScript`, `Storage.Map`, `Storage.MatchState`, `ClientDropTime`, `DropItem`, `InflatedBalloons`, `OwlLiftForce`, `ProjectileShooter`, `ResetCharacter`
- Method: Loop: once Y is below (lowest map block - 44) and no balloon / Fly / owl (`OwlLiftForce`) / pearl would save you, each of iron, diamond, emerald, gold is dropped with `Client:Get('DropItem'):CallServer{item = tool, amount}`; with Reset on, `Client:Get('ResetCharacter'):SendToServer()` follows.
- Ours: bw-31 `BwVoidDrop*`. Pearl check only looks at a carried telepearl (theirs also watches pearls in flight)
- Test: PRIVATE MATCH 18 Dec: carrying 73 iron I walked off an edge; 2 s later (106 studs down) the iron was dropped with DropItem and the character reset (Reset on). Owl / pearl checks not exercised
- Options:
  - Owl check: toggle, default on — Keeps your items while an owl is carrying you
  - Reset: toggle, default off — Resets your character right after dropping so you respawn sooner

### [~] CheatDetector
- What: Watches everyone else for cheats, and only says something once it can rule out lag, knockback and kits
- Uses: `Controllers.BlockController`, `Controllers.InventoryUtil.getInventory`, `Events.EntityDamageEvent`, `Storage.MatchState`, `AntiFall`, `BasePart`, `BreakStrikes`, `ChestFolderValue`, `ChestSteal`, `FastBreak`, `ForceField`, `InflatedBalloons`, `KillauraStrikes`, `LastTeleported`, `PlacedByUserId`, `ReachStrikes`
- Method: Per other player, with strikes that build and decay (Lenient / Balanced / Strict thresholds), skipped when my ping is high or they were just hit / teleported: Speed (ground distance over walk speed + margin), Fly (same height in mid air, nothing within 18 studs below), AntiFall (stops or rises over the void without upward speed), Killaura / Reach (from damage events: hit without swing, hit from too far), FastBreak, Scaffold, ChestSteal (chest contents changing with nobody near), Device (UserInputType attribute GAMEPAD / CONSOLE).
- Ours: bw-51 `BwCheat*`: Speed, Fly, AntiFall, Device. NOT built: Killaura, Reach, FastBreak, Scaffold, ChestSteal checks
- Test: PRIVATE MATCH 18 Dec, judging myself through a test switch (nobody else there), Strict: 0 flags standing still; a faked GAMEPAD device was flagged at once; 3.6 s of running with my Speed on (23 studs/s, inside the limit) was not flagged. Fly / AntiFall checks not exercised; never seen on a real other player
- Options:
  - Strictness: dropdown {'Lenient','Balanced','Strict'}, default first entry — Lenient never guesses, Strict catches more but can flag a laggy player
  - cK: toggle, default on — cK=='Device'and'Flags players whose device is set to console'or nil
- Test (1v1, 18 Dec): flagged the opponent once: 'may be cheating (device is set to console)' (he really reports a console device, so that check does what it says; whether to call that cheating is their wording). No speed / fly flag on a normal player
- Test (1v1 no. 2, 18 Dec): a whole 2-minute fight against a normal player: 0 flags (quiet, as it should be)

### [x] Clutch
- What: Automatically places blocks to save you from the void or fatal falls.
- Uses: `Controllers.BlockController`, `Controllers.BlockCpsController.lastPlaceTimestamp`, `Controllers.BlockPlacementController`, `Controllers.Store`, `Storage.BlockPlacer`, `Storage.CannonFlight`, `Storage.ClutchUntil`, `Storage.Desyncing`, `Storage.Hand`, `Storage.Hand.Tool`, `Storage.Inventory.`, `Storage.Inventory.hotbar`, `Storage.Inventory.hotbarSlot`, `Storage.Inventory.inventory.items`, `AutoPearl`, `ClutchBlockCount`, `DenyBlockPlace`, `InflatedBalloons`, `InventoryAddToHotbar`, `InventorySelectHotbarSlot`, `IsCasting`, `ProjectileShooter`, `TextLabel`
- Method: While falling: void under you / the fall would kill / fallen more than x blocks -> aims (silently or by turning the camera) at the cell under your feet and places blocks until you stand; can staircase back up, limit blocks per save, return to the last slot, damp your slide.
- Ours: bw-49 `BwClutch*`: places the block under the feet directly (no aiming). NOT built: camera aim (Silent aim off, Speed, Reset angle), Return to last slot, Clutch move delay, Allow staircase up, Show block count
- Test: PRIVATE MATCH 18 Dec: walked off the island edge at y 31 with NoFall off -> caught on my own wool at y 13 (18 studs lower), 1 wool used, health still 100. It catches late; lethal-fall and x-blocks triggers not exercised
- Options:
  - On lethal fall: toggle, default on — Clutches when a fall onto solid ground would kill you
  - On more than x blocks: toggle, default off — Triggers once you have fallen more than the configured number of blocks
  - Blocks: slider 1–20 BlockSuffix, default 5
  - Silent aim: toggle, default on — Places blocks without moving your visible camera
  - Speed: slider 1–30, default 15 — How fast your camera rotates toward blocks when Silent aim is off
  - Reset angle: toggle, default on — Returns your camera back to its original angle after clutching
  - Reset angle delay: slider 0–20 TickSuffix, default 3 — Delay in ticks before returning your camera angle
  - Return to last slot: toggle, default on — Switches back to the item you were holding after clutching
  - Return delay: slider 0–20 TickSuffix, default 3 — Delay in ticks before returning to your previous hotbar slot
  - Clutch move delay: slider 0–10 TickSuffix, default 0 — Briefly dampens horizontal momentum after landing a clutch so you don't slide off
  - Fail delay: slider 0–1000 ms, default 100 — Delay before retrying after a failed placement
  - Allow staircase up: toggle, default on — Places blocks beneath you as you jump so you can climb back up onto the island
  - Show block count: toggle, default off — Shows your remaining usable blocks below the crosshair
  - Limit blocks: toggle, default off — Caps how many blocks Clutch can place in a single save
  - Max blocks: slider 1–16 BlockSuffix, default 4
  - Held whitelist: toggle, default off — Only clutches while you are already holding a usable block

### [x] DeviceSpoofer
- What: Spoofs the device you show up as to the server
- Uses: `Controllers.ClientScript`, `Controllers.UserInputController`, `SendUserInputType`
- Method: Wraps `UserInputController:getUserInputType()` to answer the chosen device and sends `SendUserInputType{userInputType='MOBILE'|'PC'|'GAMEPAD'}`; the real one is sent again when switched off.
- Ours: bw-49 `BwDeviceSpoofer*`
- Test: PRIVATE MATCH 18 Dec: the game's own device answer PC -> MOBILE -> PC after off, MOBILE sent to the server without error. What other players see was not checked (alone in the match)
- Options:
  - Device: dropdown {'Mobile','PC','Gamepad'}, default first entry

### [~] InfiniteKrystal
- What: Keeps Krystal's skating momentum maxed out
- Uses: `Controllers.GlacialSkaterController`, `Storage.EquippedKits`
- Method: Wraps `GlacialSkaterController.updateMomentum`: sets `self.momentum = 1000` and `lastMomentumReport` before each call; Kit check = only with the glacial_skater kit.
- Ours: bw-31 `BwKrystal*`
- Test: Not exercised (needs the Krystal kit: check whether it is owned)
- Options:
  - Kit check: toggle, default on — Only keeps momentum maxed while you have the Krystal kit

### [-] KitExtender
- What: Pushes kit movement abilities further than the game intends
- Uses: `Controllers.AbilityController`, `Storage.EquippedKits`, `CatController`, `DaoController`, `HumanoidRootPart`, `JadeHammerController`, `VoidAxeController`, `VoidDragonController`, `dashForward`, `dismountWall`, `flapWings`, `useJadeHammer`, `useVoidAxe`
- Method: _to be written when rebuilt_
- Ours: not built
- Test: kit feature: waits for the user's kit list (USER 18 Dec 15:35)
- Options:
  - cE. Name: toggle, default off — cE.Tooltip
  - `{cE.Name} multiplier`: slider 1–5 x, default 2
  - Kaida summon range: toggle, default off — Lifts the cap on how far away the summon circle can land
  - Summon range: slider 45–120 studs, default 75
  - Kit check: toggle, default on — Only extends an ability while you have the kit it belongs to

### [x] MatchHistoryViewer
- What: Opens the match history viewer
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `MatchHistoryApp`, `RequestMatchHistory`, `match-history`, `match-history-moderation-app`, `offline-player-util`
- Method: Opens the game's MatchHistoryModerationApp for my own account through the AppController, then fills it from `RequestMatchHistory:CallServer(myName)`.
- Ours: bw-51 `BwMatchHistory` (a one-shot switch)
- Test: PRIVATE MATCH 18 Dec: window opened, 10 matches returned and shown; closed again. Lobby not tried (same code)

### [~] NickHider
- Uses: `Controllers.GamePlayerUtil.getGamePlayer`, `GuiObject`, `PlayerGui`, `PlayerKitFrame`, `PlayerName`
- Method: Collects my name / display name (everyone's with Hide others) and replaces them in every TextLabel / TextButton / TextBox under PlayerGui, CoreGui, the hub's gui and my character (re-applied when the text changes); wraps the game player object's getUsername / getDisplayName / getClanTag / getLevel; Hide kit hides my kit icon in the tab list.
- Ours: bw-50 `BwNickHider*` (name comes from the setting `BwNickHiderName`, no text box yet). NOT built: Hide kit
- Test: PRIVATE MATCH 18 Dec: starts, the game's lookups are wrapped, 1 text replaced; but no label in my PlayerGui showed my name at that moment, so the on-screen effect has not really been seen. Re-check with the tab list open
- Options:
  - Name: text box, default `hidden`
  - Hide others: toggle, default off — Hides every player's username and level
  - Hide chat tags: toggle, default off — Hides your clan tag wherever it shows
  - Hide level: toggle, default off — Hides your level wherever it shows
  - Hide kit: toggle, default off — Hides your kit icon in the tab list

### [x] PickUpRange
- What: Picks up items from a farther distance
- Uses: `Controllers.AudioManager`, `BasePart`, `ClientDropTime`, `ItemDrop`, `PickupItemDrop`
- Method: Loop (0.1 s): every part tagged `ItemDrop` within Range (not just dropped by me: `ClientDropTime`) -> `Client:Get('PickupItemDrop'):CallServerAsync{itemDrop = part}`; plays the pickup sound.
- Ours: bw-31 `BwPickUp*` (no sound)
- Test: PRIVATE MATCH 18 Dec: walking toward an iron drop and asking each step, the server answered false at 9.3 and 8.3 studs and TRUE at 7.1 studs (the drop came to me without touching it). So the call works and the server's own limit is between 7.1 and 8.3 studs: the Range slider's top value of 10 gains nothing past about 8
- Options:
  - Range: slider 1–10 studs, default 10
  - Feet Check: toggle, default off

### [x] Scaffold
- What: Helps you make bridges/scaffold walk.
- Uses: `Controllers.BlockController`, `Controllers.BlockCpsController`, `Storage.Hand`, `Storage.Inventory.inventory.items`, `ImageLabel`, `SelectionBox`, `TextLabel`
- Method: Blocks are on a 3-stud grid: `BlockEngine:getBlockPosition(world)` -> cell, `getStore():getBlockAt(cell)`. Each frame the cell under the feet (and Expand cells ahead along MoveDirection) is filled with their own `BlockPlacer.new(BlockEngine, 'wool_white')`: `placer.blockType = item; placer:placeBlock(cell)`, wool first, at the game's place rate. Tower: Space held -> block under you + lift.
- Ours: bw-20 `BwScaffold*` (own BlockPlacer instance: the controller's exists only while a block is held). NOT built: Tower mode 'Block up' (Jump only), Visual + Outline Color, HUD Position + Block Count HUD
- Test: MATCH 18 Dec: walked 40 studs straight out over the void in 3.6 s with no height loss, 6 wool used (16 -> 10). TOWER WORKS (private match 18 Dec, bw-32: Space held 4 s = +9.0 studs on 3 blocks, 3 wool used; default on again). The earlier failures: TOWER STILL DOES NOT WORK after the bw-22 rewrite (third test: 8 placements in 4 s, no height gained, and I ended boxed in with blocks on 3 sides of my cell, humanoid stuck in Climbing); default stays OFF. Earlier: TOWER DOES NOT WORK (same day, second test): holding Space for 2.5 s used 21 wool and lifted me 0.3 studs; its default is OFF in ours until fixed (theirs first finds the lowest free cell under the feet, needs a neighbouring block, and never places the same cell twice within 0.5 s: `Climb` in their chunk). Downwards and Expand > 1 not tried
- Options:
  - Expand: slider 1–6, default 1
  - Tower: toggle, default on — Goes up while you hold jump
  - Tower mode: dropdown {'Jump','Block up'}, default Jump — Jump - Pushes you up and scaffolds under you Block up - Places blocks into you so they lift you, without jumping, and keeps you centered while standing still
  - Downwards: toggle, default on
  - Diagonal: toggle, default on
  - Limit to items: toggle, default off
  - Require mouse down: toggle, default off
  - Visual: toggle, default off — Renders an overlay on the block about to be placed
  - Outline Color: colour, value 0
  - HUD Position: text box, default `0,60`
  - Block Count: toggle, default off — Open the menu and drag the HUD to move it

### [x] SetEmote
- Uses: `Controllers.EmoteController`, `Controllers.GameAnimationUtil`, `BillboardGui`, `ImageLabel`, `MoveDirection`, `PlayingEmote`
- Method: Finds the emote in EmoteMeta, sets my character's `PlayingEmote` attribute, plays its begin sound and its animation (or shows its picture above my head), stops after 6 s or when I move.
- Ours: bw-51 `BwSetEmote` + setting `BwSetEmoteName` (default nightmare; no drop-down yet). NOT built: begin sound, stop-on-move
- Test: PRIVATE MATCH 18 Dec: 'nightmare' -> attribute set and its animation playing on my character. What other players see was not checked (alone)
- Options:
  - Emote: dropdown cC, default nightmare

### [~] StunDisabler
- What: Stops lassos, debuffs and traps from taking control of you
- Uses: `Controllers.ClientScript.`, `Controllers.ClientScript.Get`, `Controllers.VignetteController`, `Controllers.VignetteController.enableOnScreenEffects`, `StatusEffect_dizzy`, `StatusEffect_werewolf_fear`, `StepOnTeleportBlock`, `StepOnVoidPortal`, `TriggerInvisibleLandmine`, `dizzy-status`, `werewolf-fear-status`
- Method: Anti lasso: an Accessory with a `Rope` child added to my character -> my root is anchored until it is destroyed (+0.5 s), with Chance / Only when targeting. Anti effect: `RunService:UnbindFromRenderStep('dizzy-status' / 'werewolf-fear-status')` when those status effects start; VignetteController.enableOnScreenEffects = false + destroyAllVignettes. Trap disabler: the remote lookup `Client:Get(name)` answers a do-nothing object for TriggerInvisibleLandmine / StepOnTeleportBlock / StepOnVoidPortal.
- Ours: bw-50 `BwStun*` (options are read when it is switched on)
- Test: PRIVATE MATCH 18 Dec, mechanics only: landmine report swallowed while on and real again after off (teleport-block report untouched, its default); vignettes true -> false -> true; the dizzy handler ran when I set the dizzy attribute on myself. No lasso, toad, werewolf or trap was there to prove it against the real thing
- Options:
  - Anti lasso: toggle, default on — Prevents you from getting pulled by lasso projectile.
  - Chance: slider 0–100 %, default 100
  - Only when targeting: toggle, default off
  - Anti effect: toggle, default on — Throws away the parts of a debuff the game plays on your own client
  - Dizzy: toggle, default on — Stops the dizzy toad swinging your walk direction around, the slow itself is on the server
  - Werewolf fear: toggle, default on — Stops the werewolf tail walking you away from it
  - Vignettes: toggle, default on — Clears the coloured screen border frozen, decay, soaked and the rest put over your view
  - Trap disabler: toggle, default on — Drops the reports the game makes you send when you walk into a trap
  - Landmines: toggle, default on — Stops invisible landmines from detonating on you
  - Teleport blocks: toggle, default off — Stops teleport blocks from moving you
  - Void portals: toggle, default off — Stops void portals from moving you, this also blocks your own


## World (Match)

### [~] FastProxPrompt
- What: Shortens how long you have to hold proximity prompts
- Method: Signal: on `ProximityPromptService.PromptButtonHoldBegan` a timer of HoldDuration x Modifier% then `fireproximityprompt(prompt)`; cancelled on hold end. Property: on PromptShown the prompt's HoldDuration is multiplied, restored on PromptHidden.
- Ours: bw-34 `BwFastPrompt*`
- Test: Starts without error in the private match; no prompt was held with it yet
- Options:
  - Mode: dropdown {'Signal' ,'Property'}, default Signal — Signal - Fires the prompt early and leaves it alone Property - Writes the shorter hold time onto the prompt
  - Modifier: slider 0–100 %, default 50

### [x] Freecam
- What: Flies your camera around and through walls without moving your character WASD to move, E and Q for up and down, shift to slow down
- Uses: `CameraType`, `ImageButton`, `ImageRectOffset`, `JumpButton`, `PlayerGui`, `PlayerModule`, `TouchControlFrame`, `TouchGui`
- Method: Finds the game's camera controller (upvalue of a CameraType-changed listener), wraps `activeCameraController.GetSubjectPosition` to return a point moved with WASD / E / Q (Shift = quarter speed); the movement keys are sunk with ContextActionService so the character stays put.
- Ours: bw-49 `BwFreecam*` (touch jump-button handling for phones not built)
- Test: PRIVATE MATCH 18 Dec, speed 50: 1 s of forward + up moved the camera 72 studs while the character moved 0.0; switched off -> camera back on the character
- Options:
  - Speed: slider 1–150 studs, default 50

### [~] PhasePlace
- What: Allows you to place blocks through opponents
- Uses: `BasePart`, `BlockEngine_Select_IgnorePlaceMode`
- Method: Sets the attribute `BlockEngine_Select_IgnorePlaceMode = true` on every part of every other player's character (new parts and respawns too); cleared when off.
- Ours: bw-34 `BwPhasePlace`
- Test: Starts without error; needs another player standing in the way to show the effect

### [x] PromptExtender
- What: Lets you use proximity prompts from further away
- Uses: `MaxActivationDistance`, `ProximityPrompt`
- Method: Every ProximityPrompt in workspace (and new ones) gets MaxActivationDistance + Extra; restored when switched off.
- Ours: bw-34 `BwPromptReach*`
- Test: PRIVATE MATCH 18 Dec: 20 prompts changed; a sample (broken_enchant_table) went 6 -> 11 studs and back to 6 when switched off
- Options:
  - Extra activation range: slider 0–10 studs, default 5

### [~] Anti-AFK
- What: Lets you stay ingame without getting kicked
- Uses: `Controllers.ClientScript`, `AfkInfo`
- Method: Disables the `Player.Idled` connections and the Heartbeat connection whose constants include `AfkInfo`, then sends `Client:Get('AfkInfo'):SendToServer{afk = false}`.
- Ours: bw-31 `BwAntiAfk`
- Test: Not exercised (the lobby probe returned before reaching it)

### [x] AutoTool
- Uses: `Controllers.AppController`, `Controllers.BlockBreakController`, `Controllers.BlockPlacementController`, `Controllers.BlockPlacementController.blockPlacer`, `Events.InventoryChanged`, `Storage.BlockPlacer`, `Storage.BreakCallbacks`, `Storage.Hand.Tool`, `BindableEvent`, `NoBreak`, `block-break`
- Method: When you start breaking (Break) or aim at (Look) a block: the block's item-meta gives `block.breakType`; the carried tool with the best `breakBlock[breakType]` is selected on the hotbar; Look can put the old item back when you look away.
- Ours: bw-40 `BwAutoTool*` (ray from the mouse position, 30 studs; hotbar slot chosen with the store's InventorySelectHotbarSlot, SetInvItem if the tool is not on the hotbar)
- Test: PRIVATE MATCH 18 Dec, Look mode: holding the stone sword and aiming at a marble pillar -> wood pickaxe in 0.02 s; aiming at nothing -> stone sword back in 0.02 s. Break mode (mouse held) not exercised
- Options:
  - Mode: dropdown {'Look','Break'}, default Break — Look swaps while you are still aiming at the block, Break swaps on the first hit like it used to
  - Switch back: toggle, default off — Puts the item you were holding back once you look away

### [x] BedAssist
- Uses: `Controllers.AppController`, `Controllers.BlockBreakController`, `Controllers.BlockBreakController.blockBreaker`, `Controllers.BlockController`, `Controllers.GameQueryUtil`, `Storage.Hand.Tool`, `Storage.MatchState`, `BedShieldEndTime`, `BoxHandleAdornment`, `DenyBlockBreak`, `NoBreak`
- Method: Near an enemy bed (Range, inside View angle): a cheapest-path search (Dijkstra over neighbouring blocks, cost = hits needed with the held tool) picks the block to break next; Camera mode turns the camera to it at Aim speed, Silent mode re-aims the game's own block-break ray instead (wraps blockBreaker.hitBlock / getMouseInfo); Auto mine hits once aimed; Mine bed continues onto the bed; path boxes drawn.
- Ours: bw-48 `BwBedAssist*`. Simpler: the block to break is the first one a straight line from my head to the bed meets (no path search); Silent mode simply sends the hit (no ray wrap); the path visual outlines only the current block. NOT built: Show aim direction + colour
- Test: PRIVATE MATCH 18 Dec, Silent, Mine bed off, as the other team next to my BedProtector cover: 2 cover blocks destroyed in 5 s (8 hits), bed health stayed 24. Camera mode and Mine bed on not exercised here (bed breaking itself is proven under Nuker)
- Options:
  - Mode: dropdown dt, default dt[1] — Mouse - Moves your mouse onto the block Camera - Turns your camera, only while you are in first person Silent - Leaves your camera alone, turns your character and sends your mining clicks to the block
  - Show aim direction: toggle, default off — Draws an arrow at your feet pointing where Silent mode is actually aiming you
  - Aim direction color: colour, hue 0.44, sat 1, value 1, opacity 1
  - Aim speed: slider 1–20, default 7
  - Range: slider 1–30 studs, default 18 — Never goes past the game's normal mining reach
  - View angle: slider 5–180 degrees, default 60 — How far from your crosshair a block can be, 180 allows every direction
  - Auto mine: toggle, default on — Mines once the aim is on the block, turn off to only get the aim
  - Mine bed: toggle, default on — Mines the bed once it is visible, turn off to stop when the defense is open
  - Limit to tools: toggle, default on — Only works while you hold something that breaks blocks
  - Path visual: toggle, default on — Highlights every block on the path into the bed (blue = breaking now, green = next blocks, red = bed)

### [x] BedProtector
- What: Builds a defense around your bed or patches holes in your bed defense
- Uses: `Controllers.AnimationUtil.`, `Controllers.AnimationUtil.playAnimation`, `Controllers.BlockController`, `Controllers.BlockCpsController`, `Controllers.BlockCpsController.lastPlaceTimestamp`, `Storage.Hand.Tool`, `Storage.Hand.Type`, `Storage.Inventory.inventory.items`, `Storage.PlaceCPS`, `BasePart`, `TeamId`
- Method: Build: for layer 1..Layers the offsets of a stepped pyramid around the bed (in the bed's own space) are filled with blocks, strongest block on the inner layer (Prefer strongest: on every layer), only points within Place Range of you, at the game's place rate. Patch: listens to the block-break event and puts back blocks enemies broke inside Defense Radius (whitelist wool/obsidian). Auto Layer counts existing layers.
- Ours: bw-48 `BwBedProtector*`, Build mode only. NOT built: Patch mode (+ Whitelist, Defense Radius, No Animation), Auto Switch, Auto Layer
- Test: PRIVATE MATCH 18 Dec, On Key, 2 layers, 10 studs from my bed: 20 wool placed in 2.1 s (layer 1: 10 of 12 cells filled, layer 2: 17 of 24; the rest were outside the 15-stud Place Range)
- Options:
  - Mode: dropdown {'Build','Patch'}, default Build — Build places layers of your strongest blocks around the bed Patch puts back the blocks an enemy broke out of your defense
  - Trigger: dropdown {'Toggle','On Key'}, default Toggle
  - Place Range: slider 1–60, default 15
  - Wool only: toggle, default off — Only uses wools to defend the bed.
  - Auto Switch: toggle, default off
  - Prefer strongest: toggle, default off — Always uses the strongest block you carry Build puts it on every layer instead of only the first, Patch uses it even when you still have the block that was broken
  - Blacklist: text list, default {'siege_tnt','tnt'}
  - Auto Layer: toggle, default off — Counts the layers already placed around your bed and keeps that many filled
  - Layers: slider 1–6, default 2 — How many layers go around your bed. Your strongest block goes closest to it, and your weakest one is reused when you have fewer block types than layers
  - Whitelist: text list, default {'wool','obsidian'}
  - Defense Radius: slider 3–30 studs, default 15 — How far out from the bed still counts as your defense
  - No Animation: toggle, default off — Hides the arm swing every patched block would otherwise play

### [x] Block-In
- What: Automatically blocks you in by building walls around you
- Uses: `Controllers.BlockController`, `Controllers.BlockCpsController.lastPlaceTimestamp`, `Controllers.BlockPlacementController`, `Controllers.BlockPlacementController.disabled`, `Storage.Inventory.hotbar`, `Storage.Inventory.inventory.items`, `Storage.Map`, `Storage.PlaceCPS`, `BasePart`, `IsCasting`
- Method: Origin = your block cell; pattern = floor if missing, 4 sides at foot height, 4 at head height, roof (enemy-facing sides first); placed with their Place helper at the place rate. On bind: once (Auto Patch keeps refilling); When near: while on an enemy bed (14 studs). Legit turns you toward each side and uses your CPS; Blatant can hold you centred. Block priority lowest cost / hardest, Switch + Return to last slot, Wool only, Blacklist.
- Ours: bw-48 `BwBlockIn*`. NOT built: Legit turning, Switch / Return to last slot (blocks are placed without holding them), enemy-facing order
- Test: PRIVATE MATCH 18 Dec, Blatant, On bind: 9 of 9 cells around me filled (4 + 4 sides, roof) with 9 wool, then switched itself off. When near / Auto Patch not exercised
- Options:
  - Mode: dropdown {'On bind','When near'}, default On bind — On bind blocks you in once per keypress, When near keeps you blocked in while you are on an enemy bed
  - Bed checker: toggle, default off — `Won't turn on, and turns itself off with a warning, whenever you are not within { cZ} studs of an enemy bed that has blocks around it`
  - Auto Patch: toggle, default off — On bind only. Stays on after blocking you in and refills any wall block that gets broken, or rebuilds around you when you drop to a lower level, until you turn the module off yourself. In Legit mode your character silently turns toward each side block it patches and back afterwards
  - Placement mode: dropdown {'Legit','Blatant'}, default Legit — Legit uses your placement speed and lets you move freely, Blatant builds at the normal limit with optional centering
  - Center: toggle, default on — Holds you in the middle of your block while it builds, so no side gets skipped
  - Block priority: dropdown {'Lowest cost','Hardest'}, default Lowest cost
  - Switch: toggle, default on
  - Return to last slot: toggle, default on
  - Wool only: toggle, default off
  - Blacklist: text list, default {'cannon','siege_tnt','tnt'}

### [x] ChestSteal
- What: Grabs items from near chests.
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `Controllers.GameQueryUtil`, `Controllers.Store`, `Storage.MatchState`, `BasePart`, `ChestApp`, `ChestFolderValue`, `ChestGetItem`, `ObservedChestFolder`, `SelectionBox`, `SetObservedChest`, `team-crate`
- Method: Loop: chests tagged `chest` within Range (not my team's with Team check; only in SkyWars queues with Only Skywars): `Inventory/SetObservedChest(folder)`, then `Inventory/ChestGetItem(folder, item)` for every Accessory in the chest's `ChestFolderValue` folder, then the observed chest is put back. Legit mode only does it while the chest window is open; a box is drawn on the chest.
- Ours: bw-36 `BwChestSteal*`. NOT built: Legit mode, the box (Fill Color, Animate, Animation time), Visualize
- Test: PRIVATE MATCH 18 Dec, 8 emeralds in a team crate 16 studs away: Only SkyWars on -> left alone; off with Team check on (my own crate) -> left alone; Team check off -> all 8 taken in 0.2 s
- Options:
  - Range: slider 0–18 studs, default 18
  - Fill Color: colour, sat 0, opacity 0.25
  - Animate: toggle, default on — Glides the box onto the next chest instead of snapping to it
  - Animation time: slider 0.01–0.5 s, default 0.08
  - Legit mode: toggle, default off
  - Team check: toggle, default on — Leaves your own team's chest alone
  - Only Skywars: toggle, default on

### [~] CrosshairPlace
- What: Mobile: makes the Auto Bridge button place blocks wherever your crosshair aims, just like PC
- Uses: `Controllers.AppController`, `Controllers.BlockCpsController`, `Controllers.BlockPlacementController`, `Controllers.BlockPlacer`, `Controllers.BlockSelector`, `Storage.Hand.Type`, `GuiButton`, `ImageButton`, `ImageLabel`, `IsCasting`, `MobileUI`, `PlayerGui`, `image-id`
- Method: For phones: wraps `BlockPlacer.autoBridge` so the Auto Bridge button places at the block the screen centre aims at (via `BlockSelector:getMouseInfo(0, {ray})`), and wraps `getMouseInfo` so the placement outline follows the crosshair; holding the button repeats at Place CPS.
- Ours: bw-48 `BwCrosshairPlace*` (the two wraps). NOT built: hooking the phone's Auto Bridge button for Hold to place / Place CPS
- Test: PRIVATE MATCH 18 Dec on PC: with wool in hand the outline wrap ran 84 times in 1.5 s without error. The Auto Bridge button only exists on phones, so the placing half cannot be exercised here
- Options:
  - Hold to place: toggle, default on — Keeps placing blocks at your crosshair while holding the Auto Bridge button
  - Place CPS: range slider 1–20, default 12–12 — Blocks per second while holding the Auto Bridge button
  - Crosshair preview: toggle, default on — Moves the block placement outline to your crosshair on mobile
  - Auto bridge fallback: toggle, default false — Falls back to normal auto-bridging when your crosshair is not aiming at a block

### [~] KitSpy
- Uses: `Controllers.ClientScript`, `Controllers.InventoryUtil.getInventory`, `BasePart`, `BeeRemoved`, `FishCaught`
- Method: Metal Detector: an enemy's SHOVEL_DIG animation -> 0.5 s later lists what entered their backpack in the last 3 s. Beekeeper: a `bee` tag removed + `BeeRemoved` event -> nearest enemy within 20 studs 'picked up a bee'. Fisherman: `FishCaught{catchingPlayer, dropData.drops}`.
- Ours: bw-49 `BwKitSpy*` (messages go to the hub's toast + log)
- Test: PRIVATE MATCH 18 Dec: starts without error, dig animation id resolved (rbxassetid://9378575104). No enemy with those kits to watch: the three messages have not been seen
- Options:
  - Metal Detector: toggle, default on — Tells you what they dug up when the dig animation plays
  - Beekeeper: toggle, default on — Tells you when someone picks up a bee
  - Fisherman: toggle, default on — Tells you what someone fished up

### [x] Nuker
- What: Break blocks around you automatically
- Uses: `Controllers.BlockController`, `Controllers.GameQueryUtil`, `Storage.Hand.Tool`, `Storage.Map`, `BasePart`, `BedShieldEndTime`, `BillboardGui`, `BoxHandleAdornment`, `ImageLabel`, `LuckyBlock`, `NoHealthbar`, `PlacedByUserId`, `TextLabel`, `tesla-trap`
- Method: Candidates: beds, tesla traps, beehives, iron ore, custom names; skipped: my team's (`Team<N>NoBreak`), my own blocks (unless Own blocks), team-mates' blocks, shielded beds. Target = lowest health / nearest (or nearest the crosshair); Legit mode breaks the blocks covering a bed (their own path search) and only inside View angle. Each hit: right tool put in hand (`SetInvItem`), then `BlockEngineRemotes.Client:Get('DamageBlock'):CallServerAsync{blockRef={blockPosition}, hitPosition=blockPosition*3, hitNormal=up}` -> 'damaged' / 'destroyed' / 'cancelled'; Break delay between hits.
- Ours: bw-47 `BwNuker*`. Simpler than theirs: Legit mode takes the first block a straight line from my head to the bed meets (no path search); sort is by distance only. NOT built: Player check, Legit switch + Switch delay, healthbar / effects / target box / animation, Update rate
- Test: PRIVATE MATCH 18 Dec, Legit off: my own team's bed 14 studs away -> 0 hits; after moving myself to another team -> bed destroyed in 4.4 s (12 hits). Custom block list (bw-44): own wool untouched with Own blocks off, broken with it on. Tesla traps, beehives, iron ore and Legit mode on a covered bed not exercised
- Options:
  - Beds: toggle, default on
  - Tesla traps: toggle, default on
  - Beehives: toggle, default on
  - Iron ore: toggle, default on
  - Custom blocks: text list (placeholder `Block name...`) — Extra blocks to break by name, like wool_white
  - Range: slider 1–30 studs, default 30
  - Break delay: slider 0–0.3 s, default 0.25 — Wait after each hit before the next one
  - Update rate: slider 1–120 hz, default 60 — How many times a second Nuker looks for blocks
  - Closest to crosshair: toggle, default off — Ignores the sort and always takes the block nearest your crosshair, seeing straight through players
  - Sort by: dropdown {'Health','Distance'}, default Health
  - Own blocks: toggle, default off — Also breaks blocks you placed yourself
  - Player check: toggle, default off — Skips a block while a player stands between you and it, so you dont mine through them
  - Legit mode: toggle, default on — Breaks the blocks covering a bed instead of the bed itself, and only breaks what you are actually looking at
  - View angle: slider 5–180 degrees, default 60 — How far off your crosshair a block can sit in legit mode, 180 breaks anything in range
  - Limit to tools: toggle, default off — Only breaks while you're holding a tool
  - Legit switch: toggle, default off — Shows the switch to the right tool on your own screen too
  - Switch delay: range slider 0–1, default 0.15–0.3 — Random wait in seconds between both ends before swapping to the tool a block needs Only applies when your hand has to change, 0 on both ends swaps instantly
  - Healthbar & effects: toggle, default on
  - Custom healthbar: toggle, default on
  - Show block breaking: toggle, default off
  - Target box: toggle, default on — Draws the red, blue and green boxes on the block being broken and the blocks in the way Turn off to keep them out of recordings
  - Animation: dropdown {'No Animation','Minimal' ,'Full'}, default first entry — Minimal plays the tiny stub you get while macroing, Full plays the whole swing

### [~] PhaseMine
- What: Allows you to mine through opponents
- Uses: `Controllers.GameQueryUtil`, `BasePart`
- Method: Calls `GameQueryUtil:setQueryIgnored(part, true)` on every part of every other player's character; false again when off.
- Ours: bw-34 `BwPhaseMine`
- Test: Starts without error; needs another player in the way


## Inventory (Match)

### [x] ArmorSwitch
- What: Puts on / takes off armor when toggled for baiting
- Uses: `Storage.Inventory.inventory.armor`, `Storage.Inventory.inventory.items`
- Method: Toggle mode: every 0.1 s, armour on while a target is within Range, off otherwise; On Key: flips once. Off = `quick_move` transaction on the armour slot (`InventoryDraggingController:transact{operation='quick_move', slot={container='armor', index=0..2}}`); on = the same quick_move on the slot holding the best piece (highest damageReductionMultiplier per slot).
- Ours: bw-40 `BwArmorSwitch*`
- Test: PRIVATE MATCH 18 Dec (bw-42, moves sent with `InventoryDraggingController:sendTransaction(tx, nil)` as their file does, found after the user pointed me back at their loader files): On Key flipped all three leather pieces off / on / off / on, 0.2-0.3 s each, read from the server's slot list; Toggle mode with nobody within 30 studs took them off. Toggle putting armour on when an enemy comes near: not exercised (no enemy)
- Options:
  - Mode: dropdown {'Toggle','On Key'}, default first entry
  - (unnamed): targets picker (Players true, NPCs true)
  - Range: slider 1–30 studs, default 30

### [x] AutoBank
- Uses: `Controllers.AppController`, `Controllers.BedwarsShop.getShopItem`, `Controllers.BedwarsShopController`, `Controllers.ClientScript`, `Controllers.Store`, `Storage.Inventory.inventory.items`, `Storage.MatchState`, `BasePart`, `BedwarsItemShop`, `BedwarsItemShopApp`, `BedwarsPurchaseItem`, `CallServer`, `CallServerAsync`, `ChestApp`, `ChestGetItem`, `ChestGiveItem`, `GuiObject`, `HotbarHealthbarContainer`, `ImageLabel`
- Method: Loop 0.1 s, within Range of a `personal-chest`, match running: every whitelisted stack (wool = any wool colour) -> `Inventory/ChestGiveItem(personalFolder, tool)` unless a shop / chest menu is open; a type whose banked amount went down (you took it out) is left alone 6 s. Withdraw at shop: near a shop, `ChestGetItem` for every whitelisted banked item. Purchases: the `BedwarsPurchaseItem` call (and team upgrades) is wrapped: when pocket < price <= pocket + bank, the currency is withdrawn first. Display resources: banked counts above the hotbar. Keybind 'Withdraw now'.
- Ours: bw-44 `BwAutoBank*` (whitelist is a comma list; display is one text line, not icons; team-upgrade purchases are not covered from the bank; no 'Withdraw now' key)
- Test: PRIVATE MATCH 18 Dec, 14 studs from my chest: 54 iron + 8 emeralds banked in 0.4 s, line showed 'Bank: emerald 8 · diamond 0 · iron 54'; then with 0 iron in my pocket a wool purchase went through (iron pulled from the bank, 16 wool received). Withdraw at shop not exercised
- Options:
  - Whitelist: text list, default {'emerald','diamond', 'iron'} — Items to store in your personal chest, wool covers every wool color
  - Range: slider 1–20 studs, default 19 — Max distance to a personal chest; the server rejects chest remotes past 20 studs
  - Display resources: toggle, default on — Shows your personal chest resource counts above the hotbar
  - Withdraw at shop: toggle, default false — Withdraws banked items near a shop within chest range, useful with AutoBuy

### [x] AutoBuy
- What: Automatically buys items when you go near the shop
- Uses: `Controllers.AppController`, `Controllers.AudioManager`, `Controllers.BedwarsShop`, `Controllers.BedwarsShop.getShopItem`, `Controllers.BedwarsShop.getTeamWoolById`, `Controllers.BedwarsShopController`, `Controllers.BedwarsShopController.alreadyPurchasedMap`, `Controllers.ClientScript`, `Controllers.ShopOverride.getBedwarsShopOverrides`, `Controllers.Store`, `Events.InventoryChanged`, `Storage.EquippedKit`, `Storage.Inventory.inventory.armor`, `Storage.Inventory.inventory.items`, `BasePart`, `BedwarsAddItemPurchased`, `BedwarsItemShop`, `BedwarsItemShopApp`, `BedwarsPurchaseItem`, `PlayingAsKits`, `RequestPurchaseTeamUpgrade`, `TeamUpgradeApp`, `TeamUpgradeShopkeeper`
- Method: Loop: within 20 studs of a `BedwarsItemShop` part (its name is the shopId) / a `TeamUpgradeShopkeeper`, not while the round is over: for each ladder (armour leather>iron>diamond>emerald chestplate, sword wood>stone>iron>diamond>emerald (kit variants: dao, ice/infernal/light sword), axe, pickaxe) it takes the tier after the one you own from `BedwarsShop.getShopItem(type, player)` and, when the currency is enough, calls `BedwarsPurchaseItem{itemType, shopId}`. Smart check holds iron tools back until iron armour and a stone sword. Upgrades: `RequestPurchaseTeamUpgrade(id)` for each ticked upgrade while the tier's cost is affordable (owned tier from `state.Bedwars.teamUpgrades[team]`). Item list entries priority/item/amount/after buy up to an amount. GUI check: only with the shop menu open (off = pauses while it is open).
- Ours: bw-40 `BwAutoBuy*`. Upgrades are one comma list (`BwAutoBuyUpgradeList`, default ARMOR,DAMAGE) instead of one switch each; Items is a comma list of item/amount without priority/after; kit sword ladders not built; kit-only shop items are skipped
- Test: PRIVATE MATCH 18 Dec: Buy Sword on, 50 iron: wood -> stone sword in 0.3 s. Defaults (Buy Armor), 104 iron: leather armour bought and worn in 0.4 s. Axe, pickaxe, upgrades (no diamonds reached) and the item list not exercised
- Options:
  - Buy Sword: toggle, default off
  - Buy Axe: toggle, default off
  - Buy Pickaxe: toggle, default off
  - Buy Upgrades: toggle, default on
  - `Buy {c7}`: toggle, default (c4=='ARMOR'or c4=='DAMAGE')
  - Only Bedwars: toggle, default on — Only buys in BedWars modes, including Kit Fusion and Hyper Kits
  - GUI check: toggle, default off — On: only buys while the shop menu is open. Off: pauses while the shop menu is open so it never fights your own purchases
  - Smart check: toggle, default on — Buys iron armor before iron axe
  - Item: text list (placeholder `priority/item/amount/after`)

### [x] AutoChestSplit
- What: Puts your split items into your personal chest as soon as you stand at one
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `Storage.Inventory.inventory.items`, `Storage.MatchState`, `BasePart`, `BedwarsItemShopApp`, `ChestApp`, `ChestGiveItem`, `PlayerGui`, `PrivateInventory`, `TeamUpgradeApp`, `personal-chest`, `team-crate`
- Method: Loop (0.1 s): within Range of a `personal-chest` (and, with Enemy base only, when the nearest `team-crate` is not my team's), every listed item with at least Minimum is stored with `Client:GetNamespace('Inventory'):Get('ChestGiveItem'):CallServer(personalFolder, tool)`; the folder is `PlayerGui.PrivateInventory[<name>_personal]` (fallback `ReplicatedStorage.Inventories`). Not while a shop / chest app is open.
- Ours: bw-36 `BwChestSplit*` (Items is a comma-separated setting, no list widget yet; the 'app open' pause is not built)
- Test: PRIVATE MATCH 18 Dec: 11 studs from my personal chest with Items = iron: 100 iron went into the chest in 0.4 s (chest then held iron x100)
- Options:
  - Items: text list, default {'diamond','emerald'} — Which items count as the split, by item id
  - Range: slider 1–18 studs, default 18 — How close to the chest you have to be, the server stops taking items at about 20
  - Minimum: slider 1–64, default 1 — Leaves the stack alone until you have at least this many
  - Enemy base only: toggle, default on — Only stores items at a chest in an enemy base, judged by whose crate is closest
  - Delay: slider 0–5 s, default 0.5

### [~] AutoConsume
- Uses: `Controllers.ClientScript`, `Controllers.GameAnimationUtil`, `Controllers.ViewmodelController`, `Events.InventoryChanged`, `Storage.Inventory.inventory.items`, `BasePart`, `CollectCollectableEntity`, `ConsumeItem`, `MaxHealth`, `MushroomType`, `StartConsume`, `StatusEffect_golden_apple`, `StatusEffect_speed`
- Method: When health% <= Health Percent: orange / golden apple / apple; no speed effect: speed potion (up to 4 tries); shield empty: big / mini shield potion. Eating = `StartConsume{item}`, wait the item's consumeTime, `ConsumeItem{item}`. Mushrooms: `CollectCollectableEntity{id, collectableName}` for `forest_environment_plant` in Range by type (0 heal, 1 shield, 2 speed, 3 dizzy).
- Ours: bw-40 `BwAutoConsume*` (polls every 0.15 s instead of listening to attribute changes; mushroom pick-up animation not built)
- Test: NOT PROVEN, needs a kit: every eatable in the shop (apple, golden apple, pie) requires the baker kit and the server answers false without it (tried with 8 emeralds); no potions in this shop
- Options:
  - Health Percent: slider 1–99 %, default 70
  - Speed Potions: toggle, default on
  - Apple: toggle, default on
  - Shield Potions: toggle, default on
  - Mushrooms: toggle, default off — Eats mushrooms for you when you are in range
  - Speed: toggle, default on — Speed mushrooms
  - Heal: toggle, default on — Heal mushrooms
  - Shield: toggle, default on — Shield mushrooms
  - Dizzy: toggle, default off — Dizzy mushrooms
  - Range: slider 1–12 studs, default 10
  - Delay: slider 0.05–1 s, default 0.1
  - Animation: toggle, default on — Plays the pickup animation

### [-] AutoFish
- What: Automatically fishes with fishing rod
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `Controllers.FishingMinigameController`, `Controllers.FishingMinigameController.startMinigame`, `Controllers.FishingRodController`, `Controllers.GameQueryUtil`, `Controllers.ProjectileController`, `Storage.Hand.Tool`, `Storage.Map`, `FishFound`, `FishZone`, `PlayerGui`, `ProjectileShooter`, `WaitingForFish`
- Method: Plays the fisherman kit's fishing: watches for my `fisherman_bobber`, wraps FishingMinigameController.startMinigame (Instant) or plays the Marker / FishZone bar (Legit, with Reaction / Clicks / Complete delay), cancels blacklisted loot by jumping, Auto Cast finds water within 17 studs.
- Ours: not built here. The bar-playing half already exists for the winter event (bw-9 Fishing page)
- Test: kit not owned: needs the fisherman kit's rod
- Options:
  - Blacklisted loot: text list, default {'iron'} — Jumps to cancel the catch when every item the fish drops is blacklisted
  - Show loot drops: toggle, default off — Notifies ur next lootdrops
  - Auto Minigame: toggle, default on — Automatically completes the minigame
  - Minigame mode: dropdown { 'Instant','Legit'}, default first entry — Instant wins the moment the minigame opens, Legit plays the bar out itself
  - Complete delay: range slider 0–25, default 0.1–0.9
  - Reaction: range slider 0–1, default 0.06–0.19 — How long it takes to notice the fish moved away before it lets go
  - Clicks: range slider 3–20, default 8–13 — How fast it taps to hover the bar on the fish
  - Auto Cast: toggle, default off — Finds a spot to fish at and casts there, ignoring where ur camera looks
  - Cast delay: range slider 0–5, default 0.3–1.2
  - GUI Check: toggle, default off — Waits while a game menu like the shop or ur inventory is open before casting or playing the minigame

### [x] AutoHotbar
- What: Automatically arranges your hotbar
- Uses: `Controllers.Store`, `Events.InventoryChanged`, `Storage.Inventory.hotbar`, `Storage.Inventory.inventory.items`, `Storage.Tools.Sword`, `Storage.Tools.stone`, `Storage.Tools.wood`, `ImageButton`, `ImageLabel`, `ScrollingFrame`, `TextBox`, `TextButton`, `TextLabel`, `UIGridLayout`
- Method: On inventory change (Toggle) or once (On Key): for each slot of the chosen layout, the wanted item (diamond_sword / diamond_pickaxe / diamond_axe / wood_bow / wool_white stand for best sword / pickaxe / axe / bow / smallest block stack) is found in the slot list and moved with `swap_hotbar{slot, target={container='hotbar', index}}`; Clear Hotbar: `quick_move` everything else off the hotbar. Layouts are edited in their own hotbar editor.
- Ours: bw-44 `BwAutoHotbar*`; the layout is the setting `BwAutoHotbarLayout` ("1=diamond_sword,2=wool_white,..."), no editor window and only one layout
- Test: PRIVATE MATCH 18 Dec, On Key, layout 1=block 2=sword 3=pickaxe: [sword pickaxe wool] -> [wool sword pickaxe], 3 moves. Toggle mode and Clear Hotbar not exercised
- Options:
  - Activation: dropdown {'Toggle','On Key'}, default first entry
  - Clear Hotbar: toggle, default off — Moves everything that is not in your hotbar list out of the hotbar

### [x] AutoSteal
- What: Takes the loot out of enemy team crates and puts it in your personal chest
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `Storage.Inventory.inventory.items`, `BasePart`, `ChestApp`, `ChestFolderValue`, `ChestGetItem`, `ChestGiveItem`, `ObservedChestFolder`, `PlayerGui`, `PrivateInventory`, `SetObservedChest`, `personal-chest`, `team-crate`
- Method: Loop: enemy `team-crate` within Range: SetObservedChest + ChestGetItem for every item, each taken type remembered 5 s; when a `personal-chest` is within Range those types are stored with ChestGiveItem. GUI check: only while a chest menu is open.
- Ours: bw-40 `BwAutoSteal*`
- Test: PRIVATE MATCH 18 Dec (put 8 emeralds in my team crate, then moved myself to another team with the host panel so the crate counted as an enemy's): crate emptied and the 8 emeralds stored in my personal chest 16 studs away, all in 0.5 s
- Options:
  - Range: slider 1–18 studs, default 18
  - GUI check: toggle, default off — Only steals while a chest menu is open

### [~] FastConsume
- What: Makes you use/consume quicker
- Uses: `PlayerGui`, `ScreenGui`
- Method: Wraps `ClickHold.startClick`: the hold completes after max(duration x Multiplier / 40, duration - 0.2 s) (40 = normal speed; the server discards anything more than about 0.25 s early) and draws its own progress bar.
- Ours: bw-34 `BwFastConsume*`: the duration is shortened for the game's own startClick (no custom bar); slider is 0-40 where theirs is 0-100 with 40 = normal
- Test: Starts without error; not proven: `BW.buy("apple")` returned false in the private squads match (find the right item name or another consumable)
- Options:
  - Multiplier: slider 0–100, default 0 — 40 is normal speed, lower is faster The server throws away anything finished more than about 0.25s early, so it never goes past 0.2s faster


## Legit (Match)

### [x] Clock
- What: Draws a clock with the current real-world time
- Uses: `Events.Died`, `BasePart`, `BoxHandleAdornment`, `ForceField`, `HandInvItem`, `HttpService`, `HumanoidRootPart`, `ImageLabel`, `InflatedBalloons`, `InventoryAddToHotbar`, `InventoryFolder`, `InventorySelectHotbarSlot`, `ItemDrop`
- Method: A draggable widget with an analog or digital clock of the real time and the date.
- Ours: `BwClock`: digital only, one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: '16:06:01  Fri 18 Dec'
- Options:
  - Clock Type: dropdown {'Analog', 'Digital'}, default first entry
  - Show date: toggle, default on
  - Render background: toggle, default on
  - Background Color: colour, hue 0.8333, sat 0.0385, value 0.102, opacity 0.4

### [x] Compass
- What: Shows a compass indicating your direction
- Uses: `ImageLabel`, `TextLabel`
- Method: A widget showing the direction the camera faces.
- Ours: `BwCompass`: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: 'Compass  N  0°'
- Options:
  - Render background: toggle, default on
  - Background Color: colour, hue 0.8333, sat 0.0385, value 0.102, opacity 0.4

### [x] Coords
- What: Shows your current XYZ coordinates
- Uses: `TextLabel`
- Method: A widget with your X Y Z, horizontal or vertical.
- Ours: `BwCoords` + Display Type: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: 'XYZ  104, 40, 360'
- Options:
  - Display Type: dropdown {'Horizontal','Vertical'}, default first entry
  - Render background: toggle, default on
  - Background Color: colour, hue 0.8333, sat 0.0385, value 0.102, opacity 0.4

### [~] FFlagEditor
- Method: Applies a saved list of `Name=Value` Roblox flags with setfflag (prefixes stripped), imports / exports json (also packed to the clipboard), reset.
- Ours: bw-60 `BwFFlagEditor`: flags from the setting `BwFFlags` and from `BedWars/fflags.json`. NOT built: list editor, export, reset
- Test: starts and applies 0 flags with an empty list. I did not set a real flag on your client on my own
- Options:
  - Flags: text list — One flag per entry as Name=Value, click a flag to leave it out without deleting it Saved with your profile, so it travels with an exported config
  - FFlags: text box
  - Import from file: button
  - Export to file: button
  - Reset: button

### [x] FPS
- What: Shows the current framerate
- Uses: `TextLabel`
- Method: A label with the framerate.
- Ours: `BwFps`: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built (font option too)
- Test: PRIVATE MATCH 18 Dec: '60 FPS'
- Options:
  - Font: font picker

### [x] FPSUnlocker
- Method: `setfpscap(9999)`, the old cap put back when switched off.
- Ours: bw-55 `BwFpsUnlocker`
- Test: PRIVATE MATCH 18 Dec: cap 239 -> 9999 -> restored to 239

### [x] Keystrokes
- What: Shows when your movement keys or mouse buttons are pressed, as well as mouse clicks per second
- Uses: `ImageLabel`, `MouseIcons`, `TextLabel`
- Method: A widget of W A S D (or arrows), space bar, both mouse buttons and clicks per second.
- Ours: `BwKeystrokes*`: a text line ([W] when held, LMB / RMB clicks per second): one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: ' W  A  S  D  SPACE   LMB 0  RMB 0' (no key was held during the read)
- Options:
  - Key Style: dropdown {'Keyboard','Arrow'}, default first entry
  - Show Spacebar: toggle, default on
  - Show CPS Only: toggle, default off

### [x] Memory
- What: A label showing the memory currently used by roblox
- Method: A label with Roblox's memory use.
- Ours: `BwMemory`: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: '3791 MB'

### [x] MotionBlur
- What: Adds smooth camera motion blur when turning
- Uses: `BlurEffect`, `CatMotionBlur`, `CatMotionLink`, `In-game`, `PlayerGui`, `ScreenGui`
- Method: In-game: a BlurEffect whose size follows how fast the camera turns (Strength, Max blur, Smoothness) plus your movement (Movement amount). Shader app: hands the motion to an outside program through two coloured pixels.
- Ours: bw-60 `BwMotionBlur*`: In-game mode. NOT built: Shader app mode
- Test: PRIVATE MATCH 18 Dec: spinning the camera gave a peak blur of 13.6 (cap 14); the effect is removed after off
- Options:
  - Mode: dropdown {'In-game','Shader app'}, default first entry — Shader app hands the camera motion to motionblur.exe, which smears the picture along your turn. Without that program running it does nothing
  - Strength: slider 0.5–10, default 3 — How long a smear camera movement leaves
  - Movement amount: slider 0–10, default 0 — How much your own speed adds to the blur
  - Max blur: slider 2–30, default 14 — Caps blur size during fast flicks
  - Smoothness: slider 2–120, default 100 — How closely the blur follows the camera, lower lets it trail behind

### [x] Ping
- What: Shows the current connection speed to the game server
- Method: A label with the ping.
- Ours: `BwPing`: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: '33 ms'

### [x] Speedmeter
- What: A label showing the average velocity in studs
- Method: A label with your average speed in studs.
- Ours: `BwSpeedmeter`: one text line in our readout column at the top left (bw-55); their draggable widget, background and colour options are NOT built
- Test: PRIVATE MATCH 18 Dec: '0.0 studs/s' standing still (moving value not read)

### [-] TexturePacks
- What: Gives you custom looks for items and uis
- Uses: `AbsoluteSize`, `BasePart`, `BaseScript`, `BillboardGui`, `CooldownId`, `DiamondShield`, `EmeraldShield`, `EmeraldShieldKit`, `EntityUtil`, `FatCat`, `ForceField`, `ImageLabel`
- Method: Sword / item texture packs (11 named packs) swapped onto held items and an optional custom hotbar UI; 159 KB of pack data in their file.
- Ours: not built
- Test: skipped for now: it is mostly their own image-asset tables; come back at the end if wanted
- Options:
  - Sword packs: toggle, default on
  - Texture pack: dropdown {'Normal','Acidic','Devourer','Enlightened','FatCat','Fury','Makima','Marin-Kitsawaba', 'Moon4Real','Nebula','Onyx','Prime','Simply','Vile','VioletsDreams','Wichtiger'}, default first entry
  - Hotbar: toggle, default off
  - Hotbar scale: slider 1–3, default 2 — Custom hotbar UI Scale

### [x] BedAlarm
- What: Notifies when an enemy is near your bed
- Uses: `Controllers.AudioManager`, `Controllers.BedAlarmController`, `Controllers.NotificationController`, `BasePart`, `TeamId`
- Method: Loop: an enemy within Range of my bed -> the game's info notification, its bed-alarm sound (near / far), intruder outlines via BedAlarmController:addIntruderPlayerHighlight; quiet for 3 s; Pearl detection predicts where an enemy's thrown pearl lands.
- Ours: bw-58 `BwBedAlarm*`. NOT built: Pearl detection
- Test: PRIVATE MATCH 18 Dec, with me counted as the intruder through a test switch: 1 alarm, the game's alarm sound played; no further alarm after off. Not seen with a real enemy
- Options:
  - Highlight intruders: toggle, default on — Outlines the intruders through walls (just like bedwars own bed alarm)
  - Pearl detection: toggle, default on — Also alarms the moment an enemy throws a pearl that lands at your bed
  - Range: slider 1–100 studs, default 70
  - Volume multiplier: slider 0.1–2, default 1.4

### [~] BedBreakEffect
- Uses: `Controllers.ClientScript`, `BedBreakEffectTriggered`, `BedwarsBedBreak`
- Method: On `BedwarsBedBreak`: fires the game's own `BedBreakEffectTriggered` client handler (firesignal) with the effect you picked.
- Ours: bw-60 `BwBedBreakEffect` + setting `BwBedBreakEffectName` (first effect when empty; no drop-down)
- Test: starts without error and resolves an effect ('snake'); no bed was broken while it was on, so the effect has not been seen
- Options:
  - Effect: dropdown cr, default first entry

### [x] BlockOverlay
- Uses: `Controllers.GameQueryUtil`, `BasePart`, `SelectionBox`
- Method: Watches workspace for the game's selection part (anchored, invisible Part with a SelectionBox), hides its box and shows our own box (fill / outline colour, thickness), gliding to the next block.
- Ours: bw-58 `BwBlockOverlay*`: white outline + faint fill, thickness. NOT built: colours, Animate
- Test: starts and cleans up; with a pickaxe in hand looking at the (unbreakable) base floor the game showed no selection part, so the takeover was not seen. Re-test with a block in hand outside the base
- Options:
  - Fill Color: colour, sat 0, opacity 0.25
  - Outline Color: colour, sat 0
  - Thickness: slider 0.01–0.2, default 0.04
  - Animate: toggle, default on — Glides the overlay onto the next block instead of snapping to it
- Test (private match, 18 Dec late): with wool in hand looking at the floor the game showed its selection part and ours took it over (1)

### [x] CrossHair
- What: Swaps the first person crosshair for a game image or one you build yourself
- Uses: `Controllers.ViewmodelController`, `CanvasGroup`, `OverrideMouseIconBehavior`
- Method: Custom: four lines + dot built from Length / Gap / Rotation / Dot / T Style / Outline; Image: a game image or an image id; Mouse: also replaces the mouse pointer.
- Ours: bw-57 `BwCrossHair*`: Custom mode. NOT built: Image mode (+ Image, Image ID), outline colour
- Test: PRIVATE MATCH 18 Dec: 4 lines + dot drawn at the screen centre; gone after off
- Options:
  - Mode: dropdown {'Custom', 'Image'}, default Custom — Custom - Draws your own crosshair from the options below Image - Uses one of the game's crosshairs or any image id
  - Mouse: toggle, default off — Uses the crosshair as your mouse too, in third person and menus
  - Image: dropdown {'PC','Mobile','Turret','Mouse lock', 'Image ID'}, default PC
  - Image ID: text box
  - Length: slider 0–40 px, default 8 — 0 hides the lines, pair it with Dot for a dot only crosshair
  - Gap: slider 0–40 px, default 4
  - Rotation: slider 0–90 degrees, default 0
  - Dot: slider 0–10 px, default 0 — Size of the center dot, 0 hides it
  - T Style: toggle, default off — Hides the top line
  - Outline: toggle, default on
  - Outline Color: colour, value 0, opacity 0.6

### [x] DamageIndicator
- Uses: `Controllers.DamageIndicatorController`, `EnumItem`, `GothamBlack`, `baseColor`, `textSize`
- Method: Finds the settings table (textSize, baseColor ...) among the upvalues of `DamageIndicatorController.spawnDamageIndicator` and the Font constant; sets size, colour, outline, hold time, font; restores on off.
- Ours: bw-58 `BwDamageIndicator*`: size, colour hue, outline, hold. NOT built: Font
- Test: PRIVATE MATCH 18 Dec: the game's damage-number size 28 -> 40 while on -> 28 after off (read from the game's own table). A restyled number itself has not been seen (no hit)
- Options:
  - Font: dropdown cz, default first entry
  - Color: colour, hue 0.01, sat 0.73
  - Size: slider 8–64 px, default 28
  - Outline: toggle, default on

### [x] FOV
- What: Changes how wide your camera sees
- Uses: `Controllers.FovController`, `Controllers.Store`, `FieldOfView`
- Method: Keeps the camera's FieldOfView at the slider value.
- Ours: bw-57 `BwFov`, `BwFovValue`
- Test: PRIVATE MATCH 18 Dec: 77 -> 110 -> 77 after off
- Options:
  - FOV: slider 30–120 degrees, default 90

### [x] HitColor
- What: Changes the color of the flash players get when they take damage
- Uses: `Events.EntityDamageEvent`
- Method: On every damage event (`require(PlayerScripts.TS.lib.network).EntityDamageEventZap.On`) the hit entity's `_DamageHighlight_` Highlight gets your fill colour / opacity; reset to red 0.4 on off.
- Ours: bw-58 `BwHitColor*` (hue + opacity settings)
- Test: starts without error; needs someone to take damage: my two attempts to hurt myself by falling did not produce a damage event. Prove in the 1v1 session
- Options:
  - Color: colour, hue 0, sat 1, value 1, opacity 0.6
- Test (1v1, 18 Dec): 6 flashes recoloured; the opponent's damage flash was the chosen blue (0, 0.4, 1) instead of red

### [-] HitFix
- Uses: `Controllers.GameQueryUtil`, `Controllers.SwordController`
- Method: In `SwordController.swingSwordAtMouse`: constant 'Raycast' -> 'raycast' and the workspace upvalue -> GameQueryUtil, so the swing's aim ray uses the game's query helper.
- Ours: bw-59 `BwHitFix` (switches itself off with a message)
- Test: NOT NEEDED ANY MORE, seen live 18 Dec: the game's swingSwordAtMouse already holds GameQueryUtil and has no workspace 'Raycast' left, so there is nothing to patch

### [x] NoClickDelay
- What: Removes the 9 clicks a second cap the client puts on swinging
- Uses: `Controllers.DrillTabletController`, `Controllers.DrillTabletController.isClickingTooFast`, `Controllers.SwordController`
- Method: Replaces `SwordController.isClickingTooFast` with a check against your own clicks-per-second limit; Swing lock makes `getSwordSwingDisabled` answer false; Drill does the same for the drill tablet.
- Ours: bw-55 `BwNoClickDelay*`
- Test: PRIVATE MATCH 18 Dec: of 30 swing checks in one second the game allowed 10 normally, 17 with it on (limit 20), 10 again after off. Swing lock / Drill not exercised
- Options:
  - Delay: slider 1–30 CPS, default 20 — Highest clicks per second a swing still goes through at
  - Swing lock: toggle, default off — Also lets you swing while a kit ability has swinging turned off, like sigrid on her elk
  - Drill: toggle, default on — Removes the same cap on the drill tablet

### [x] PotionStatus
- What: Shows your currently active effects
- Uses: `Controllers.StatusEffectUtil`, `AbsoluteContentSize`, `ImageLabel`, `TextLabel`, `UIListLayout`
- Method: A widget listing your active status effects with icons and timers; positive ones optional.
- Ours: bw-58 `BwPotionStatus*`: a text line in the readout column, no icons / timers / background
- Test: PRIVATE MATCH 18 Dec: 'Effects  none' -> 'Effects  speed' when a speed effect attribute was set on my character
- Options:
  - Show Positive Effects: toggle, default on
  - Render background: toggle, default on
  - Background Color: colour, value 0, opacity 0.5

### [x] ReachDisplay
- What: Shows how far away you were from the last player you hit
- Uses: `Events.EntityDamageEvent`
- Method: On a damage event caused by me: distance between me and the hit entity, shown for 1 s.
- Ours: bw-58 `BwReachDisplay` (a line in the readout column)
- Test: line shows 'Reach  0.00 studs'; needs me to hit a player. Prove in the 1v1 session
- Test (1v1, 18 Dec): after Killaura hit the opponent the line read 'Reach  13.53 studs'

### [x] TimeChanger
- What: Changes the time of day in your world
- Uses: `Controllers.LightingController`
- Method: Keeps Lighting.ClockTime at the slider value.
- Ours: bw-57 `BwTimeChanger*`
- Test: PRIVATE MATCH 18 Dec: clock 14.0 -> 0.0 -> 14.0 after off
- Options:
  - Time: slider 0–24, default 12

### [x] ViewModel
- What: Moves, resizes and restyles your first person hand
- Uses: `Controllers.InventoryViewmodelController`, `Controllers.ScaleModel.scaleTool`, `Controllers.Store`, `Controllers.ViewmodelController`, `Controllers.ViewmodelController.`, `Controllers.ViewmodelController.playAnimation`, `Storage.MatchState`, `BasePart`, `ConstantManager_DEPTH_OFFSET`, `ConstantManager_HORIZONTAL_OFFSET`, `ConstantManager_VERTICAL_OFFSET`, `HumanoidRootPart`, `LowerTorso`, `RightHand`, `RightWrist`, `viewmodel-controller`
- Method: Offsets: attributes `ConstantManager_DEPTH_OFFSET / HORIZONTAL_OFFSET / VERTICAL_OFFSET` on the viewmodel-controller script; Size: `Viewmodel:ScaleTo` (+ torso joint correction, held tools rescaled); Rotation X/Y/Z on the right wrist; No Bobbing drops the FP_WALK animation; Visuals highlights the held item.
- Ours: bw-60 `BwViewModel*`. NOT built: Visuals (+ colours), the torso-joint correction and tool rescale when sized
- Test: PRIVATE MATCH 18 Dec: offsets 0/0/0 -> -0.8/0.8/-0.2 -> 0/0/0 after off; hand model scale 1.5 while on -> 1 after off. Rotation and No Bobbing not looked at
- Options:
  - Depth: slider 0–2, default 0.8
  - Horizontal: slider 0–2, default 0.8
  - Vertical: slider -0.2–2, default -0.2
  - Size: slider 0.1–2, default 1
  - cR: slider 0–360 degrees, default 0
  - No Bobbing: toggle, default on
  - Visuals: toggle, default off — Highlights the item held in your hand
  - Fill Color: colour, sat 0, opacity 0.5
  - Outline Color: colour, value 0

### [x] WinEffect
- What: Allows you to select any clientside win effect
- Uses: `Controllers.ClientScript`, `Events.MatchEndEvent`, `WinEffectTriggered`
- Method: At the end of a match: calls the game's `WinEffectTriggered` client handlers (getconnections) with the effect you picked and you as the winner.
- Ours: bw-60 `BwWinEffect` + setting `BwWinEffectName` (first effect when empty; no drop-down); match end is read from the store's matchState
- Test: PRIVATE MATCH 18 Dec: played through the game's handlers by a test call ('dust_devil'), no error. I did not look at the screen, and a real match end has not triggered it yet
- Options:
  - Effects: dropdown cs, default first entry


## Kits (AutoKit)
- Test (1v1 no. 2, 18 Dec): played once by itself when a real match ended (matchState 2). I did not look at the screen

### [ ] Abaddon
- Uses: `Controllers.AbilityController`, `BasePart`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Hives: slider 1–10, default 3 — Stops once this many of your hives are already standing nearby
  - Range: slider 5–100 studs, default 40 — How far out hives still count toward the limit
  - Delay: slider 0.1–5, default 1.5

### [ ] Adetunde
- Uses: `Controllers.AppController`, `Controllers.ClientScript`, `FrostyHammerApp`, `UpgradeFrostyHammer`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - `Adetunde buy {cy}`: toggle, default on
  - Last upgrade: dropdown cx, default None — Saves this upgrade for last, so your crystals go into the others until they are maxed
  - GUI check: toggle, default off — Only upgrades when the frosty hammer menu is open

### [ ] Agni
- Uses: `Controllers.AbilityController`, `Storage.Map`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Void save: toggle, default on — Boosts the moment you drop off the map with nothing below you
  - Escape: toggle, default on — Boosts away once you are low and somebody is on you
  - Health: slider 1–100 %, default 35
  - Range: slider 1–60 studs, default 20

### [ ] Arachne
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 30
  - Enemy count: slider 1–8, default 1 — Enemies in range before summoning

### [ ] Beekeeper
- Uses: `Controllers.ClientScript`, `Storage.Hand.Tool`, `Storage.Hand.Tool.Name`, `AutoBeekeeper`, `PickUpBee`, `PlacedByUserId`, `ProximityPrompt`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Collect bees: toggle, default on
  - Collect range: slider 1–22 studs, default 20
  - Collect delay: slider 0–2, default 0.1
  - Limit to item: toggle, default off — Only collects when you hold the bee net
  - Deposit bees: toggle, default off — Automatically puts the bees into a beehive
  - Deposit range: slider 1–14 studs, default 14
  - Deposit delay: slider 0–2, default 0.1

### [ ] BountyHunter
- Uses: `Controllers.AbilityController`, `Controllers.AbilityController.enabledAbilities`, `Controllers.BountyHunterUtil`, `Controllers.BountyHunterUtil.getBountyHunterLevel`, `Controllers.Store`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Auto track: toggle, default on — Uses the tracking ability whenever it comes off cooldown, the marker lasts 15 seconds
  - Delay: slider 0–5 s, default 0.5
  - Auto reroll: toggle, default off — Rerolls the bounty when your target is dead, gone or further away than the range below
  - Reroll range: slider 10–500 studs, default 250

### [ ] Builder
- Uses: `Controllers.BlockController`, `Controllers.ClientScript`, `Controllers.GameAnimationUtil`, `Storage.Hand.Tool`, `BuilderFortify`, `FortifyBlock`, `NoBreak`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Bed check: toggle, default off — Only fortifies blocks that are close to your bed
  - Animation: toggle, default on — Plays the hammer sound and animation
  - Limit to items: toggle, default on — Only fortifies when you are holding the hammer
  - Blacklist: text list (placeholder `block`), default {'cannon','wool'}

### [ ] Caitlyn
- Uses: `Controllers.BedwarsController`, `Controllers.ClientScript`, `Controllers.Store`, `Controllers.TeamController`, `Events.EntityDamageEvent`, `BleedSource`, `BloodAssassinSelectContract`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Minimum health: slider 1–100, default 30 — How low their health has to be before you contract them
  - Target mode: dropdown cJ, default Distance — Who gets your contract when more than one player you hit has one up, sorted the same way as killaura
  - Range: slider 1–50 studs, default 50
  - Target priorities: toggle, default off — Takes the contract with the best reward and easiest kill in range right away, instead of waiting for contract mode and target mode
  - Drop contract: toggle, default off — Drops your contract once 60 seconds have passed since taking it (the soonest the game allows) so you can take a new one. It is kept while the target is alive within range, and dropped when they die

### [ ] Card
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–100 studs, default 60 — Throws cards at anyone this close to you
  - Delay: slider 0.1–3, default 0.4 — Time to wait between card throws

### [ ] Cobalt
- Uses: `Controllers.BatteryEffectsController`, `Controllers.ClientScript`, `ConsumeBattery`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Cogsworth
- Uses: `Controllers.ClientScript`, `Controllers.GatherBotBasicController`, `GatherBotCollectItems`, `HeldItemAmount`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Collect bots: toggle, default on — The games own collect prompt stops at 10 studs, the server never checks it
  - Steal enemy bots: toggle, default off — Also empties gather bots that somebody else placed
  - Range: slider 5–500 studs, default 250
  - Delay: slider 0.1–3, default 0.3
  - Overclock: toggle, default on — Overclocks when an enemy is close
  - Overclock range: slider 1–60 studs, default 25

### [ ] Conqueror
- Uses: `Controllers.BlockController`, `Controllers.Store`, `Events.EntityDamageEvent`, `Storage.Inventory.hotbarSlot`, `BasePart`, `InventorySelectHotbarSlot`, `flag-kit`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Banner: dropdown {'Fire','Defense','Heal'}, default first entry — Which banner to put down, Fire gives the damage buff
  - Place on: dropdown {'On attack','On near'}, default first entry — On attack waits until you trade hits, On near drops it as soon as someone walks up
  - Range: slider 5–100 studs, default 30 — How close an enemy has to be for On near
  - Cooldown: slider 1–60 s, default 30 — Time before it puts another one down, a banner lasts 30 seconds
  - Legit switch: toggle, default off — Holds the banner through the hotbar and puts your item back after

### [ ] Crocowolf
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 30
  - Enemy count: slider 1–8, default 1 — Enemies in range before transforming

### [ ] Cyber
- Uses: `Controllers.AudioManager`, `Controllers.ClientScript`, `Storage.Hand.Tool`, `Storage.Hand.Tool.Name`, `Storage.Map`, `BasePart`, `DropDroneItem`, `FireGuidedProjectile`, `HeldItem`, `HeldItemAmount`, `ItemDrops`, `PickupItemDrop`, `PlayerUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Drop mode: dropdown {'Player','Generator'}, default Player — Where the stolen items get dropped to
  - Whitelist: text list, default {'emerald','diamond'}
  - Visualize: toggle, default on — Shows which item the drone is going for and how far away it is
  - Steal split: toggle, default on — Steals the generator split of other teams
  - Limit to item: toggle, default off — Only runs when you are holding the drone

### [ ] DaveyAim
- What: Aims a nearby cannon at your cursor and launches you onto a safe spot
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Davey
- Uses: `Controllers.AnimationUtil`, `Controllers.BlockBreakController`, `Controllers.BlockController`, `Controllers.CannonController`, `Controllers.CannonController.startAiming`, `Controllers.CannonHandController`, `Controllers.CannonHandController.launchSelf`, `Controllers.ClientDamageBlock`, `Controllers.ClientScript`, `Controllers.GameQueryUtil`, `Controllers.SwordController`, `Controllers.ViewmodelController`, `Events.InventoryChanged`, `Storage.AntiHit`, `AimCannon`, `AimPrompt`, `AutoDavey`, `BasePart`, `BedPlating`, `BedPlatingAmount`, `BedPlatingExpireTime`, `BedPlatingTotal`, `BillboardGui`, `DamageBlock`, `DaveyAim`, `DenyBlockBreak`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Jump on impact: toggle, default off — Jumps right after the cannon launches you
  - Break on impact: toggle, default on — Breaks the cannon when it launches you
  - Legit switch: toggle, default off — Switches to the right tool like a normal player
  - Limit to items: toggle, default off — Only breaks when you hold a tool
  - Aim Mode: dropdown {'Blatant','Legit'}, default Blatant — Blatant snaps the cannon immediately, legit turns your camera first
  - Position Mode: dropdown {'Mouse','Camera'}, default Mouse — Where to aim from
  - Search Range: slider 1–18 studs, default 10
  - Place Cannon: toggle, default on — Puts a cannon down on the nearest free block when there is none in range
  - Auto Switch: toggle, default on — Holds the cannon before placing it
  - Launch Cannon: toggle, default on — Launches you automatically, turn this off to aim and launch yourself
  - Safe Landing: toggle, default on — Finds the nearest safe clear block near your cursor and lets you click under a block to cannon up onto it
  - Flight Assist: toggle, default on — Keeps your arc locked onto the target and stops horizontal slide on landing; turn off for pure cannon physics
  - Show Target: toggle, default on — Highlights the block you are landing on until you land
  - Kit check: toggle, default on — Only aims while you are using the Davey kit

### [ ] DragonSword
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 25
  - Enemy count: slider 1–8, default 1 — Enemies in range before using the ultimate

### [ ] Drill
- Uses: `Controllers.ClientScript`, `Controllers.DrillTabletController`, `BasePart`, `DrillAttack`, `ExtractFromDrill`, `PlacedByUserId`, `PlayerUseDrillController`, `RootPart`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Auto collect: toggle, default on — Takes the diamonds and emeralds out of your drills
  - Notify on collect: toggle, default off
  - Auto attack: toggle, default on — Makes your drills shoot at nearby enemies
  - Range: slider 1–10 studs, default 10
  - Legit range: toggle, default on — Uses the normal drill range instead of the range slider
  - Attack delay: slider 0.1–1, default 0.3
  - Collect delay: slider 0.1–3, default 0.5
  - Sort: dropdown cI, default Distance

### [ ] Elder
- Uses: `Controllers.AudioManager`, `Controllers.ClientScript`, `Controllers.EldertreeController`, `Controllers.GameAnimationUtil`, `Controllers.ViewmodelController`, `ConsumeTreeOrb`, `TreeOrbSecret`, `maxActivationDistance`, `treeOrb`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Streamer mode: toggle, default off — Useful for when ur screensharing, holds the prompt for you instead
  - Animation: toggle, default on — Plays the collect animation
  - Sync to legit range: button
  - Delay: slider 0–1, default 0.2

### [ ] Eldric
- Uses: `Controllers.AbilityController`, `Controllers.ClientScript`, `Storage.Hand.Tool`, `Storage.Hand.Tool.Name`, `WarlockLinkTarget`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 24
  - Sync to legit range: button
  - Priority: dropdown {'Enemies', 'Teammates'}, default first entry — Which side the staff links first when both are in range
  - Heal teammates: toggle, default on — Links a hurt teammate when no enemy is in range

### [ ] Elektra
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 25
  - Face target: toggle, default on — Turns you at them first so the dash actually goes through them

### [ ] Ember
- Uses: `Controllers.ClientScript`, `Storage.Hand.Tool`, `HellBladeRelease`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Delay: slider 0–1, default 0.1
  - Range: slider 1–22 studs, default 22
  - Limit to item: toggle, default off

### [ ] Evelynn
- Uses: `Controllers.ClientScript`, `Controllers.SpiritAssassinController`, `EvelynnSoul`, `SpiritSecret`, `UseSpirit`, `maxActivationDistance`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–120 studs, default 60 — How far away a spirit can be for you to eat it
  - Sync to legit range: button — Sets the range to the one the game normally allows
  - Delay: slider 0–2 s, default 0.1 — How long to wait between eating spirits

### [ ] Falconer
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–150 studs, default 80
  - Delay: slider 0.1–5, default 1 — How long to wait between sending the falcon
  - Recall when clear: toggle, default on — Calls the falcon back once nobody is in range

### [ ] Farmer
- Uses: `Controllers.BlockController`, `BasePart`, `CropHarvest`, `HarvestableCrop`, `ItemDrop`, `PickupItemDrop`, `PickupReadyTime`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Collect drops: toggle, default on — Picks up the crops and seeds lying on the ground
  - Range: slider 1–60 studs, default 25 — The games own harvest prompt stops at 6 studs, so the server may refuse anything much further out
  - Sync to legit range: button

### [ ] Flora
- Uses: `Controllers.AbilityController`, `Storage.Map`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Mode: dropdown {'Void','Any Drop'}, default Void — Void - only when there is no floor at all under you Any Drop - also for long falls onto the map
  - Ground check: slider 5–200 studs, default 40 — How far down to look for ground in Any Drop mode
  - Fall speed: slider 1–100, default 20 — How fast you have to be dropping before it glides

### [ ] Freiya
- Uses: `Controllers.AbilityController`, `IceQueenStacks`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 40
  - Delay: slider 0–2 s, default 0
  - Stacks: slider 1–10, default 3 — Ice stacks an enemy needs before detonating

### [ ] GingerbreadMan
- Uses: `Controllers.BlockController`, `Controllers.LaunchPadController`, `Controllers.LaunchPadController.attemptLaunch`, `Storage.PlaceCPS`, `Storage.Tools`, `Storage.Tools.Sword`, `BasePart`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Place pads: toggle, default on — Drops a bounce pad into the cell below you whenever it is empty, so a jump lands you straight back onto one
  - Place delay: slider 0–1, default 0
  - Break launch pad: toggle, default on — Breaks the launch pad after it launches you
  - Jump after launch: toggle, default off
  - Legit switch: toggle, default off — Switches to the right tool before breaking the pad
  - Own pads only: toggle, default on
  - Successful launch only: toggle, default on — Only reacts when the pad actually launched you
  - Range: slider 1–30 studs, default 30
  - Break delay: slider 0–1, default 0.05

### [ ] Grim
- Uses: `Controllers.GrimReaperController`, `ConsumeGrimReaperSoul`, `GrimReaperChannel`, `GrimReaperSoulSecret`, `GrimSoul`, `MaxHealth`, `maxActivationDistance`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–120 studs, default 12
  - Sync to legit range: button
  - Health: slider 1–100, default 25 — Only eats a soul once your health drops to this share of your maximum
  - Delay: slider 0–2 s, default 0.1

### [ ] Grove
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Hannah
- Uses: `Controllers.ClientScript`, `Controllers.StatusEffectUtil`, `HannahExecuteInteraction`, `HannahPromptTrigger`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Target mode: dropdown cz, default Health
  - Range: slider 1–30 studs, default 30
  - Only killaura target: toggle, default off — Only executes targets that killaura is attacking

### [ ] Hephaestus
- Uses: `Controllers.AbilityController`, `Controllers.SwordController`, `Controllers.TinkerKitController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Summon tinker: toggle, default off — Calls the machine back whenever you are not mounted on it

### [ ] Jade
- Uses: `Controllers.AbilityController`, `Controllers.JadeHammerController`, `Storage.Hand.Tool`, `Storage.Map`, `AutoJade`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Height: slider 3–60 studs, default 15 — Slams once the ground is this close beneath you
  - Fall speed: slider 0–100, default 10 — Only slams once you are dropping this fast
  - Legit switch: toggle, default off — Takes the hammer out through the hotbar instead of silently
  - Switch delay: slider 0–1 s, default 0.05
  - Limit to items: toggle, default off — Only slams if the hammer is already in your hand

### [ ] Kaida
- Uses: `Controllers.AbilityController`, `Controllers.AbilityIndicatorUtil`, `Controllers.AppController`, `Controllers.ClientScript`, `Controllers.KaidaUtil`, `Controllers.SummonerClawController`, `Controllers.SummonerClawHandController`, `Storage.Hand.Tool`, `Storage.Inventory.inventory.items`, `SummonerClawAttackRequest`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Target mode: dropdown cQ, default first entry
  - Swing range: slider 1–32 studs, default 32
  - Attack range: slider 1–32 studs, default 32
  - Auto summon: toggle, default off — Charges and drops the summon circle on its own
  - Summon at: dropdown { 'Target','Camera'}, default first entry — Target drops the circle on the closest enemy, Camera drops it where you are looking
  - Charge: slider 1–100 %, default 100 — How far to charge before releasing, 100% is the full radius for your spell level
  - Summon range: slider 1–120 studs, default a.floor(b2.Instances.
SummonerKitBalance and y(b2.Instances.SummonerKitBalance.SPELL_CAST_RANGE)=='number'and b2.Instances.SummonerKitBalance.SPELL_CAST_RANGE or 45) — Capped at the range the game allows, which KitExtender can raise
  - Swing during ability: toggle, default on — Continue claw attacks while the ability is charging
  - Limit to items: toggle, default off — Only attacks while the claw is held
  - Require mouse down: toggle, default off

### [ ] Kaliyah
- Uses: `Controllers.AbilityController`, `Controllers.DragonSlayerController`, `Controllers.SprintController`, `maxActivationDistance`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - No slow: toggle, default on — Stops you from being slowed down after punching
  - Range: slider 1–20 studs, default 18
  - Sync to legit range: button
  - Stacks: slider 1–3, default 1 — How many emblems a target needs before the punch fires, 3 stacks deals 25 damage against a wall instead of 10
  - Delay: slider 0–1, default 0.1

### [ ] Krystal
- Uses: `Controllers.AbilityController`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Lani
- Uses: `Controllers.ClientScript`, `PaladinAbilityRequest`, `PaladinStartTime`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Selected player: dropdown {'None'}, default first entry — Player to use the ability on
  - Use enemy: toggle, default off — Uses the ability on the selected enemy instead of your teammate
  - Delay: slider 1–20, default 5 — How long to wait before using the ability

### [ ] Lasso
- Uses: `Controllers.ClientScript`, `Controllers.IdUtil`, `Controllers.SwordController`, `Storage.Hand`, `Storage.Hand.Tool`, `Storage.Map`, `ProjectileFire`, `ProjectileHit`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 22 — How far away someone can be for you to throw the lasso
  - Fire rate: range slider 0–1, default 0.05–0.12 — Extra random wait between lasso throws
  - Switch delay: slider 0–1 s, default 0.02 — How long to wait after throwing before switching back

### [ ] Lucia
- Uses: `Controllers.ClientScript`, `BasePart`, `DepositCoins`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Legit range: toggle, default off — Only deposits candy when your pinata is within 6 studs of you, off deposits from any distance

### [ ] Lumen
- Uses: `Controllers.SwordController`, `Storage.Hand.Tool.Name`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–120 studs, default 60
  - Full charge: toggle, default on — Holds the swing until it is fully charged, an upgraded lumen only fires the multi beam at full charge
  - Delay: slider 0–2 s, default 0.1

### [ ] Marina
- Uses: `Controllers.AbilityController`, `PlacedByUserId`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–65 studs, default 50

### [ ] Marrow
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Mode: dropdown {'Both','Low Health','Enemy Near'}, default Both
  - Range: slider 1–40 studs, default 12
  - Health: slider 1–100 %, default 45 — Drops the clouds once you fall under this

### [ ] Martin
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–22 studs, default 22
  - Delay: slider 0–2 s, default 0

### [ ] Melody
- Uses: `Controllers.ClientScript`, `Storage.Hand.Tool`, `Storage.Inventory.hotbarSlot`, `InventorySelectHotbarSlot`, `PlayGuitar`, `StopPlayingGuitar`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Self heal: toggle, default on
  - Range: slider 1–51 studs, default 51 — The guitar reaches 51 studs, which is what this defaults to
  - Use hotbar: toggle, default off — Visibly swaps onto the guitar slot before healing instead of playing it silently

### [ ] Metal
- Uses: `Controllers.AudioManager`, `Controllers.ClientScript`, `Controllers.GameAnimationUtil`, `Controllers.HiddenMetalController`, `Storage.Hand.Tool`, `Storage.Hand.Tool.Name`, `CollectCollectableEntity`, `hidden-metal`, `hidden-metal-prompt`, `maxActivationDistance`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Limit to item: toggle, default off — Only collects when you are holding the metal detector
  - Streamer mode: toggle, default off — Actually does the metal prompt thing for you
  - Animation: toggle, default on — Plays the metal collect animation
  - Range: slider 1–20 studs, default cz
  - Sync to legit range: button
  - Delay: slider 0–1, default 0.2

### [ ] Mimic
- Uses: `Controllers.AbilityController`, `Controllers.AudioManager`, `Controllers.ClientScript`, `Controllers.MimicController`, `MimicBLockPickPocketPlayer`, `MimicBlockPickPocketPlayer`, `MimicBlockPickPocketReady`, `maxActivationDistance`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–30 studs, default cx
  - Sync to legit range: button
  - Hide when clear: toggle, default off — Goes back into the block once nobody is in range

### [ ] Miner
- Uses: `Controllers.ClientScript`, `BasePart`, `DestroyPetrifiedPlayer`, `PetrifyId`, `petrified-player`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Legit range: toggle, default off — Only breaks petrified players within 6 studs of you, off breaks them from any distance

### [ ] Mushroom
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Ingredient: dropdown {'Mushrooms','Flowers','Thorns'}, default first entry — What to top the flask up with
  - Delay: slider 0.1–5, default 0.5

### [ ] Nahila
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Health: slider 1–100, default 60 — Heals at or below this much health
  - Heal teammates: toggle, default on
  - Ally range: slider 1–60 studs, default 25

### [ ] Nazar
- Uses: `LifeForce`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Health: slider 1–100, default 70 — Consumes once your health drops below this
  - Life force: slider 1–150, default 35 — Life force you need stored before consuming
  - Range: slider 1–60 studs, default 25
  - Consume life force: toggle, default on — Converts stored life force into health when hurt
  - Empower attacks: toggle, default on — Turns on empowered attacks when an enemy is close and turns them off after

### [ ] Necromancer
- Uses: `Controllers.ClientScript`, `ActivateGravestone`, `ArmorType`, `BowType`, `GravestonePlayerUserId`, `GravestonePosition`, `GravestoneSecret`, `SwordType`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–40 studs, default 12
  - Delay: slider 0.1–3, default 0.3 — How long to wait between claiming gravestones

### [ ] Noelle
- Uses: `Storage.Hand.`, `Storage.Hand.Tool.Name`, `RequestMoveSlime`, `SlimeData`, `SlimeModelFolder`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Notify on direct: toggle, default off
  - Limit to item: toggle, default off
  - Frosty slime target: dropdown {'None'}, default first entry — Player to send frosty slimes to
  - Heal slime target: dropdown { 'None'}, default first entry — Player to send heal slimes to
  - Sticky slime target: dropdown {'None'}, default first entry — Player to send sticky slimes to
  - Void slime target: dropdown {'None'}, default first entry — Player to send void slimes to

### [ ] Nyx
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Pyro
- Uses: `UpgradeFlamethrower`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Delay: slider 0–2 s, default 0.1 — Wait between each upgrade it buys
  - `Pyro buy {cx}`: toggle, default on

### [ ] Ragnar
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Ramil
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Target mode: dropdown cy, default Distance
  - Range: slider 1–25 studs, default 25
  - Use moving tornado: toggle, default off — Also uses the moving tornado when a target is in tornado range
  - Tornado range: slider 1–35 studs, default 25

### [ ] Raven
- Uses: `Controllers.ClientScript`, `Controllers.RavenController`, `Storage.EquippedKits`, `BodyForce`, `SpawnRaven`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Teleport: button — Spawns a raven and teleports it to the player nearest your mouse

### [ ] SheepHerder
- Uses: `Controllers.ClientScript`, `SheepData`, `SheepModel`, `TameSheep`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–200 studs, default 20
  - Infinite range: toggle, default off — Tames every sheep on the map, the server may still reject far ones
  - Delay: slider 0–1, default 0.1

### [ ] ShielderUlt
- Uses: `Controllers.InfernalShieldController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Enemy count: slider 1–8, default 1 — Enemies in range before slamming
  - Delay: slider 0.5–10, default 2

### [ ] Sigrid
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Only in combat: toggle, default off — Waits until somebody is nearby instead of resummoning on cooldown
  - Charge attack: toggle, default off — Charges at whoever is in range when you are riding the elk
  - Range: slider 1–80 studs, default 40

### [ ] Silas
- Uses: `Controllers.AbilityController`, `UpdateRebellionAura`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Swap aura: toggle, default on — Uses the damage aura near enemies and the healing aura near hurt allies
  - Press the attack: toggle, default on — Uses the shield ability when an enemy gets close

### [ ] Skoll
- Uses: `Controllers.AbilityController`, `Controllers.ClientScript`, `Controllers.VoidHunterKitController`, `Controllers.VoidHunterKitController.`, `Controllers.VoidHunterKitController.onAbilityUsed`, `AutoSkoll`, `TotalShield`, `VoidHunter_MarkAbilityRequest`, `VoidHunter_TargetMarkRemoved`, `VoidHunter_TargetMarked`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Target mode: dropdown cF, default first entry
  - Range: slider 1–100 studs, default 50 — Fenrir travels 39 studs a second and lives 3 seconds
  - Aim wolf: toggle, default on — Throws Fenrir straight at your target instead of wherever your camera points
  - Auto detonate: toggle, default on — Sets the mark off, which costs you the damage buff on them
  - Detonate at: dropdown {'Low health','Instantly','Before it expires'}, default first entry — Low health finishes them off, Before it expires keeps the buff until the mark runs out
  - Health: slider 1–100 %, default 30 — Blows the mark for 20 damage once they drop under this

### [ ] Smoke
- Uses: `Controllers.ClientScript`, `ConsumeItem`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 25
  - Health: slider 1–100 %, default 50 — Pops the bomb at or below this much health
  - Delay: slider 0.5–15, default 5

### [ ] Sophia
- Uses: `Controllers.ClientScript`, `Controllers.IdUtil`, `Storage.Hand.Tool`, `Storage.Hand.Type`, `ProjectileFire`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 22
  - Fire rate: range slider 0–1, default 0.05–0.12 — Extra random wait between staff shots
  - Switch delay: slider 0–1 s, default 0.02 — How long it holds the staff before swapping back

### [ ] StarCollector
- Uses: `Controllers.GameAnimationUtil`, `Controllers.StarCollectorController`, `Controllers.ViewmodelController`, `stars_ProximityPrompt`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Animation: toggle, default on — Plays the collect animation
  - Range: slider 1–20 studs, default 12
  - Delay: slider 0–1, default 0.2

### [ ] Styx
- Uses: `Controllers.StyxKitController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Taliyah
- Uses: `Controllers.BedwarsShop.getShopItem`, `Controllers.BedwarsShopController`, `Controllers.ClientScript`, `Controllers.Store`, `Controllers.TaliyahUtil`, `BedwarsAddItemPurchased`, `BedwarsItemShop`, `BedwarsPurchaseItem`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Iron: toggle, default on — Sells your chicken when the currency is iron
  - Emerald: toggle, default on — Sells your chicken when the currency is emerald
  - Diamond: toggle, default on — Sells your chicken when the currency is diamond
  - Amount: slider 1–1000, default 2 — Only sells if the currency is selling for the selected amount

### [ ] Terra
- Uses: `Controllers.BlockKickerKitController`, `Controllers.BlockKickerKitController.getKickBlockProjectileOriginPosition`, `AutoTerra`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Distance: slider 1–1000 px, default 1000 — How far from your mouse a target can be on screen for your kicked block to aim at them

### [ ] Trap
- Uses: `Controllers.AbilityController`, `Controllers.BlockController`, `Controllers.BlockPlacementController`, `Controllers.GameQueryUtil`, `Controllers.Store`, `Controllers.TrapperController`, `Controllers.TrapperUtil`, `Storage.Hand.Tool`, `Storage.Inventory.hotbarSlot`, `DontBlockAbilityRaycast`, `InventorySelectHotbarSlot`, `IsCasting`, `PlacedByUserId`, `SnapTrapState`, `TrapperSurfaceNormal`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Mode: dropdown {'Bed ring','Enemies'}, default first entry — Bed ring surrounds a bed, Enemies throws ahead of nearby targets so the trap lands where they are going
  - Type: dropdown {'Auto','Snap','Venom','Explosive'}, default first entry — Auto uses your selected stocked trap on enemies and the Traps list around beds
  - Bed: dropdown {'Your bed','Enemy bed'}, default first entry
  - Radius: slider 1–5, default 2
  - Bed range: slider 4–60 studs, default 20 — How close the bed has to be before placing
  - Amount: slider 1–8, default 3 — How many traps to throw each time around a bed
  - Place range: slider 1–45 studs, default 30 — How far you can throw, capped at the game's throw range
  - Delay: slider 0.35–10 s, default 0.5 — Wait between enemy throws or bed rings, never faster than the game's cooldown
  - Ignore behind walls: toggle, default off — Skips enemies you can't see, the throw path is always checked
  - Auto detonate: toggle, default on — Sets off your armed explosives when an enemy is inside the blast and will still be there
  - Switch back: toggle, default on — Goes back to your old hotbar slot after placing an inventory trap, Trapper throws never change your held item
  - Trap notify: toggle, default off
  - List: text list (placeholder `item`), default { 'snap_trap','venom_trap','explosive_trap','invisible_landmine','spike_trap','tesla_trap','grave_trap','lucky_block_trap'} — Bed ring trap priority, Trapper traps use your kit stock and other traps use your inventory

### [ ] Triton
- Uses: `Controllers.ClientScript`, `Controllers.IdUtil`, `Storage.Hand.Tool`, `Storage.Hand.Tool.Name`, `Storage.Map`, `ProjectileFire`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Fall speed: slider 10–200 studs, default 60 — How fast you have to be falling before it throws
  - Search range: slider 4–60 studs, default 40 — How far out it looks for ground to land on
  - Legit switch: toggle, default on — Shows the item switch on your screen
  - Switch back: toggle, default on — Goes back to your last item after throwing
  - Switch back delay: range slider 0–2, default 0.1–0.2
  - Limit to item: toggle, default off — Only throws when you are already holding the trident

### [ ] Trixie
- Uses: `Controllers.AbilityController`, `Controllers.AbilityController.cooldownController`, `Controllers.AbilityController.cooldownController.setOnCooldown`, `Controllers.AbilityController.useAbility`, `AutoTrixie`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Warp to target: toggle, default on — Turns you at the closest enemy before warping so the portal lands on them
  - Warp range: slider 5–80 studs, default 40
  - Rewind on low health: toggle, default on — Rifts you back out when your health gets low
  - Health: slider 1–100 %, default 40
  - Infinite warp: toggle, default off — Removes Rift Warp's clientside cooldown

### [ ] Uma
- Uses: `Controllers.AbilityController`, `Controllers.AudioManager`, `Controllers.ClientScript`, `Controllers.GameAnimationUtil`, `Controllers.IdUtil`, `Storage.Hand.Tool`, `Storage.Map`, `ItemDrop`, `ProjectileFire`, `ReadySummonedAttackSpirits`, `ReadySummonedHealSpirits`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–80 studs, default 50
  - Animation: toggle, default on
  - Auto summon: toggle, default off — Summons spirits for you when you run out
  - Use heal spirit: toggle, default on
  - Use attack spirit: toggle, default on
  - Target item drops: toggle, default on
  - Diamond: toggle, default on

### [ ] Vanessa
- Uses: `Controllers.TripleShotProjectileController`, `AutoVanessa`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] VoidKnight
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Keep: slider 0–64, default 0 — Resources left untouched in your inventory
  - Range: slider 1–60 studs, default 30
  - Iron: toggle, default on
  - Emeralds: toggle, default on
  - Ascend: toggle, default on — Uses void ascension when an enemy is close

### [ ] VoidRegent
- Uses: `Controllers.AbilityController`, `Controllers.BlockController`, `Controllers.VoidAxeController`, `Storage.Hand.Tool`, `Storage.Map`, `AutoVoidRegent`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Height: slider 3–60 studs, default 15 — Slams once the ground is this close beneath you
  - Fall speed: slider 0–100, default 10 — Only slams once you are dropping this fast
  - Legit switch: toggle, default off — Takes the axe out through the hotbar instead of silently
  - Switch delay: slider 0–1 s, default 0.05
  - Limit to items: toggle, default off — Only slams if the axe is already held
  - Auto clutch: toggle, default off — Dashes the void axe back towards solid ground when you fall off the map
  - Clutch range: slider 10–60 studs, default 45 — How far to look for ground to dash back to
  - Clutch depth: slider 10–150 studs, default 60 — Nothing beneath you within this counts as the void
  - Clutch fall speed: slider 0–100, default 10 — Only clutches once you are dropping this fast
  - Clutch face ground: toggle, default on — Turns you towards the ground first, the dash always goes where you face

### [ ] Vulcan
- Uses: `Controllers.Store`, `Controllers.TurretCameraController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–1000 studs, default 500

### [ ] Warden
- Uses: `Controllers.JailorController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 25

### [ ] Warrior
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–40 studs, default 14
  - Enemy count: slider 1–8, default 1 — Enemies in range before striking

### [ ] Whim
- Uses: `Controllers.ClientScript`, `Controllers.IdUtil`, `Controllers.MageController`, `Controllers.MageKitUtil.MageElementMeta`, `Controllers.MageKitUtil.changeMageKitAppearance`, `Controllers.MageKitUtil.getUnlockedMageElements`, `Controllers.Store`, `Controllers.SwordController`, `Storage.Hand.Type`, `Storage.Inventory.`, `Storage.Map`, `BasePart`, `ElementTome`, `InventorySelectHotbarSlot`, `LearnElementTome`, `MageElementIndex`, `ProjectileFire`, `ProjectileHit`, `TomeSecret`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Cast spells: toggle, default on — Casts the magic book at whoever you are hitting
  - Range: slider 1–60 studs, default 22
  - Fire rate: range slider 0–1, default 0.05–0.12
  - Switch delay: slider 0–1 s, default 0.02
  - Read tomes: toggle, default on — Reads every Tome of the Elements it can reach so Whim unlocks its spells
  - Tome range: slider 1–500 studs, default 10 — The prompt the game gives you stops at 10 studs
  - Tome delay: slider 0.1–5 s, default 0.5 — How often it looks for a tome
  - Notify: toggle, default on — Tells you which element you picked up

### [ ] Whisper
- Uses: `Controllers.AbilityController`, `Controllers.ClientScript`, `Controllers.OwlAbilityController`, `Controllers.OwlKitController`, `Controllers.OwlKitController.`, `Controllers.OwlKitController.onAbilityUsed`, `AutoWhisper`, `HumanoidRootPart`, `IsOwlTarget`, `MaxHealth`, `SummonOwl`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Heal: toggle, default on — Heals the player your owl is on when their health gets low
  - Health: slider 1–100 %, default 99
  - Fly: toggle, default on — Lifts the player your owl is on once they fall well below where they last stood over the void, so it never fires on normal jumps or when bridging
  - Auto owl: toggle, default off — Sends the owl to the teammate you pick as soon as the ability is up
  - Teammate: dropdown cJ, default first entry — Who the owl gets summoned onto
  - FOV: slider 1–1000, default 150
  - Range circle: toggle, default off — Shows the FOV as a circle around your mouse
  - Circle color: colour
  - Circle transparency: slider 0–1, default 0.5
  - Circle thickness: slider 1–10, default 1 — How wide the circle's outline is, has no effect when the circle is filled
  - Circle filled: toggle, default off

### [ ] Xurot
- Uses: `Controllers.ClientScript`, `DragonBreath`, `VoidDragonAction`, `VoidDragonDeactive`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–200 studs, default 120
  - Delay: slider 0.1–3, default 0.5 — How long to wait between breaths

### [ ] Yeti
- Uses: `Controllers.AbilityController`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–60 studs, default 30
  - Enemies: slider 1–8, default 1 — How many enemies need to be in range before it roars

### [ ] Yuzi
- Uses: `Controllers.DaoController`, `AutoYuzi`, `enterChargingState`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —

### [ ] Zeno
- Uses: `Controllers.AbilityController`, `Controllers.WizardStaffController`, `Controllers.WizardUtil`, `Storage.Hand.Tool`, `Storage.Inventory.inventory.items`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Target mode: dropdown cG, default Distance
  - Limit to item: toggle, default on — Only casts when you are holding a staff
  - AFK check: toggle, default off — Stops casting once you have not touched your mouse or keyboard for 30 seconds
  - Use lightning strike: toggle, default on
  - Zeno use lightning storm: toggle, default off
  - Auto shockwave: toggle, default off — Uses the shockwave ability when a target is near
  - Range: slider 1–60 studs, default 35
  - Delay: slider 0–10, default 0.5

### [ ] Zephyr
- Uses: `Controllers.JumpHeightController`, `NotifyAirJump`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Lead: slider 0.05–0.5 s, default 0.15 — How long before the pull down it jumps

### [ ] Zola
- Uses: `Controllers.ClientScript`, `Events.EntityDamageEvent`, `AttemptSoulLink`, `SoulLinkFormed`, `SoulLinkRemoved`
- Method: _to be written when rebuilt_
- Ours: not built · Test: —
- Options:
  - Range: slider 1–50 studs, default 30


## Utility (Lobby)

### [-] AutoMatchDodge
- What: Holds you on the loading screen of your next match so you can leave before it counts, its checks are set in the match
- Uses: `Storage.Inventory`, `Storage.Inventory.inventory`, `Controllers.InventoryViewmodelController`, `Controllers.Store`, `Storage.Inventory`, `Storage.Inventory.inventory`, `Controllers.Store`, `Controllers.InventoryViewmodelController`, `Controllers.Store`, `Storage.Inventory`, `Storage.Inventory.inventory`, `AbsoluteContentSize`, `AbsolutePosition`, `AbsoluteSize`, `AimAssist`, `Anti-AFK`, `AntiEffect`, `AntiFall`, `AntiFall/Mode`, `AntiHit`, `AntiLasso`, `AntiSuffocate`, `AntiVoidFlag`
- Method: Their loader holds the join on the loading screen with a namecall hook installed before the game loads; in the match it scores every opponent from fetched stats (win rate, K/D, rank, kit, level...) and, in ranked queues by default, tells you to leave when more than one opponent scores higher, or when your team is smaller; otherwise it releases the load after Load timeout.
- Ours: not built
- Test: skipped for now: it needs a hook that runs before the game loads (our hub starts later) and by default only acts in ranked queues, which I do not queue. Come back at the end

### [-] AutoGamble
- What: Automatically opens lucky crates
- Uses: `Controllers.ClientScript`, `Controllers.CrateAltarController`, `Controllers.Store`, `CrateOpened`, `OpenRewardCrate`, `RewardCrate`
- Method: _to be written when rebuilt_
- Ours: not built
- Test: SKIPPED under the no-Robux-content rule: it opens lucky crates (Consumable inventory -> CrateAltarController:pickCrate -> RewardCrate/OpenRewardCrate). Tell me if you want it anyway

### [x] AutoQueue
- What: Joins the queue for the chosen mode while you wait in the lobby, you have to lead your party
- Uses: `Controllers.QueueController`, `LobbyQueue`, `queue-meta`
- Method: _to be written when rebuilt_
- Ours: see test
- Test: ours exists since bw-12: lobby AutoQueue (`BwAutoQueue` + mode) joined every test match; after a match ends you are sent to the lobby and it queues again there
- Options:
  - Mode: dropdown a8, default a9['BedWars (Solo)']and'BedWars (Solo)'or a8[1]

### [x] MatchHistoryViewer
- What: Opens the match history viewer
- Uses: `MatchHistoryApp`, `RequestMatchHistory`, `app-controller`, `game-core`, `match-history`, `match-history-moderation-app`, `offline-player-util`
- Method: Opens the game's MatchHistoryModerationApp for my own account through the AppController, then fills it from `RequestMatchHistory:CallServer(myName)`.
- Ours: bw-51 `BwMatchHistory` (a one-shot switch)
- Test: PRIVATE MATCH 18 Dec: window opened, 10 matches returned and shown; closed again. Lobby not tried (same code)

### [x] SetEmote
- What: Plays the selected emote on your character in the lobby, other players can see animated ones too
- Uses: `BillboardGui`, `ImageLabel`, `MoveDirection`, `PlayingEmote`, `animation-util`, `emote-display-meta`, `emote-meta`, `emote-type`
- Method: Finds the emote in EmoteMeta, sets my character's `PlayingEmote` attribute, plays its begin sound and its animation (or shows its picture above my head), stops after 6 s or when I move.
- Ours: bw-51 `BwSetEmote` + setting `BwSetEmoteName` (default nightmare; no drop-down yet). NOT built: begin sound, stop-on-move
- Test: PRIVATE MATCH 18 Dec: 'nightmare' -> attribute set and its animation playing on my character. What other players see was not checked (alone)
- Options:
  - Emote: dropdown bk, default nightmare


## Render (Lobby)

### [-] KitSkinChanger
- What: Applies any BedWars kit skin client-side using preview models and caches them for matches
- Uses: `Controllers.Store`, `BoolValue`, `ClientFlameReady`, `Controllers`, `HumanoidRootPart`
- Method: _to be written when rebuilt_
- Ours: not built
- Test: SKIPPED under the no-Robux-content rule: shows paid kit skins you do not own (match and lobby versions)
- Options:
  - Kit: dropdown a4.Kits, default All
  - Kit skin: dropdown a4.AllSkins, default None
  - Kit item skins: toggle, default on — Also equips the kit skin's weapon and armor skins in the lobby
