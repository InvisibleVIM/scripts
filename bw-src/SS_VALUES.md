# SS profile: old-format values

The SS profile file was saved by an older version of the reference script, so some of its option names no
longer exist. `bw-src/profile_convert.py` (table `OLD`) maps each old name to the live option it became; the
mapping is used for the SS profile only, and only where the live option has no value of its own in the file.
Legit is not touched by it. Generated 2026-12-19.

## Mapped (old name -> live option)

| Module | Old option | Live option |
|---|---|---|
| AntiFall | Move Mode | Mode |
| AutoAdetunde | Buy shield | Adetunde buy shield |
| AutoAdetunde | Buy speed | Adetunde buy speed |
| AutoAdetunde | Buy strength | Adetunde buy strength |
| AutoArachne | Targets | Enemy count |
| AutoBuilder | Blacklists | Blacklist |
| AutoCrocowolf | Targets | Enemy count |
| AutoDragonSword | Targets | Enemy count |
| AutoPearlAggro | Only after landed | Wait for landing |
| AutoPyro | Buy Heat | Pyro buy heat |
| AutoPyro | Buy Power | Pyro buy power |
| AutoPyro | Buy Range | Pyro buy range |
| AutoShielderUlt | Targets | Enemy count |
| AutoTrap | Notify | Trap notify |
| AutoTrap | Range | Place range |
| AutoTrap | Target | Bed |
| AutoTrap | Trap type | Type |
| AutoTrap | Traps | List |
| AutoWarrior | Targets | Enemy count |
| AutoWhisper | Thickness | Circle thickness |
| AutoWhisper | Transparency | Circle transparency |
| AutoYeti | Targets | Enemies |
| AutoZeno | Use Lightning Storm | Zeno use lightning storm |
| BedAssist | Aim mode | Mode |
| BedAssist | Limit to item | Limit to tools |
| BedESP | Show Background | Text background |
| BedProtector | Mode | Trigger |
| Chams | Color | Fill color |
| Chams | Mode | Style |
| Chams | Render Walls | Through walls |
| Chams | Transparency | Fill transparency |
| Clock | Background Color | Clock Background Color |
| Clock | Render background | Clock background |
| Clutch | On fall damage | On lethal fall |
| Compass | Background Color | Compass Background Color |
| Compass | Render background | Compass background |
| Coords | Background Color | Coords Background Color |
| Coords | Render background | Coords background |
| CrossHair | Preset | Mode |
| ESP | Player Color | Box color |
| ESP | Player Distance | Max distance |
| FFlagEditor | Flags | FFlags |
| FOV | FOV | FOV value |
| HitColor | Color | Hit |
| KitSpy | Beekeeper Beatrix | Beekeeper |
| MotionBlur | Smoothing | Smoothness |
| PotionStatus | Background Color | PotionStatus Background Color |
| PotionStatus | Render background | PotionStatus background |
| ProjectileAimbot | Use umeko | Use Kit Items |
| ProjectileAura | Use nazar | Use Kit Items |
| ProjectileAura | Use sophia | Use Kit Items |
| ProjectileAura | Use umeko | Use Kit Items |
| ProjectileAura | Use whim | Use Kit Items |
| SilentAim | Prediction | Horizontal prediction |
| StaffDetector | Blacklist clans | Clan |
| StaffDetector | Viewer | Player viewer |

`SilentAim/Prediction` also fills `Vertical prediction`. The four `ProjectileAura` "Use <kit>" switches and
`ProjectileAimbot/Use umeko` became the single `Use Kit Items` switch (all were off).

## Built in now (no option needed)

`Kit check=true` on 75 kit modules (AutoAbaddon, AutoAdetunde, AutoAgni, AutoArachne, AutoBeekeeper, AutoBountyHunter ...): a kit module only runs while you have that kit, so there is
nothing to set.

## No live equivalent (value not used)

| Module | Old value |
|---|---|
| AimAssist | `Use killaura target=false` |
| AntiSuffocate | `Mode="Move"` |
| AntiSuffocate | `Check height=1.5` |
| AutoMiner | `Range=12` |
| AutoMiner | `Animation=true` |
| AutoMiner | `Delay=0.1` |
| AutoShoot | `Mode="Blatant"` |
| BedAssist | `Mode="Simple" NOT IN ['Mouse', 'Camera', 'Silent']` |
| BedESP | `Filled=false` |
| BedESP | `Mode="2D"` |
| BedProtector | `Smart=true` |
| Chams | `Targets/Priority="Players"` |
| Chams | `Priority Only=false` |
| Clock | `24 Hour Time=false` |
| Clutch | `Blacklist=false` |
| Clutch | `Whitelist={"Enabled": [], "List": []}` |
| Clutch | `Damage allowance=0` |
| Clutch | `Accuracy=100` |
| CrossHair | `Image="" NOT IN ['PC', 'Mobile', 'Turret', 'Mouse lock', 'Image ID']` |
| DamageIndicator | `Font="GothamBlack"` |
| DaveyAim | `Old DaveyAim=false` |
| ESP | `Priority Only=false` |
| ESP | `Targets/Priority="Players"` |
| FPS | `Font Asset=""` |
| FPS | `Color={"Hue": 0.44, "Sat": 1, "Value` |
| ItemESP | `Transparency=0.5` |
| Killaura | `High hitreg=true` |
| Killaura | `Max targets=5` |
| KitESP | `Background=true` |
| KitESP | `Background Color={"Hue": 0.44, "Sat": 1, "Value` |
| KitSpy | `Range=25` |
| KitSpy | `Notifications=true` |
| KitSpy | `Ignore yourself=true` |
| KitSpy | `Collectables={"Enabled": ["alchemist_ingedi` |
| KitSpy | `Eldertree=true` |
| KitSpy | `Items={"Enabled": [], "List": []}` |
| KitSpy | `Ignore teammates=true` |
| KitSpy | `Bounty Hunter=true` |
| KitSpy | `Viewer=true` |
| KitSpy | `Warden=true` |
| KitSpy | `Farmer Cletus=true` |
| KitSpy | `Star Collector Stella=true` |
| KitSpy | `Window=3` |
| KitSpy | `Delay=0.5` |
| KitSpy | `Evelynn=true` |
| Memory | `Font="Vape"` |
| Memory | `Color={"Hue": 0.44, "Sat": 1, "Value` |
| Memory | `Font Asset=""` |
| MotionBlur | `Turn amount=4` |
| PickUpRange | `Network TP=true` |
| Ping | `Font="Vape"` |
| Ping | `Font Asset=""` |
| Ping | `Color={"Hue": 0.44, "Sat": 1, "Value` |
| PotionStatus | `Show Negative Effects=true` |
| ProjectileAimbot | `Aim change=true` |
| ProjectileAimbot | `Transparency=0.5` |
| ReachDisplay | `Font Asset=""` |
| ReachDisplay | `Font="Vape"` |
| ReachDisplay | `Color={"Hue": 0.44, "Sat": 1, "Value` |
| Speedmeter | `Color={"Hue": 0.44, "Sat": 1, "Value` |
| Speedmeter | `Font Asset=""` |
| Speedmeter | `Font="Vape"` |
| StaffDetector | `Notify Impossible leave=false` |
| StaffDetector | `Notify Mod leave=false` |
| StaffDetector | `Users={"Enabled": [], "List": []}` |
| StaffDetector | `Notify Spectate leave=false` |

Notes on a few of these: `BedESP/Mode="2D"` is the only way BedESP draws now; `Clock/24 Hour Time` has no
switch (Clock Type is Analog/Digital); `BedAssist/Mode="Simple"` is gone, the old `Aim mode` is the live `Mode`;
`MotionBlur/Turn amount` has no clear match (closest are Strength and Movement amount; not applied);
the HUD read-outs (Ping, FPS, Memory, Speedmeter, ReachDisplay) no longer have their own font and colour.
