# Kit handlers

Account owns only: berserker (Ragnar), defender, sword_shield. A custom match has no way to set a kit, so every handler is tried with the kit ITEM from `/i` first ("raw"). CatVape pieces are cut to /home/claude/cvwork/kits/<Name>.lua (not in this repo).

| Kit | game kit id | remotes | controllers | tags | options | status |
|---|---|---|---|---|---|---|
| Abaddon | scarab |  | AbilityController, BlockController | chest, scarab_spawner | 7 |  |
| Adetunde | frost_hammer_kit | UpgradeFrostyHammer | AdetundeUtil |  | 2 |  |
| Agni | agni |  | AbilityController |  | 4 |  |
| Arachne | spider_queen |  | AbilityController |  | 2 |  |
| Beekeeper | beekeeper | PickUpBee |  | bee, beehive | 8 | RAW: beehive placement not taken (0 tagged), no bees in the world without the kit |
| BountyHunter | bounty_hunter |  | AbilityController, BountyHunterUtil |  | 4 |  |
| Builder | builder | FortifyBlock | BlockController, GameAnimationUtil | bed, block | 4 |  |
| Caitlyn | blood_assassin | BloodAssassinSelectContract | BedwarsController, TeamController |  | 6 |  |
| Card | card |  | AbilityController |  | 2 |  |
| Cobalt | battery | ConsumeBattery | BatteryEffectsController |  | 0 |  |
| Cogsworth | steam_engineer | GatherBotCollectItems | GatherBotBasicController |  | 5 |  |
| Conqueror | vesta |  | BlockController | flag-kit | 6 |  |
| Crocowolf | beast |  | AbilityController |  | 2 |  |
| Cyber | cyber | DropDroneItem, PickupItemDrop | AudioManager | Drone | 6 |  |
| Davey | davey | DamageBlock | AnimationUtil, BlockBreakController, BlockController, CannonController, CannonHandController, ClientDamageBlock, GameQueryUtil, SwordController, ViewmodelController | cannon | 14 | built + proven (AutoDavey, DaveyAim) |
| DragonSword | dragon_sword |  | AbilityController |  | 2 |  |
| Drill | drill | DrillAttack, ExtractFromDrill, PlayerUseDrillController | DrillTabletController | Drill | 8 |  |
| Elder | bigman | ConsumeTreeOrb | AudioManager, EldertreeController, GameAnimationUtil, ViewmodelController | treeOrb | 5 |  |
| Eldric | warlock | WarlockLinkTarget | AbilityController |  | 4 |  |
| Elektra | elektra |  | AbilityController |  | 2 |  |
| Ember | ember | HellBladeRelease |  |  | 3 |  |
| Evelynn | spirit_assassin | UseSpirit | SpiritAssassinController, StatusEffectUtil | EvelynnSoul | 4 |  |
| Falconer | falconer |  | AbilityController |  | 3 |  |
| Farmer | farmer_cletus | CropHarvest, PickupItemDrop | BlockController | HarvestableCrop, ItemDrop | 5 |  |
| Flora | queen_bee |  | AbilityController |  | 3 |  |
| Freiya | ice_queen |  | AbilityController |  | 3 |  |
| GingerbreadMan | gingerbread_man |  | BlockController, LaunchPadController |  | 9 |  |
| Grim | grim_reaper | ConsumeGrimReaperSoul | GrimReaperController | GrimSoul | 4 |  |
| Grove | spirit_gardener |  |  |  | 1 |  |
| Hannah | hannah | HannahPromptTrigger | StatusEffectUtil |  | 3 |  |
| Hephaestus | tinker |  | AbilityController, SwordController, TinkerKitController |  | 1 |  |
| Jade | jade |  | AbilityController, JadeHammerController |  | 5 | KitExtender proven; AutoKit part open |
| Kaida | summoner | SummonerClawAttackRequest | AbilityController, AbilityIndicatorUtil, KaidaUtil, SummonerClawController, SummonerClawHandController, SummonerKitController |  | 11 |  |
| Kaliyah | dragon_slayer |  | AbilityController, DragonSlayerController, SprintController |  | 5 |  |
| Krystal | glacial_skater |  | AbilityController | bed, block | 0 |  |
| Lani | paladin | PaladinAbilityRequest |  |  | 4 |  |
| Lasso | cowgirl | ProjectileFire, ProjectileHit | IdUtil, SwordController |  | 3 |  |
| Lucia | pinata | DepositCoins |  |  | 1 |  |
| Lumen | lumen |  | SwordChargeController, SwordController |  | 3 |  |
| Marina | jellyfish |  | AbilityController | jellyfish | 1 |  |
| Marrow | skeleton |  | AbilityController |  | 3 |  |
| Martin | cactus |  | AbilityController |  | 2 |  |
| Melody | melody | PlayGuitar, StopPlayingGuitar |  |  | 5 | RAW REFUSED without the kit: PlayGuitar healed nothing (40 -> 40), guitar in hand |
| Metal |  | CollectCollectableEntity | AudioManager, GameAnimationUtil, HiddenMetalController | hidden-metal | 5 |  |
| Mimic | mimic | MimicBlockPickPocketPlayer, MimicBlockPickPocketReady | AbilityController, AudioManager, MimicController |  | 3 |  |
| Miner | miner | DestroyPetrifiedPlayer |  | petrified-player | 1 |  |
| Mushroom | alchemist |  | AbilityController |  | 2 |  |
| Nahila | oasis |  | AbilityController |  | 3 |  |
| Nazar |  |  |  |  | 4 |  |
| Necromancer | necromancer | ActivateGravestone |  | Gravestone | 2 |  |
| Noelle | slime_tamer | RequestMoveSlime |  |  | 6 |  |
| Nyx | midnight |  | AbilityController |  | 0 |  |
| Pyro | pyro | UpgradeFlamethrower |  |  | 1 |  |
| Ragnar | berserker |  | AbilityController | bed | 0 |  |
| Ramil | airbender |  | AbilityController |  | 4 |  |
| Raven | raven |  | RavenController |  | 1 |  |
| SheepHerder |  | TameSheep |  |  | 3 |  |
| ShielderUlt | shielder |  | InfernalShieldController |  | 3 |  |
| Sigrid | elk_master |  | AbilityController |  | 4 |  |
| Silas | rebellion_leader |  | AbilityController |  | 3 |  |
| Skoll | void_hunter |  | AbilityController, VoidHunterKitController |  | 6 |  |
| Smoke | smoke | ConsumeItem |  |  | 3 | RAW REFUSED without the kit: ConsumeItem answered false |
| Sophia | winter_lady | ProjectileFire | FrostyGunController, IdUtil |  | 3 |  |
| StarCollector | star_collector |  | GameAnimationUtil, StarCollectorController, ViewmodelController | stars | 4 |  |
| Styx | styx |  | StyxKitController |  | 0 |  |
| Taliyah | taliyah | BedwarsPurchaseItem | BedwarsShop, BedwarsShopController, TaliyahUtil | BedwarsItemShop | 4 |  |
| Terra | block_kicker |  | BlockKickerKitController |  | 1 |  |
| Trap |  |  | AbilityController, BlockController, BlockPlacementController, GameQueryUtil, TrapperController, TrapperUtil | DontBlockAbilityRaycast, bed, trapper_trap | 13 |  |
| Triton | harpoon | ProjectileFire | IdUtil |  | 6 | RAW OK without the kit: harpoon thrown at ground pulled me 15 studs |
| Trixie | void_walker |  | AbilityController |  | 5 |  |
| Uma | spirit_summoner | ProjectileFire | AbilityController, AudioManager, GameAnimationUtil, IdUtil | ItemDrop | 9 |  |
| Vanessa | triple_shot |  | TripleShotProjectileController |  | 0 |  |
| VoidKnight | void_knight |  | AbilityController |  | 5 |  |
| VoidRegent | regent |  | AbilityController, BlockController, VoidAxeController |  | 10 | KitExtender |
| Vulcan | vulcan |  | TurretCameraController |  | 2 |  |
| Warden | jailor |  | JailorController | jailor_soul | 1 |  |
| Warrior | warrior |  | AbilityController |  | 2 |  |
| Whim | mage | LearnElementTome, ProjectileHit | IdUtil, MageController, MageKitUtil, SwordController | ElementTome | 8 |  |
| Whisper | owl | SummonOwl | AbilityController, OwlAbilityController, OwlKitController | block | 11 |  |
| Xurot | void_dragon | DragonBreath, VoidDragonAction, VoidDragonDeactive |  |  | 2 | KitExtender |
| Yeti | yeti |  | AbilityController |  | 2 |  |
| Yuzi | dasher |  | DaoController |  | 0 | KitExtender |
| Zeno | wizard |  | AbilityController, WizardStaffController, WizardUtil |  | 8 |  |
| Zephyr | wind_walker | NotifyAirJump | JumpHeightController |  | 1 |  |
| Zola | soul_broker | AttemptSoulLink, SoulLinkFormed, SoulLinkRemoved |  |  | 1 |  |

Items that `/i` gives (checked against the item table): bee, bee_net, beehive, candy, cannon, chicken_shop_item, damage_banner, defense_banner, heal_banner, drone, flamethrower, frost_crystal, frost_staff_1..3, grave_trap, guitar, gumdrop_bounce_pad, hammer, harpoon, infernal_saber, invisible_landmine, jellyfish, lasso, light_sword, lucky_block_trap, mage_spellbook, metal_detector, raven, scarab_spawner, slime_tamer_flute, smoke_bomb, snap_trap, spike_trap, spirit_staff, summon_stone, tesla_trap, venom_trap, void_axe, warlock_staff, explosive_trap.

## Built so far (bw-86)
| Kit | Feature key | Status |
|---|---|---|
| Triton | BwKitTriton | PROVEN without the kit: stepped off a bridge over the void at y 49, fell to y 31, 1 throw accepted, pulled back up to y 45, alive |
| Pyro | BwKitPyro | built; server answers false to UpgradeFlamethrower without the kit (12 embers untouched) - needs the kit |
| Melody | BwKitMelody | built; PlayGuitar heals nothing without the kit - needs the kit |
| Smoke | BwKitSmoke | built; ConsumeItem on the bomb answers false without the kit - needs the kit |
| Ember | BwKitEmber | built; not tried on a target yet |
| Beekeeper | BwKitBeekeeper | built; no bees exist without a Beekeeper in the match - needs the kit |
| Lasso | BwKitLasso | built (bw-87); RAW: lasso ProjectileFire accepted without the kit (speed 200, gravity 135, 8 s delay); not yet shown on a target |
| Sophia | BwKitSophia | built (bw-87); RAW: frost_staff_1 fires frosty_snowball_1 (speed 280, no gravity, 1 s delay), accepted without the kit; mist-mode enum not found yet (FrostyGunController.projectileMode was 0); not yet shown on a target |
| Conqueror | BwKitConqueror | built (bw-87); banner block placement is not taken without the kit (0 flag-kit tagged, banners not used up) - needs the kit |

### Target proofs on a Diamond Guardian (bw-87, no kit, items from /i)
| Kit | Result |
|---|---|
| Ember | PROVEN: 8 blasts in 4 s took the guardian from 450 to 102 hp |
| Lasso | throws and reports the hit (1 throw, 1 hit in 5 s; 8 s item cooldown) but the guardian was not pulled and got no effect - works mechanically, effect on a PLAYER not shown |
| Sophia | swapped the staff out of mist mode by itself (FrostyGunMode: PROJECTILE = 1, MIST = 0, in kits["frosty-gun"]["frosty-gun-util"]), then 4 shots, all answered false and no damage - needs the kit (a shot in mist mode had been "accepted" earlier but does nothing) |

### bw-88
| Kit | Feature key | Status |
|---|---|---|
| Eldric | BwKitEldric | built (WARLOCK_LINK ability + WarlockLinkTarget{target}); not tried: I could not get the staff into my hand in the test (hotbar move failed) |
| Lumen | BwKitLumen | built (SwordChargeController start/stopCharging, swing with the charge time, SwordChargedSwing event); not tried for the same reason |
| Raven | BwKitRaven | built (Teleport button); SpawnRaven gave no raven without the kit - needs the kit |
| Marina | BwKitMarina | built; `electrify_jellyfish` reports usable, but a jellyfish block does not place without the kit - needs the kit |

### bw-89 proofs (test helper BW.toHotbar)
| Kit | Result |
|---|---|
| Eldric | PROVEN without the kit: staff in hand, 1 link, server answered true, guardian 450 -> 384 hp in 5 s |
| Lumen | charges and swings by itself (4 swings in 7 s, no error); no damage seen on a guardian 27 studs away and 11 above me - effect not shown |

### bw-90
| Kit | Feature key | Status |
|---|---|---|
| GingerbreadMan | BwKitGingerbread | built; RAW: a gumdrop_bounce_pad PLACES without the kit (6 -> 5, block in the world). The auto-place loop and the break-after-launch hook were not shown: I stood wedged in a tower cell and could not jump |
| Uma | BwKitUma | built; summon abilities report usable but no spirit became ready without the kit (ReadySummoned* stayed nil, stones untouched) - needs the kit |

### bw-91
| Kit | Feature key | Status |
|---|---|---|
| GingerbreadMan | BwKitGingerbread | PROVEN with the item, no kit: 12 s on = 10 pads placed under me, 10 launches, climbed 74 studs; off = 0 calls. Only 2 of the 10 pads were broken: each launch carries me out of reach before the pickaxe finishes. Cell choice fixed (first empty cell wholly below the feet with support under it). Nothing can be built within ~10 studs of the team spawn |
| Lucia, Metal, Cobalt, Grim, Necromancer, Miner, Warden, StarCollector, Zephyr, Hannah, Evelynn, Elder | BwKitLucia, BwKitMetal, BwKitCobalt, BwKitGrim, BwKitNecromancer, BwKitMiner, BwKitWarden, BwKitStar, BwKitZephyr, BwKitHannah, BwKitEvelynn, BwKitElder | built from CatVape's logic with its options, under "Collectors (need the kit)". All 12 load and idle with no error; every remote and module they use exists. NOT proven: their objects only exist while somebody plays the kit. Not built: the three "Sync to legit range" buttons (Metal, Grim, Evelynn, Elder) |

### bw-92
| Kit | Feature key | Status |
|---|---|---|
| Whim | BwKitWhim | built (cast on sword swing with hit report, read tomes, notify). RAW with /i mage_spellbook: 6 shots sent in 8 s, none accepted by the server, guardian 450 -> 450; off = 0 shots. Needs the kit. Tome reading unproven (no tomes without the kit) |
| Kaida | BwKitKaida | built (claw attack at range, auto summon, all 11 options). RAW with /i summoner_claw_1: 8 claw requests in 6 s from 40 studs (beyond the game's 32) = no damage, so the claw is NOT proven either way; summon started once but never entered casting = summon needs the kit; off = 0 requests. Retest the claw within 32 studs |

### bw-93
| Kit | Feature key | Status |
|---|---|---|
| Kaida (retest) | BwKitKaida | claw PROVEN with /i summoner_claw_1, no kit: 6 s on at 10-15 studs = 8 claw requests, Diamond Guardian 450 -> 268; off = 0 requests, health unchanged. Summon still needs the kit |
| Trap | BwKitTrap | built with all 13 options. Bed ring with inventory traps PROVEN without the kit: 8 s on = 8 traps placed in the ring round my bed (4 tesla + 4 spike used up), sword stayed in hand; off = 0. Trapper throws (snap / venom / explosive), Enemies mode and Auto detonate need the kit's trap stock: not proven |
| Abaddon | BwKitAbaddon | built (Hives, Range, Delay). RAW with /i scarab_spawner: ability reports usable, 3 uses in 4 s, no hive appeared. Needs the kit |

### bw-94
| Kit | Feature key | Status |
|---|---|---|
| Jade | BwKitJade | PROVEN with /i jade_hammer_1, no kit: on = 1 slam in two jumps (cooldown), I rose 10.2 studs instead of 5.3; off = 0 slams, 5.3 studs. The hammer does not need to be in the hand |
| VoidRegent | BwKitRegent | slam fires with /i void_axe, no kit (1 slam in two jumps, I ended 15 studs further along, jump height unchanged); off = 0. Counted as working, the dash distance was not measured separately. Auto clutch (void) not tested |
| Noelle | BwKitNoelle | built (targets are typed names instead of dropdowns). Loads and idles; slimes only exist with the kit: not proven |
| Cyber | BwKitCyber | built with all 6 options. A drone DOES launch without the kit (tagged Drone 0 -> 1, server answered true). The fetch loop is NOT proven: in a 100 s run the drone was gone, no second launch was made, 0 grabs. To investigate: console errors of the loop, drone lifetime, whether /i drone is used up |

### bw-95
| Kit | Feature key | Status |
|---|---|---|
| Cyber (retest) | BwKitCyber | drone part PROVEN with /i drone, no kit: launches, climbs, flew 524 studs, 7 grabs and 14 drop calls in 105 s, diamonds lying on the map went 4 -> 2. Delivery NOT working: nothing reached my pockets (emerald 23 -> 23, diamond 0 -> 0); the "collected" counter was wrong and now only counts what arrives. Last run's "no launch" was simply no drone item left (a drone lives about 100 s and uses the item) |
| Grove, Ragnar, Mushroom, Warrior, Krystal, Arachne, Yeti, Crocowolf, Martin, DragonSword, Freiya | BwKitGrove ... BwKitFreiya | built with one shared builder (`abilityKit`) and CatVape's options (plus an "also NPCs" toggle). All load without error and idle; Grove and Mushroom press their ability on their delay even without the kit (no effect). Need the kit: not proven. Ragnar (berserker) is owned: prove in a real match |
| Nyx, Hephaestus, Styx | BwKitNyx, BwKitHephaestus, BwKitStyx | built from CatVape's logic; load without error. Need the kit: not proven |
| Yuzi, Vanessa | BwKitYuzi, BwKitVanessa | built (dash always fully charged; triple shot without charge time); hooks go on and come off cleanly. Need the kit: not proven |

### bw-96
| Kit | Feature key | Status |
|---|---|---|
| ShielderUlt, Card, Nahila, SheepHerder, Elektra, Marrow, Falconer, Vulcan, Flora, VoidKnight, Xurot, Adetunde, Ramil, Agni | BwKitShielder, BwKitCard, BwKitNahila, BwKitSheep, BwKitElektra, BwKitMarrow, BwKitFalconer, BwKitVulcan, BwKitFlora, BwKitVoidKnight, BwKitXurot, BwKitAdetunde, BwKitRamil, BwKitAgni | built from CatVape's logic with its options (plus "also NPCs" toggles). All 14 on for 4 s: no errors; VoidKnight pressed consume-iron 20 times and Falconer recall twice without the kit (no effect: iron 200 -> 200). Need the kit: not proven. Adetunde's upgrade names are fixed (shield, speed, strength - read from the game); it spends frost crystals only |

### bw-97
| Kit | Feature key | Status |
|---|---|---|
| Silas, Taliyah, Sigrid, BountyHunter, Nazar, Cogsworth, Terra, Zola, Mimic, Lani, Farmer, Kaliyah | BwKitSilas, BwKitTaliyah, BwKitSigrid, BwKitBounty, BwKitNazar, BwKitCogsworth, BwKitTerra, BwKitZola, BwKitMimic, BwKitLani, BwKitFarmer, BwKitKaliyah | built from CatVape's logic with its options. All on for 4 s: no errors, only elk_summon pressed once (no effect). Need the kit: not proven. Lani's player pickers are typed names; Terra rewrites the kick direction on the caller's stack (debug.setstack exists here) but has never run; not built: Mimic and Kaliyah "Sync to legit range" buttons |
| Builder | BwKitBuilder | built. RAW with /i hammer: 83 fortify calls in 3 s, 0 blocks fortified. Needs the kit |

### bw-98
| Kit | Feature key | Status |
|---|---|---|
| Trixie, Drill, Zeno, Skoll | BwKitTrixie, BwKitDrill, BwKitZeno, BwKitSkoll | built from CatVape's logic with its options. All four on for 4 s: no errors, the three hooks (useAbility, setOnCooldown, wolf aim) go on and come off. Not proven. Still to raw-test: Zeno with /i wizard_staff at a guardian, Drill with /i drill |

### bw-99 (all 84 kits now have a handler)
| Kit | Feature key | Status |
|---|---|---|
| Caitlyn | BwKitCaitlyn | built with all 6 options (contract mode, minimum health, target mode, range, target priorities with CatVape's scoring, drop contract). Loads without error. Needs the kit and real players: not proven |
| Whisper | BwKitWhisper | built with all 12 options; the FOV ring is a ScreenGui ring instead of a Drawing circle (shows at 300 px for FOV 150), teammate is a typed name. Hook goes on and off cleanly. Needs the kit and a teammate: not proven |
| Zeno (raw) | BwKitZeno | with /i wizard_staff at a guardian 15 studs away: 0 casts in 6 s (the game does not let the staff cast without the kit). Needs the kit |
| Drill (raw) | BwKitDrill | /i drill cannot be placed as a block (no "Drill" appeared). Needs the kit |

### bw-100: Cyber delivery
The drone's throws were mostly not recognised (the thrown drop appears with speed 0 for the first frames): now a drop of the item the drone just let go of, appearing near it, counts too (6 of 14 recognised in 95 s, before 1 of 14). Delivery still does NOT work without the kit: 12 grabs, 14 drop calls, 6 drops carried to my feet, 0 items in my pockets (emerald 23 -> 23, diamond 0 -> 0). PickupItemDrop answers nil - the server does not accept the pick-up (it keeps its own position for the drop, or refuses without the kit; which of the two was not established). Stopped here.

### bw-101: the four things that were not built
| What | Status |
|---|---|
| "Sync to legit range" buttons (Metal, Grim, Evelynn, Elder, Mimic, Kaliyah) | built the way CatVape does it (the number after "maxActivationDistance" in the controller function's constants, else the same fallback). Read live: Metal 8, Grim 120, Evelynn 120; Elder / Mimic / Kaliyah have no such constant here so they use CatVape's fallbacks 10 / 25 / 14.4. Pressing the Elder button in the menu set the slider 3 -> 10 |
| Uma "Animation" | built (cast animation + sound after an accepted throw). Needs the kit to be seen |
| Player dropdowns (Noelle x4, Lani x2, Whisper) | built with the hub's dropdown, refilled when opened (teammates, or enemies for Lani's enemy); rows present in the menu. With no other players the list is just "None" |
| Whisper FOV circle | now a Drawing circle like CatVape's (overlay only where Drawing is missing): reports "drawing", shown |
