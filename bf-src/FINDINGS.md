# Blox Fruits: what the game's own client code shows (13 Dec 2026)

Sources: bf-src/game-decompiles (decompiled live). CokeBoys was only observed (GUI, saved config, effects); none of its source is used.

- **Mouse**: ReplicatedStorage.Mouse is a table; `Hit`/`Target` are plain fields refreshed by updateMouse (on mouse move and every task.wait). Has a built-in `AAIM` player-attribute branch aiming at the nearest player. Soru reads `Mouse.Hit.p`; CombatController reads `Mouse.Hit` for guns. Skill aim = answer reads of Hit/Target through the table's metatable.
- **Buso**: char tag "Buso"; `HasBuso` child / `BusoEnabled` attribute = on; the game's Aura script calls `Remotes.CommF_:InvokeServer("Buso")`.
- **Observation**: `Global.OM` (ObservationManager instance) `:setActive(bool)`, then `Remotes.CommE:FireServer("Ken", state)`; player attribute `KenActive`; `DisableKen` remote forces off and blocks for 5 s; `KenDisabled` child blocks.
- **Dash**: Dodge adds char attribute `DashLength` (also `DashLengthAir`, `DashLengthGround`); fires `CommE("Dodge", nil, dir, len, serverTime)`.
- **Speed**: Movement + Swim adds `SpeedMultiplier - 1`. **Water**: char attribute `WaterWalking`. **Jump**: Humanoid.JumpPower (the script remembers the last value set).
- **Energy**: `Character.Energy` IntConstrainedValue. Also `Busy`, `Stun`, `Jumps`, `Dodges` values; char attributes `InCombat`, per-key cooldowns (`FruitZCooldown`, ...), `FlashstepCooldown`.
- **Race ability**: `CommE:FireServer("ActivateAbility")`.
- **Basic attack**: `Net:RemoteEvent("RegisterAttack"):FireServer(swingLength, comboIndex)` then hits via `Global.SendHitsToServer(firstPart, {{character, part}, ...})` (the game's own coroutine adds its id and fires RegisterHit). Guns: `ShootGunEvent`.
- **Players**: `Data.Level/Race/DevilFruit/Fragments/Beli`, `leaderstats["Bounty/Honor"]`, attributes `InSafeZone`, `KenActive`, `CurrentLocation`; characters live in workspace.Characters, NPCs in workspace.Enemies.
- **Sky**: CokeBoys "Flaming Sunset" = Sky with faces 415688378/193/242/310/274/354.
