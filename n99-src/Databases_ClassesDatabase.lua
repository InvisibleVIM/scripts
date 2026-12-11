-- Decompiled with Potassium's decompiler.

return {
    ClassList = {
        Camper = {
            Description = "campa",
            Price = 10,
            Owned = false,
            Icon = "rbxassetid://78364585181925",
            Stars = 1,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                Flashlight = 1,
                Stew = 1
            },
            StarterItems = { {
                    Flashlight = 1
                }, {
                    Flashlight = 1
                }, {
                    Flashlight = 1,
                    Stew = 1
                } },
            Perks = { { "<b>10%</b> reduced <b><u>hunger drain</u></b>" }, { " <b><u>Increased visibility</u></b> at night" }, { "Spawn with a <b><u>Stew</u></b>" } },
            LevelUp = {
                Level2 = {
                    FoodCooked = 75,
                    LogsBurned = 200
                },
                Level3 = {
                    FoodCooked = 150,
                    LogsBurned = 350
                }
            }
        },
        ["Escape Artist"] = {
            Description = "escape artist",
            Price = 10,
            Owned = false,
            Icon = "rbxassetid://119430245567122",
            Stars = 1,
            UpdateRequired = 50,
            CanBeTalent = false,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {},
            StarterItems = { {}, {}, {} },
            Perks = { { "Reduced <b><u>hunger drain</u></b> penalty from sprinting" }, { "Enemies chasing you are <b><u>slightly slower</u></b>" }, { "Enemies need to be <b><u>slightly closer</u></b> to see you" } },
            LevelUp = {
                Level2 = {
                    EnemiesEscaped = 20
                },
                Level3 = {
                    EnemiesEscaped = 50
                }
            }
        },
        Scavenger = {
            Description = "campa",
            Price = 25,
            Owned = false,
            Icon = "rbxassetid://73363116997639",
            Stars = 2,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {},
            StarterItems = { {}, {}, {} },
            Perks = { { "<b>2</b> sack space" }, { "Open chests <b><u>20%</u></b> faster" }, { "Chance to get <b><u>scrap</u></b> as a <b><u>bonus drop</u></b> from chests" } },
            LevelUp = {
                Level2 = {
                    ScrapScrap = 450,
                    TravelStuds = 2500
                },
                Level3 = {
                    ScrapScrap = 1000,
                    TravelStuds = 10000
                }
            }
        },
        ["Base Defender"] = {
            Description = "base defender",
            Price = 40,
            Owned = false,
            Icon = "rbxassetid://94769153922188",
            Stars = 2,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                ["Defense Blueprint"] = 2
            },
            StarterItems = { {
                    ["Defense Blueprint"] = 2
                }, {
                    ["Defense Blueprint"] = 2
                }, {
                    ["Defense Blueprint"] = 2
                } },
            Perks = { { "Spawns with <b><u>2 defense blueprints</u></b>" }, { "Defenses can be <b><u>upgraded</u></b>" }, { "Defenses you place deal <b><u>higher damage</u></b>" } },
            LevelUp = {
                Level2 = {
                    BuildDefense = 60,
                    DefenseKills = 80
                },
                Level3 = {
                    BuildDefense = 150,
                    DefenseKills = 200
                }
            }
        },
        Cook = {
            Description = "campa",
            Price = 40,
            Owned = false,
            Icon = "rbxassetid://79711709548842",
            Stars = 2,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                Seasoning = 1
            },
            StarterItems = { {
                    Seasoning = 1
                }, {
                    Seasoning = 1
                }, {
                    Seasoning = 1
                } },
            Perks = { { "<b><u>Seasoned</u></b> food restores more hunger" }, { "<b><u>Crockpot</u></b> cooks <b>20%</b> faster" }, { "<b>25%</b> chance to make <b><u>Hearty Stew</u></b>" } },
            LevelUp = {
                Level2 = {
                    CookMeat = 200,
                    CookStew = 50
                },
                Level3 = {
                    CookMeat = 400,
                    CookStew = 200
                }
            }
        },
        Hunter = {
            Description = "hunta",
            Price = 40,
            Owned = false,
            Icon = "rbxassetid://74370257772495",
            Stars = 2,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                ["Bear Trap"] = 2
            },
            StarterItems = { {
                    ["Bear Trap"] = 2
                }, {
                    ["Bear Trap"] = 2
                }, {
                    ["Bear Trap"] = 2
                } },
            Perks = { { "Increased <b><u>meat</u></b> droprate" }, { "Slightly higher <b><u>pelt</u></b> droprate" }, { "The pelt trader will offer an <b><u>extra wolf pelt</u></b> trade" } },
            LevelUp = {
                Level2 = {
                    WolfKills = 120,
                    BunnyKills = 120
                },
                Level3 = {
                    WolfKills = 250,
                    AlphaWolfKills = 120
                }
            }
        },
        Medic = {
            Description = "bandages can revive other players and heal yourself",
            Price = 40,
            Owned = false,
            Icon = "rbxassetid://97386835202419",
            Stars = 2,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                Bandage = 2
            },
            StarterItems = { {
                    Bandage = 2
                }, {
                    Bandage = 2
                }, {
                    Bandage = 1,
                    Medkit = 1
                } },
            Perks = { { "<b>x5</b> Faster revives" }, { "<b><u>Improved revive</u></b> on others, restores more health and hunger" }, { "One of your bandages upgrades to a <b><u>Medkit</u></b>" } },
            LevelUp = {
                Level2 = {
                    RevivePlayers = 25,
                    FindMeds = 30
                },
                Level3 = {
                    RevivePlayers = 40,
                    FindMeds = 50
                }
            }
        },
        Support = {
            Description = "support",
            Price = 45,
            Owned = false,
            Icon = "rbxassetid://108936944866324",
            Stars = 2,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                Bandage = 1
            },
            StarterItems = { {
                    Bandage = 1
                }, {
                    Bandage = 1
                }, {
                    Bandage = 1
                } },
            Perks = { { "<b><u>Bond</u></b> with another player at the start of the game", "<b><u>Absorb some damage</u></b> for player", "Deal <b><u>more damage</u></b> when closer together" }, { "Your support <b><u>eats for both of you</u></b> <b>80/20</b>" }, { "You can see the beam to your player at <b><u>any distance</u></b>" } },
            LevelUp = {
                Level2 = {
                    SupportDamageAbsorbed = 500,
                    SupportBonusDamageDealt = 200
                },
                Level3 = {
                    SupportDamageAbsorbed = 1500,
                    SupportBonusDamageDealt = 500
                }
            }
        },
        Brute = {
            Description = "brute",
            Price = 50,
            Owned = false,
            Icon = "rbxassetid://104629344624782",
            Stars = 2,
            CanBeTalent = false,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                ["Brute Shield"] = 1
            },
            StarterItems = { {
                    ["Brute Shield"] = 1
                }, {
                    ["Brute Shield"] = 1
                }, {
                    ["Brute Obsidiron Shield"] = 1
                } },
            Perks = { { "Spawns with a <b><u>damage reducing shield</u></b>", "Shield can <b><u>taunt</u></b> enemies" }, { "Enemies deal <b><u>reduced damage</u></b> for a few seconds after being taunted" }, { "Shield becomes an <b><u>obsidiron shield</u></b>, can now charge and create shockwaves" } },
            LevelUp = {
                Level2 = {
                    Taunts = 100,
                    DamageBlocked = 800
                },
                Level3 = {
                    Taunts = 250,
                    DamageBlocked = 2000
                }
            }
        },
        Fisherman = {
            Description = "fisherman",
            Price = 50,
            Owned = false,
            Icon = "rbxassetid://112998730830796",
            Stars = 2,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                ["Fishing Rod"] = 1
            },
            StarterItems = { {
                    ["Fishing Rod"] = 1
                }, {
                    ["Fishing Rod"] = 1
                }, {
                    ["Fishing Rod"] = 1
                } },
            Perks = { { "Your fishing rods <b><u>level up faster</u></b>" }, { "Fishing rod casts are <b><u>instant and further</u></b>" }, { "Fish hook on to your fishing rod <b><u>faster</u></b>" } },
            LevelUp = {
                Level2 = {
                    CatchFish = 350,
                    CatchSharks = 5
                },
                Level3 = {
                    CatchFish = 500,
                    CatchSharks = 15
                }
            }
        },
        Gambler = {
            Description = "gamba",
            Price = 55,
            Owned = false,
            Icon = "rbxassetid://109100215748502",
            Stars = 3,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            UpdateRequired = 10,
            Tools = {
                ["Random Item"] = 1
            },
            StarterItems = { {
                    ["Random Item"] = 1
                }, {
                    ["Random Item"] = 1
                }, {
                    ["Random Item"] = 1
                } },
            Perks = { { "<b>50/50</b> chance of <b><u>upgrading/downgrading</u></b> standard chests on opening it" }, { "<b>60/40</b> chance of <b><u>upgrading/downgrading</u></b> standard chests on opening it" }, { "<b>10%</b> chance chests also drops <b><u>coins</u></b>" } },
            LevelUp = {
                Level2 = {
                    ChestOpened = 70
                },
                Level3 = {
                    ChestOpened = 150,
                    RubyChestOpened = 10
                }
            }
        },
        Lumberjack = {
            Description = "cudda",
            Price = 70,
            Owned = false,
            Icon = "rbxassetid://78403700557380",
            Stars = 3,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                ["Good Axe"] = 1
            },
            StarterItems = { {
                    ["Good Axe"] = 1
                }, {
                    ["Good Axe"] = 1
                }, {
                    ["Good Axe"] = 1
                } },
            Perks = { { "<b>20%</b> chance to get <b><u>1 bonus log</u></b> from trees" }, { "<b>25%</b> chance for a <b><u>double sapling</u></b> drop" }, { "<b>20%</b> chance to get <b><u>1 or 2 bonus logs</u></b> from trees" } },
            LevelUp = {
                Level2 = {
                    CutTree = 200,
                    PlantSapling = 70
                },
                Level3 = {
                    CutTree = 500,
                    PlantSapling = 200
                }
            }
        },
        Ranger = {
            Description = "flashlight helps you see at night and scares the deer. revolver is an early game ranged weapon",
            Price = 70,
            Owned = false,
            Icon = "rbxassetid://135633157563830",
            Stars = 3,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                Flashlight = 1,
                Revolver = 1
            },
            StarterItems = { {
                    Flashlight = 1,
                    Revolver = 1,
                    ["Revolver Ammo"] = 18
                }, {
                    Flashlight = 1,
                    Revolver = 1,
                    ["Revolver Ammo"] = 18
                }, {
                    Flashlight = 1,
                    Revolver = 1,
                    ["Revolver Ammo"] = 30
                } },
            Perks = { { "Spawn with <b>18</b> ammo" }, { "<b>10%</b> chance to <b><u>refund ammo</u></b> on shot" }, { "Spawn with <b>30</b> ammo" } },
            LevelUp = {
                Level2 = {
                    EnemyKills = 80,
                    KidRescues = 10
                },
                Level3 = {
                    EnemyKills = 200,
                    KidRescues = 35
                }
            }
        },
        Zookeeper = {
            Description = "zookeeper",
            Price = 70,
            Owned = false,
            Icon = "rbxassetid://116863464551826",
            Stars = 3,
            CanBeTalent = false,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                ["Old Taming Flute"] = 1
            },
            StarterItems = { {
                    ["Old Taming Flute"] = 1
                }, {
                    ["Old Taming Flute"] = 1
                }, {
                    ["Old Taming Flute"] = 1
                } },
            Perks = { { "Your taming flute <b><u>levels faster</u></b>", "You can have <b><u>3 tamed animals</u></b> regardless of flute level" }, { "Feeding tamed animals will restore <b><u>more of their health</u></b>" }, { "You require <b><u>1 less step</u></b> to tame an animal" } },
            LevelUp = {
                Level2 = {
                    PetsTamed = 30
                },
                Level3 = {
                    PetsTamed = 60
                }
            }
        },
        Explorer = {
            Description = "explorer",
            Price = 80,
            Owned = false,
            Icon = "rbxassetid://139044997138129",
            Stars = 3,
            CanBeTalent = false,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                Map = 1,
                Compass = 1
            },
            StarterItems = { {
                    Map = 1,
                    Compass = 1
                }, {
                    Map = 1,
                    Compass = 1
                }, {
                    Map = 1,
                    Compass = 1
                } },
            Perks = { { "Gain a <b><u>speed boost</u></b> after clearing fog", "Larger <b><u>map view radius</u></b>", "<b>2</b> sack space" }, { "<b><u>Hunger drain</u></b> reduced the more time you spend away from the fire" }, { "See <b><u>chests through walls</u></b> when near, open chests faster" } },
            LevelUp = {
                Level2 = {
                    TravelStuds = 2500,
                    ChestOpened = 80
                },
                Level3 = {
                    TravelStuds = 10000,
                    ChestOpened = 200
                }
            }
        },
        Farmer = {
            Description = "farmer",
            Price = 80,
            Owned = false,
            Icon = "rbxassetid://124568166703850",
            Stars = 3,
            CanBeTalent = true,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                ["Watering Can"] = 1
            },
            StarterItems = { {
                    ["Watering Can"] = 1
                }, {
                    ["Watering Can"] = 1
                }, {
                    ["Watering Can"] = 1
                } },
            Perks = { { "Use the watering can to get <b><u>rarer crops</u></b> from farm plots" }, { "Some saplings you plant will grow into <b><u>apple trees</u></b>" }, { "Farm plots you water are guaranteed to grow <b><u>1 pumpkin</u></b>" } },
            LevelUp = {
                Level2 = {
                    WaterFarmPlots = 40,
                    PickCrops = 200
                },
                Level3 = {
                    WaterFarmPlots = 80,
                    PickCrops = 500
                }
            }
        },
        Alien = {
            Description = "alien",
            Price = 100,
            Owned = false,
            Icon = "rbxassetid://95656352227404",
            Stars = 3,
            CanBeTalent = true,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                Raygun = 1
            },
            StarterItems = { {
                    Raygun = 1
                }, {
                    Raygun = 1
                }, {
                    Raygun = 1
                } },
            Perks = { { "<b><u>Excellent visiblity</u></b> at night", "- Sprint <b>slower</b> when alien tech is overheating" }, { "Alien tech <b><u>recharges faster</u></b>" }, { "<b><u>Sprint faster</u></b> when alien tech is at full charge" } },
            LevelUp = {
                Level2 = {
                    AlienTechKills = 150
                },
                Level3 = {
                    AlienTechKills = 300
                }
            }
        },
        Berserker = {
            Description = "berserker",
            Price = 100,
            Owned = false,
            Icon = "rbxassetid://109047281598240",
            Stars = 3,
            CanBeTalent = true,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                Medkit = 1
            },
            StarterItems = { {
                    Medkit = 1
                }, {
                    Medkit = 1
                }, {
                    Medkit = 1
                } },
            Perks = { { "After first death, <b><u>auto-revive</u></b> with low HP and hunger" }, { "On reviving receive a <b><u>strength boost</u></b> for a short duration" }, { "Deal <b><u>higher damage</u></b> as your HP gets lower" } },
            LevelUp = {
                Level2 = {
                    EnemyKillsWhileLow = 50
                },
                Level3 = {
                    EnemyKillsWhileLow = 150
                }
            }
        },
        Brawler = {
            Description = "brawla",
            Price = 100,
            Owned = false,
            Icon = "rbxassetid://138290785520683",
            Stars = 3,
            CanBeTalent = true,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                ["Leather Body"] = 1
            },
            StarterItems = { {
                    ["Leather Body"] = 1
                }, {
                    ["Leather Body"] = 1
                }, {
                    ["Leather Body"] = 1
                } },
            Perks = { { "<b>Can\'t</b> use ranged weapons, <b>+40% HP</b>", "<b>30%</b> damage with <b><u>melee weapons</u></b>" }, { "<b><u>+10% health regeneration</u></b>", "<b><u>Regen sooner</u></b> after taking damage" }, { "<b>5%</b> chance to <b><u>block incoming damage</u></b>" } },
            LevelUp = {
                Level2 = {
                    MeleeHit = 350,
                    TakeMeleeHit = 200
                },
                Level3 = {
                    MeleeHit = 600,
                    Regenerate = 5000
                }
            }
        },
        Grenadier = {
            Description = "grenadier",
            Price = 100,
            Owned = false,
            Icon = "rbxassetid://77459882832555",
            Stars = 3,
            UpdateRequired = 33,
            CanBeTalent = false,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                ["Impact Grenade"] = 10,
                Dynamite = 1
            },
            StarterItems = { {
                    ["Impact Grenade"] = 10,
                    Dynamite = 1
                }, {
                    ["Impact Grenade"] = 10,
                    Dynamite = 1
                }, {
                    ["Impact Grenade"] = 10,
                    Dynamite = 1
                } },
            Perks = { { "Get <b><u>impact grenades</u></b> from killing cultists and opening chests" }, { "When you die, you <b><u>drop a grenade</u></b> that explodes on the spot" }, { "Chance to gain <b><u>explosive rounds</u></b> when consuming ammo boxes" } },
            LevelUp = {
                Level2 = {
                    ExplosiveKills = 50
                },
                Level3 = {
                    ExplosiveKills = 150
                }
            }
        },
        Snowman = {
            Description = "snowman",
            Price = 100,
            Owned = false,
            Icon = "rbxassetid://114777657691740",
            Stars = 3,
            UpdateRequired = 26,
            CanBeTalent = true,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                ["Snowball Cannon"] = 1,
                Beanie = 1
            },
            StarterItems = { {
                    ["Snowball Cannon"] = 1,
                    Beanie = 1
                }, {
                    ["Snowball Cannon"] = 1,
                    Beanie = 1
                }, {
                    ["Snowball Cannon"] = 1,
                    Beanie = 1
                } },
            Perks = { { "Spawn with <b><u>Snowball Cannon</u></b> and <b><u>Beanie</u></b>" }, { "Hitting a target with <b>6</b> snowballs <b><u>slows it</u></b>" }, { "Snowball Cannon <b><u>reloads faster</u></b>" } },
            LevelUp = {
                Level2 = {
                    HitSnowball = 500
                },
                Level3 = {
                    HitSnowball = 1000
                }
            }
        },
        Undead = {
            Description = "undead",
            Price = 100,
            Owned = false,
            Icon = "rbxassetid://114323118639737",
            Stars = 3,
            UpdateRequired = 16,
            CanBeTalent = false,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                Bandage = 1
            },
            StarterItems = { {
                    Bandage = 1
                }, {
                    Bandage = 1
                }, {
                    Bandage = 1
                } },
            Perks = { { "Gain a <b><u>permanent bonus</u></b> every time you are revived" }, { "You can be <b><u>revived instantly</u></b>" }, { "You can <b><u>move for 8 seconds</u></b> after death" } },
            LevelUp = {
                Level2 = {
                    Revived = 30
                },
                Level3 = {
                    Revived = 60
                }
            }
        },
        Chef = {
            Description = "chef",
            Price = 150,
            Owned = false,
            Icon = "rbxassetid://118292402738527",
            Stars = 4,
            CanBeTalent = true,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                ["Recipe Book"] = 1,
                ["Chefs Station Blueprint"] = 1
            },
            StarterItems = { {
                    ["Recipe Book"] = 1,
                    ["Chefs Station Blueprint"] = 1
                }, {
                    ["Recipe Book"] = 1,
                    ["Chefs Station Blueprint"] = 1
                }, {
                    ["Recipe Book"] = 1,
                    ["Chefs Station Blueprint"] = 1
                } },
            Perks = { { "Can cook new <b><u>unique recipes</u></b> that give players huge bonuses", "All cooked items are <b><u>seasoned</u></b>" }, { "Unlock a <b><u>new recipe</u></b>" }, { "Unlock a <b><u>new recipe</u></b>" } },
            LevelUp = {
                Level2 = {
                    FoodCooked = 200,
                    CookSpecialDish = 50
                },
                Level3 = {
                    FoodCooked = 400,
                    CookSpecialDish = 100
                }
            }
        },
        Feaster = {
            Description = "feaster",
            Price = 150,
            Owned = false,
            Icon = "rbxassetid://91065322608139",
            Stars = 3,
            UpdateRequired = 33,
            CanBeTalent = false,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                Stew = 5
            },
            StarterItems = { {
                    Stew = 5
                }, {
                    Stew = 5
                }, {
                    Stew = 5
                } },
            Perks = { { "Gain <b><u>2 Max HP</u></b> per unique cooked food eaten", "You can <b><u>overeat</u></b> to deal more melee damage and sprint faster" }, { "Eating prepared dishes <b><u>restores some HP</u></b>" }, { "When you overeat you also gain some <b><u>armour</u></b>" } },
            LevelUp = {
                Level2 = {
                    EatStew = 50,
                    TimeOverfed = 1000
                },
                Level3 = {
                    EatStew = 150,
                    TimeOverfed = 3000
                }
            }
        },
        Blacksmith = {
            Description = "blacksmith",
            Price = 200,
            Owned = false,
            Icon = "rbxassetid://99166988801158",
            Stars = 4,
            CanBeTalent = true,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                Hammer = 1
            },
            StarterItems = { {
                    Hammer = 1
                }, {
                    Hammer = 1
                }, {
                    Hammer = 1
                } },
            Perks = { { "Craft items from the <b><u>next crafting bench tier</u></b> (up to tier 4)" }, { "<b>2</b> random crafting bench recipes will have <b><u>discounts</u></b>" }, { "Chance to get <b><u>extra scrap</u></b> from items you put in the grinder" } },
            LevelUp = {
                Level2 = {
                    BuildStructures = 80,
                    UpgradeCraftingBench = 20
                },
                Level3 = {
                    BuildStructures = 250,
                    UpgradeCraftingBench = 40
                }
            }
        },
        ["Fire Bandit"] = {
            Description = "fire bandit",
            Price = 200,
            Owned = false,
            Icon = "rbxassetid://91152044314677",
            Stars = 4,
            CanBeTalent = true,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                ["Infernal Crossbow"] = 1
            },
            StarterItems = { {
                    ["Infernal Crossbow"] = 1,
                    Wildfire = 1
                }, {
                    ["Infernal Crossbow"] = 1,
                    Wildfire = 1
                }, {
                    ["Infernal Crossbow"] = 1,
                    Wildfire = 1
                } },
            Perks = { { "Spawn with an <b><u>Infernal Crossbow</u></b>, and a <b><u>Wildfire</u></b> potion" }, { "Your other tools have a chance to <b><u>set enemies on fire</u></b>" }, { "<b>10%</b> chance to get <b><u>wildfire</u></b> as a bonus drop from chests" } },
            LevelUp = {
                Level2 = {
                    EnemyKillsWithFire = 100,
                    SetEnemiesOnFire = 200
                },
                Level3 = {
                    EnemyKillsWithFire = 250,
                    SetEnemiesOnFire = 500
                }
            }
        },
        Nightcrawler = {
            Description = "nightcrawler",
            Price = 200,
            Owned = false,
            Icon = "rbxassetid://71051789082352",
            Stars = 3,
            UpdateRequired = 33,
            CanBeTalent = false,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                ["Shadow Dagger"] = 1
            },
            StarterItems = { {
                    ["Shadow Dagger"] = 1
                }, {
                    ["Shadow Dagger"] = 1
                }, {
                    ["Shadow Dagger"] = 1
                } },
            Perks = { { "Gain speed, night vision and damage bonuses <b><u>in darkness</u></b>" }, { "<b><u>Detection radius</u></b> of enemies is reduced at night" }, { "The <b><u>Deer</u></b> is less likely to spawn on you" } },
            LevelUp = {
                Level2 = {
                    EnemiesDefeatedInDark = 50
                },
                Level3 = {
                    EnemiesDefeatedInDark = 150
                }
            }
        },
        ["Poison Master"] = {
            Description = "poison master",
            Price = 200,
            Owned = false,
            Icon = "rbxassetid://111775851263448",
            Stars = 4,
            CanBeTalent = true,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                Blowpipe = 1,
                ["Poison Armour"] = 1
            },
            StarterItems = { {
                    Blowpipe = 1,
                    ["Poison Armour"] = 1
                }, {
                    Blowpipe = 1,
                    ["Poison Armour"] = 1
                }, {
                    Blowpipe = 1,
                    ["Poison Armour"] = 1
                } },
            Perks = { { "Your <b><u>poison effects</u></b> are stronger" }, { "<b>25%</b> chance for enemies to <b><u>spread their poison</u></b> on death" }, { "Attacks deal <b><u>increased damage</u></b> to enemies afflicted with poison" } },
            LevelUp = {
                Level2 = {
                    EnemyKillsWithPoison = 100
                },
                Level3 = {
                    EnemyKillsWithPoison = 250
                }
            }
        },
        Beastmaster = {
            Description = "beastmaster",
            Price = 400,
            Owned = false,
            Icon = "rbxassetid://139626406235180",
            Stars = 4,
            UpdateRequired = 16,
            CanBeTalent = false,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                ["Good Taming Flute"] = 1
            },
            StarterItems = { {
                    ["Good Taming Flute"] = 1
                }, {
                    ["Good Taming Flute"] = 1
                }, {
                    ["Good Taming Flute"] = 1
                } },
            Perks = { { "You can <b><u>summon tamed wolves</u></b> with 3 steak", "You spawn with <b>3</b> steak in your sack", "You can have up to <b>5</b> pets" }, { "Your wolves <b><u>run much faster</u></b> when attacking" }, { "The first wolf you summon will be an <b><u>alpha wolf</u></b>" } },
            LevelUp = {
                Level2 = {
                    WolvesSummoned = 50,
                    PetDamageDealt = 5000
                },
                Level3 = {
                    WolvesSummoned = 100,
                    PetDamageDealt = 15000
                }
            }
        },
        Elemental = {
            Description = "elemental",
            Price = 400,
            Owned = false,
            Icon = "rbxassetid://108305009434511",
            Stars = 4,
            UpdateRequired = 50,
            CanBeTalent = false,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                Helmet = 1
            },
            StarterItems = { {
                    Helmet = 1
                }, {
                    Helmet = 1
                }, {
                    Helmet = 1
                } },
            Perks = { { "Spawn with the <b><u>helmet</u></b> from the biome chosen" }, { "Chance to apply <b><u>biome effect</u></b> when attacking an enemy. Increased when in a biome" }, { "<b><u>Sprint faster</u></b> when in biomes", "Better <b><u>night vision</u></b> when in biomes" } },
            LevelUp = {
                Level2 = {
                    OpenBiomeChest = 20,
                    KillsInBiome = 80
                },
                Level3 = {
                    OpenBiomeChest = 50,
                    KillsInBiome = 200
                }
            }
        },
        Assassin = {
            Description = "assassin",
            Price = 500,
            Owned = false,
            Icon = "rbxassetid://73936653507715",
            Stars = 5,
            CanBeTalent = true,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                Katana = 1,
                ["Throwing Knives"] = 120
            },
            StarterItems = { {
                    Katana = 1,
                    ["Throwing Knives"] = 120
                }, {
                    Katana = 1,
                    ["Throwing Knives"] = 120
                }, {
                    Katana = 1,
                    ["Throwing Knives"] = 120
                } },
            Perks = { { "<b>10%</b> sprint speed, <b>- 15% HP</b>\n <b>+ 5%</b> chance for <b><u>Throwing Knives</u></b> to spawn in chests" }, { "First hit on an enemy has a chance to <b><u>critically strike</u></b>" }, { "<b>10%</b> chance for <b><u>Throwing Knives</u></b> to spawn in chests" } },
            LevelUp = {
                Level2 = {
                    TravelStuds = 2500,
                    PerfectKills = 100
                },
                Level3 = {
                    TravelStuds = 10000,
                    PerfectKills = 250
                }
            }
        },
        ["Alien Scientist"] = {
            Description = "alien scientist",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://124665778700859",
            Stars = 5,
            UpdateRequired = 45,
            CanBeTalent = false,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                ["Alien Shotgun"] = 1,
                ["Dissolve Ray"] = 1,
                Raygun = 1
            },
            StarterItems = { {
                    ["Alien Shotgun"] = 1,
                    ["Dissolve Ray"] = 1,
                    Raygun = 1
                }, {
                    ["Alien Shotgun"] = 1,
                    ["Dissolve Ray"] = 1,
                    Raygun = 1
                }, {
                    ["Alien Shotgun"] = 1,
                    ["Dissolve Ray"] = 1,
                    Raygun = 1
                } },
            Perks = { { "Get enemies under <b>10%</b> HP to <b><u>dissolve</u></b> them into essence", "Gain <b><u>essence</u></b> to increase your alien energy regen speed", "<b>+4</b> Sack Space" }, { "Dissolving threshold increased to <b>15%</b>", "<b><u>Meat? Sandwiches</u></b> have a chance to drop on dissolve" }, { "Essence also gives <b><u>sprint speed</u></b>" } },
            LevelUp = {
                Level2 = {
                    Dissolves = 50
                },
                Level3 = {
                    Dissolves = 150
                }
            }
        },
        ["Big Game Hunter"] = {
            Description = "big game hunter",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://91413250418436",
            Stars = 5,
            CanBeTalent = true,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                Rifle = 1,
                ["Rifle Ammo"] = 12
            },
            StarterItems = { {
                    Rifle = 1,
                    ["Rifle Ammo"] = 12
                }, {
                    Rifle = 1,
                    ["Rifle Ammo"] = 12
                }, {
                    Rifle = 1,
                    ["Rifle Ammo"] = 12
                } },
            Perks = { { "Can consume <b><u>animal pelts</u></b> to gain permanent bonuses" }, { "higher <b><u>pelt</u></b> drop rate" }, { "You can infinitely consume <b><u>mammoth tusks</u></b> to permanently gain health" } },
            LevelUp = {
                Level2 = {
                    ConsumePelt = 50,
                    WolfKills = 70
                },
                Level3 = {
                    ConsumePelt = 100,
                    WolfKills = 150
                }
            }
        },
        Bunny = {
            Description = "bunny",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://128374373058367",
            Stars = 2,
            HiddenFromShop = true,
            EventClass = true,
            CanBeTalent = false,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                ["Carrot Dart"] = 40
            },
            StarterItems = { {
                    ["Carrot Dart"] = 40
                }, {
                    ["Carrot Dart"] = 40
                }, {
                    ["Carrot Dart"] = 40
                } },
            Perks = { { "Gain night vision, jump height and speed for <b><u>eating carrots</u></b>", "- You <b>can\'t</b> eat meat" }, { "Spawn <b><u>giant carrots</u></b> around the map when you join a game" }, { "Chance to get a <b><u>carrot dart</u></b> when you eat a carrot" } },
            LevelUp = {
                Level2 = {
                    EatCarrots = 200
                },
                Level3 = {
                    EatCarrots = 400
                }
            }
        },
        Cyborg = {
            Description = "cyborg",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://125715545693683",
            Stars = 5,
            CanBeTalent = true,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                ["Laser Cannon"] = 1,
                ["Alien Armour"] = 1
            },
            StarterItems = { {
                    ["Laser Cannon"] = 1,
                    ["Alien Armour"] = 1
                }, {
                    ["Laser Cannon"] = 1,
                    ["Alien Armour"] = 1
                }, {
                    ["Laser Cannon"] = 1,
                    ["Alien Armour"] = 1
                } },
            Perks = { { "- If alien tech <b>overheats</b> you take damage and your armour is temporarily lowered", "<b><u>Excellent visiblity</u></b> at night" }, { "Alien tech deals <b><u>increased damage</u></b>" }, { "Kills restore some <b><u>alien tech energy</u></b>" } },
            LevelUp = {
                Level2 = {
                    AlienTechKills = 200,
                    MultiDamageShots = 50
                },
                Level3 = {
                    AlienTechKills = 350,
                    MultiDamageShots = 100
                }
            }
        },
        ["Gifting Elf"] = {
            Description = "elf",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://78129139676277",
            Stars = 2,
            HiddenFromShop = true,
            EventClass = true,
            CanBeTalent = false,
            TalentUnlockPrice = 25,
            TalentRollPrice = 25,
            Tools = {
                ["Christmas Present"] = 1
            },
            StarterItems = { {
                    ["Christmas Present"] = 1
                }, {
                    ["Christmas Present"] = 1
                }, {
                    ["Christmas Present"] = 1
                } },
            Perks = { { "Get a <b><u>small present blueprint</u></b> every <b>3</b> minutes. This can be given to your teammates" }, { "Spawn with a <b><u>present</u></b> instantly" }, { "After day <b>20</b> you will spawn a <b><u>gold present</u></b>" } },
            LevelUp = {
                Level2 = {
                    GivePresent = 40
                },
                Level3 = {
                    GivePresent = 90
                }
            }
        },
        Gunslinger = {
            Description = "gunslinger",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://137580484886711",
            Stars = 5,
            UpdateRequired = 33,
            CanBeTalent = false,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                ["Trusty Revolver"] = 1,
                ["Revolver Ammo"] = 30
            },
            StarterItems = { {
                    ["Trusty Revolver"] = 1,
                    ["Revolver Ammo"] = 60
                }, {
                    ["Trusty Revolver"] = 1,
                    ["Revolver Ammo"] = 60
                }, {
                    ["Trusty Revolver"] = 1,
                    ["Revolver Ammo"] = 60
                } },
            Perks = { { "Spawn with your <b><u>favourite revolver</u></b>", "Kill enemies with your revolver to <b><u>upgrade it</u></b>" }, { "Chance to get <b><u>ammo</u></b> as a bonus drop from chests" }, { "Your revolver <b><u>starts with two upgrades</u></b>" } },
            LevelUp = {
                Level2 = {
                    TrustyRevolverKills = 250
                },
                Level3 = {
                    TrustyRevolverKills = 500
                }
            }
        },
        Necromancer = {
            Description = "necromancer",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://129533692817553",
            Stars = 5,
            UpdateRequired = 16,
            CanBeTalent = false,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                ["Cultist Staff"] = 1
            },
            StarterItems = { {
                    ["Cultist Staff"] = 1
                }, {
                    ["Cultist Staff"] = 1
                }, {
                    ["Cultist Staff"] = 1
                } },
            Perks = { { "You collect <b><u>souls</u></b> from dead cultists", "Use your staff to consume souls and <b><u>resurrect cultists</u></b>", "You can have up to <b>6</b> summons" }, { "Resurrected cultists deal <b><u>greater damage</u></b>" }, { "You get better <b><u>night vision</u></b> the more cultists you have" } },
            LevelUp = {
                Level2 = {
                    CultistsResurrected = 100,
                    PetDamageDealt = 5000
                },
                Level3 = {
                    CultistsResurrected = 200,
                    PetDamageDealt = 5000
                }
            }
        },
        Pyromaniac = {
            Description = "pyromaniac",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://137652128127625",
            Stars = 5,
            CanBeTalent = true,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                Flamethrower = 1
            },
            StarterItems = { {
                    Flamethrower = 1
                }, {
                    Flamethrower = 1
                }, {
                    Flamethrower = 1
                } },
            Perks = { { "Reload your flamethrower with <b><u>fuel canisters and oil barrels</u></b>. Food is <b><u>auto-cooked</u></b> on drop if Flamethrower used" }, { "Fuel canisters and oil barrels restore <b><u>even more fuel</u></b>" }, { "You <b><u>move faster</u></b> for every burning enemy" } },
            LevelUp = {
                Level2 = {
                    EnemyKillsWithFire = 150
                },
                Level3 = {
                    EnemyKillsWithFire = 400
                }
            }
        },
        Vampire = {
            Description = "vampire",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://109915021150789",
            Stars = 5,
            UpdateRequired = 19,
            CanBeTalent = false,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                ["Vampire Cloak"] = 1,
                ["Vampire Scythe"] = 1
            },
            StarterItems = { {
                    ["Vampire Cloak"] = 1,
                    ["Vampire Scythe"] = 1
                }, {
                    ["Vampire Cloak"] = 1,
                    ["Vampire Scythe"] = 1
                }, {
                    ["Vampire Cloak"] = 1,
                    ["Vampire Scythe"] = 1
                } },
            Perks = { { "Gain <b><u>lifesteal</u></b> energy when attacking with any melee weapon", "<b><u>Run faster</u></b> at night" }, { "<b><u>Better vision</u></b> at night" }, { "<b><u>Increased healing</u></b> from lifesteal" } },
            LevelUp = {
                Level2 = {
                    LifestealHealing = 450,
                    DealDamage = 5000
                },
                Level3 = {
                    LifestealHealing = 1000,
                    DealDamage = 15000
                }
            }
        },
        Woodsman = {
            Description = "woodsman",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://125904729484028",
            Stars = 5,
            UpdateRequired = 50,
            CanBeTalent = false,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                ["Woodsman\'s Axe"] = 1
            },
            StarterItems = { {
                    ["Woodsman\'s Axe"] = 1
                }, {
                    ["Woodsman\'s Axe"] = 1
                }, {
                    ["Woodsman\'s Axe"] = 1
                } },
            Perks = { { "Cut trees to <b><u>level up</u></b> the Woodsman\'s axe", "Deal <b><u>more damage</u></b> to trees and enemies as you level", "- You <b>can\'t</b> pick up axes" }, { "<b><u>Logs</u></b> don\'t count towards your sack limit" }, { "You can find and plant <b><u>giant tree saplings</u></b>" } },
            LevelUp = {
                Level2 = {
                    CutTree = 250,
                    WoodsmanAxeKills = 50
                },
                Level3 = {
                    CutTree = 500,
                    WoodsmanAxeKills = 100
                }
            }
        },
        Witch = {
            Description = "witch",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://115355605379195",
            Stars = 3,
            HiddenFromShop = true,
            EventClass = true,
            CanBeTalent = false,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                ["Witch Potion"] = 1
            },
            StarterItems = { {
                    ["Witch Potion"] = 1
                }, {
                    ["Witch Potion"] = 1
                }, {
                    ["Witch Potion"] = 1
                } },
            Perks = { { "Throw your potion at enemies to deal damage or apply a <b><u>random effect</u></b>" }, { "Throw your potion at allies to <b><u>heal</u></b> a small amount of health" }, { "All potion effects will also apply <b><u>light poison</u></b>" } },
            LevelUp = {
                Level2 = {
                    HitPotion = 100
                },
                Level3 = {
                    HitPotion = 300
                }
            }
        },
        ["Ghost Ranger"] = {
            Description = "ghost ranger",
            Price = 600,
            Owned = false,
            Icon = "rbxassetid://87695059418006",
            Stars = 3,
            HiddenFromShop = true,
            EventClass = true,
            CanBeTalent = false,
            TalentUnlockPrice = 40,
            TalentRollPrice = 25,
            Tools = {
                ["Ghost Crossbow"] = 1
            },
            StarterItems = { {
                    ["Ghost Crossbow"] = 1
                }, {
                    ["Ghost Crossbow"] = 1
                }, {
                    ["Ghost Crossbow"] = 1
                } },
            Perks = { { "Spawn with a <b><u>Ghost Crossbow</u></b>. Shoots ghost arrows that pass through enemies" }, { "Enemy projectiles have a <b><u>25%</u></b> chance to pass through you" }, { "Gain an extra ghost bolt in your crossbow" } },
            LevelUp = {
                Level2 = {
                    GhostCrossbowHits = 100
                },
                Level3 = {
                    GhostCrossbowHits = 300
                }
            }
        },
        Engineer = {
            Description = "engineer",
            Price = 1000,
            Owned = false,
            Icon = "rbxassetid://112028687545988",
            Stars = 6,
            HiddenFromShop = true,
            CanBeTalent = true,
            TalentUnlockPrice = 100,
            TalentRollPrice = 25,
            Tools = {
                ["Candy Turret"] = 1,
                Hammer = 1
            },
            StarterItems = { {
                    ["Candy Turret"] = 1,
                    Hammer = 1
                }, {
                    ["Candy Turret"] = 1,
                    Hammer = 1
                }, {
                    ["Candy Turret"] = 1,
                    Hammer = 1
                } },
            Perks = { { "Build <b><u>turrets</u></b> at the workbench using gears", "Recieve <b><u>gears</u></b> by putting scrap in the grinder", "Spawn with a turret" }, { "Your turrets start with <b><u>more ammo</u></b>", "Chance to receive <b><u>scrap</u></b> as a bonus drop from chests" }, { "Your turrets <b><u>shoot faster</u></b>", "Chance to receive <b><u>scrap</u></b> as a bonus drop from cultists" } },
            LevelUp = {
                Level2 = {
                    BuildTurret = 15,
                    TurretKill = 300
                },
                Level3 = {
                    BuildTurret = 40,
                    TurretKill = 600
                }
            }
        }
    },
    IconDatabase = {
        Raygun = {
            name = "RAYGUN",
            assetid = "rbxassetid://115539498875010"
        },
        ["Laser Cannon"] = {
            name = "LASER CANNON",
            assetid = "rbxassetid://97407701909548"
        },
        ["Alien Armour"] = {
            name = "ALIEN ARMOUR",
            assetid = "rbxassetid://86501195328537"
        },
        Bandage = {
            name = "BANDAGE",
            assetid = "rbxassetid://105549449524637"
        },
        Medkit = {
            name = "MEDKIT",
            assetid = "rbxassetid://78134315886125"
        },
        Flashlight = {
            name = "FLASHLIGHT",
            assetid = "rbxassetid://140547336951077"
        },
        Revolver = {
            name = "REVOLVER",
            assetid = "rbxassetid://82235814976407"
        },
        ["Revolver Ammo"] = {
            name = "REVOLVER AMMO",
            assetid = "rbxassetid://75576707201723"
        },
        ["Throwing Knives"] = {
            name = "THROWING KNIVES",
            assetid = "rbxassetid://76317543733868"
        },
        Katana = {
            name = "KATANA",
            assetid = "rbxassetid://123666040831482"
        },
        Stew = {
            name = "STEW",
            assetid = "rbxassetid://73056058905288"
        },
        Seasoning = {
            name = "SEASONING",
            assetid = "rbxassetid://126476931475003"
        },
        ["Good Axe"] = {
            name = "GOOD AXE",
            assetid = "rbxassetid://89068287590971"
        },
        Crossbow = {
            name = "CROSSBOW",
            assetid = "rbxassetid://119679404950006"
        },
        Arrow = {
            name = "ARROWS",
            assetid = "rbxassetid://82527170164879"
        },
        ["Bear Trap"] = {
            name = "BEAR TRAP",
            assetid = "rbxassetid://78543748136915"
        },
        ["Leather Body"] = {
            name = "LEATHER BODY",
            assetid = "rbxassetid://110579999535051"
        },
        Hammer = {
            name = "HAMMER",
            assetid = "rbxassetid://87386750455314"
        },
        ["Watering Can"] = {
            name = "WATERING CAN",
            assetid = "rbxassetid://133820966430188"
        },
        Gems = {
            name = "GEMS",
            assetid = "rbxassetid://90568065357574"
        },
        ["Rifle Ammo"] = {
            name = "RIFLE AMMO",
            assetid = "rbxassetid://106323757768170"
        },
        ["Defense Blueprint"] = {
            name = "DEFENSE BLUEPRINT",
            assetid = "rbxassetid://93950911907575"
        },
        Flamethrower = {
            name = "FLAMETHROWER",
            assetid = "rbxassetid://98406417480011"
        },
        ["Fishing Rod"] = {
            name = "FISHING ROD",
            assetid = "rbxassetid://117184866488419"
        },
        Blowpipe = {
            name = "BLOWPIPE",
            assetid = "rbxassetid://70399114052683"
        },
        ["Poison Armour"] = {
            name = "POISON ARMOUR",
            assetid = "rbxassetid://140432495447340"
        },
        ["Random Item"] = {
            name = "RANDOM ITEM",
            assetid = "rbxassetid://138860570912115"
        },
        ["Chefs Station Blueprint"] = {
            name = "CHEF\'S STATION BLUEPRINT",
            assetid = "rbxassetid://70668982900553"
        },
        ["Recipe Book"] = {
            name = "RECIPE BOOK",
            assetid = "rbxassetid://107595338505267"
        },
        Rifle = {
            name = "RIFLE",
            assetid = "rbxassetid://126498267292467"
        },
        ["Infernal Crossbow"] = {
            name = "INFERNAL CROSSBOW",
            assetid = "rbxassetid://131203662512788"
        },
        Wildfire = {
            name = "WILDFIRE",
            assetid = "rbxassetid://79660245446141"
        },
        ["Old Taming Flute"] = {
            name = "OLD TAMING FLUTE",
            assetid = "rbxassetid://130223063453664"
        },
        ["Good Taming Flute"] = {
            name = "GOOD TAMING FLUTE",
            assetid = "rbxassetid://136606721714411"
        },
        ["Cultist Staff"] = {
            name = "CULTIST STAFF",
            assetid = "rbxassetid://108697477083486"
        },
        ["Witch Potion"] = {
            name = "WITCH\'S POTION",
            assetid = "rbxassetid://87086471442341"
        },
        ["Ghost Crossbow"] = {
            name = "GHOST CROSSBOW",
            assetid = "rbxassetid://119679404950006"
        },
        ["Vampire Cloak"] = {
            name = "VAMPIRE CLOAK",
            assetid = "rbxassetid://113173145164964"
        },
        ["Vampire Scythe"] = {
            name = "VAMPIRE SCYTHE",
            assetid = "rbxassetid://94445713617061"
        },
        ["Brute Shield"] = {
            name = "BRUTE SHIELD",
            assetid = "rbxassetid://86796686533397"
        },
        ["Brute Obsidiron Shield"] = {
            name = "BRUTE OBSIDIRON SHIELD",
            assetid = "rbxassetid://117863331574218"
        },
        Map = {
            name = "MAP",
            assetid = "rbxassetid://112952353046148"
        },
        Compass = {
            name = "COMPASS",
            assetid = "rbxassetid://95037493662222"
        },
        Spear = {
            name = "SPEAR",
            assetid = "rbxassetid://98608799366877"
        },
        ["Christmas Present"] = {
            name = "PRESENT",
            assetid = "rbxassetid://128244656405825"
        },
        ["Snowball Cannon"] = {
            name = "SNOWBALL CANNON",
            assetid = "rbxassetid://117467242275560"
        },
        ["Candy Turret"] = {
            name = "CANDY TURRET",
            assetid = "rbxassetid://91988186004168"
        },
        ["Shadow Dagger"] = {
            name = "SHADOW DAGGER",
            assetid = "rbxassetid://92184945902389"
        },
        ["Trusty Revolver"] = {
            name = "TRUSTY REVOLVER",
            assetid = "rbxassetid://121365263395232"
        },
        ["Impact Grenade"] = {
            name = "IMPACT GRENADE",
            assetid = "rbxassetid://101611347748918"
        },
        Dynamite = {
            name = "DYNAMITE",
            assetid = "rbxassetid://138626940007012"
        },
        ["Carrot Dart"] = {
            name = "CARROT DART",
            assetid = "rbxassetid://128192993195561"
        },
        ["Alien Shotgun"] = {
            name = "ALIEN SHOTGUN",
            assetid = "rbxassetid://84666789804754"
        },
        ["Dissolve Ray"] = {
            name = "DISSOLVE RAY",
            assetid = "rbxassetid://100585954997591"
        },
        ["Woodsman\'s Axe"] = {
            name = "WOODSMAN\'S AXE",
            assetid = "rbxassetid://107550698615106"
        },
        Beanie = {
            name = "BEANIE",
            assetid = "rbxassetid://123496900828676"
        },
        Helmet = {
            name = "HELMET",
            assetid = "rbxassetid://110774168313230"
        }
    },
    StarLevelBorders = { "", "rbxassetid://120867681969107", "rbxassetid://75912555980257", "rbxassetid://78975394193002", "rbxassetid://131784225359544", "rbxassetid://89682644254508" },
    DefaultNoClassIcon = "rbxassetid://98958684607286",
    QuestDescriptions = {
        EnemyKills = "Kill Enemies",
        KidRescues = "Rescue Kids",
        RevivePlayers = "Revive Players",
        FindMeds = "Find Medical Supplies",
        TravelStuds = "Travel Studs",
        PerfectKills = "Kill with no dmg taken",
        FoodCooked = "Cook Food on the campfire",
        LogsBurned = "Burn Logs",
        ScrapScrap = "Scrap Items",
        CookMeat = "Cook Meat",
        CookStew = "Cook Stews",
        CutTree = "Cut Trees",
        PlantSapling = "Plant Saplings",
        AxeKills = "Kills With Axe",
        WolfKills = "Kill Wolves",
        BunnyKills = "Kill Bunnies",
        AlphaWolfKills = "Kill Alpha Wolves",
        MeleeHit = "Attack with melee",
        TakeMeleeHit = "Receive melee attacks",
        Regenerate = "Regenerate HP",
        BuyFurniture = "Buy furniture",
        AlienTechKills = "Get kills with alien tech",
        MultiDamageShots = "Damage multiple targets with 1 shot",
        BuildStructures = "Build structures you have crafted",
        UpgradeCraftingBench = "Upgrade the crafting bench",
        WaterFarmPlots = "Water farm plots",
        PickCrops = "Pick crops grown in a farm plot",
        EnemyKillsWhileLow = "Enemy kills while on less than 40% HP",
        BuildDefense = "Build defenses",
        DefenseKills = "Get kills with defenses",
        CatchFish = "Catch fish",
        CatchSharks = "Catch sharks",
        EnemyKillsWithFire = "Kill enemies with fire",
        EnemyKillsWithPoison = "Kill enemies that are poisoned",
        CookSpecialDish = "Cook special dishes",
        ChestOpened = "Open chests",
        RubyChestOpened = "Open red chests",
        SpecialDishCooked = "Cook special dishes",
        ConsumePelt = "Use animal pelts",
        SupportDamageAbsorbed = "Absorb damage for your supported player",
        SupportBonusDamageDealt = "Deal bonus damage with your supported player",
        SetEnemiesOnFire = "Set enemies on fire",
        PetsTamed = "Tame animals",
        WolvesSummoned = "Summon wolves",
        PetDamageDealt = "Deal damage with pets/summons",
        CultistsResurrected = "Resurrect cultists",
        Revived = "Be revived",
        TrickOrTreat = "Receive candy from trick or treating at houses",
        CollectCostumePiece = "Find and store costume pieces",
        HitPotion = "Hit enemies with potions",
        LifestealHealing = "Heal through lifesteal",
        DealDamage = "Deal damage",
        Taunts = "Taunt enemies",
        DamageBlocked = "Block damage",
        OpenGift = "Open christmas gifts",
        GivePresent = "Gift players",
        HitSnowball = "Hit enemies with snowballs",
        TurretKill = "Kill enemies with your turret",
        BuildTurret = "Build turrets",
        EatStew = "Eat stews",
        TimeOverfed = "Spend time over 100% hunger",
        EnemiesDefeatedInDark = "Kill enemies in the dark",
        ExplosiveKills = "Kill enemies with explosives and explosive ammo",
        TrustyRevolverKills = "Get kills with your trusty revolver",
        CollectEgg = "Give eggs to the easter bunny",
        EatCarrots = "Eat carrots",
        Dissolves = "Dissolve enemies",
        OpenBiomeChest = "Open biome chests",
        KillsInBiome = "Kill enemies within a biome",
        EnemiesEscaped = "Get away from enemies that have been chasing you",
        WoodsmanAxeKills = "Kill enemies with your axe",
        GhostCrossbowHits = "Hit enemies with the ghost crossbow"
    }
};