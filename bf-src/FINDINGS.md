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

## 13 Dec (bf-17/18)
- Cooldowns: `<Key><BloxFruit|Melee|Sword|Gun>Cooldown` on the character = server time (workspace:GetServerTimeNow) when ready. `GunXCooldown`-style names stay 0.
- V4: `Backpack.Awakening.RemoteFunction:InvokeServer(true)`; needs `Character.RaceEnergy.Value >= 1` (NumberValue), `RaceTransformed` false, Stun 0, Busy false, `Util.IsTransformed(char,false,false)` false.
- Held skills stop on Stun rise / health drop unless char attribute `UnbreakableAll` (or `Unbreakable<Kind>` within 2 s).
- Skill keys are refused client-side while `Stun.Value > 0` or `Busy`.
- Items: `ItemReplicationService:GetItems()` entries {ItemId, Key, Value, NetworkedUID}; `ItemConfig.tryGet(id):unwrap()` -> Index.IdType (Moveset/Accessory/Skin/Title...), Inventory.Brackets[1] (Swords/Guns/Gear/Accessories/Trinkets), Inventory.Groups (Wardrobe/Stash).
- Player attrs: LastDamageTakenAt / LastDamageTick on the character.
- CokeBoys "Anti Combo" is "Portal X Escape - Uses Portal X to escape combos when available" (re-read 13 Dec). It has no option named Smart Observation and none for Skull Guitar X.
- Other players' characters replicate `<Key><Tool>Cooldown` attributes and their Backpack tools at any distance: an enemy's cast can be named (weapon + key) from the attribute jump. Own casts: attribute set 115 ms (Buddy Sword Z) / 313 ms (Buddy Sword X) after the key.
- Which moves break observation is server-side only; no client data. Server tells the victim with Remotes.DisableKen (5 s lockout, KenDisabled child). A player-made Ken off/on has no lockout (0.1 s seen).
