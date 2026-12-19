# Option parity for the non-kit features

{"range": 0, "default": 2, "list": 8, "unmatched": 121}

Modules with CreateTargets: 12, of which 0 have our Targets block.

## Shaders (BwShaders)
- list: 'Weather' cat Clear/Cloudy/Overcast/Fog/Rain/Thunderstorm/Superstorm/Snow mine Clear/Cloudy/Overcast/Fog/Storm (BwShadersWeather) L604

## Killaura (BwKillaura)
- targets: CreateTargets{Players=true,NPCs=true} - no Targets block on our page

## ProjectileAimbot (BwProjAim)
- targets: CreateTargets{Players=true,Walls=true} - no Targets block on our page
- list: 'Target Part' cat Root/Head/Torso/Left arm/Right arm/Left leg/Right leg/Closest/Random/Dynamic mine Root/Head (BwProjAimPart) L396

## ProjectileAura (BwProjAura)
- targets: CreateTargets{Players=true, Walls=true} - no Targets block on our page
- list: 'Target Part' cat Root/Head/Torso/Random/Dynamic mine Root/Head (BwProjAuraPart) L376

## AimAssist (BwAim)
- targets: CreateTargets{Players=true, Walls=true} - no Targets block on our page
- list: 'Mode' cat Simple/Adaptive mine Angle/Distance/Health (BwAimTarget) L254
- default: 'Mode' cat Simple mine Angle (BwAimTarget)
- list: 'Target area' cat Center/Closest/Head mine Center/Head (BwAimArea) L255

## SilentAim (BwSilentAim)
- targets: CreateTargets{Players=true,Walls=true} - no Targets block on our page
- list: 'Target Part' cat Root/Head/Torso/Left arm/Right arm/Left leg/Right leg/Closest/Random/Dynamic mine Root/Head/Torso (BwSilentAimPart) L159

## SilentAura (BwAura)
- targets: CreateTargets{Players=true,NPCs=true} - no Targets block on our page

## TriggerBot (BwTrigger)
- targets: CreateTargets{Players=true,NPCs=true,Walls=true} - no Targets block on our page

## Velocity (BwVelocity)
- targets: CreateTargets{Players=true} - no Targets block on our page

## ArmorSwitch (BwArmorSwitch)
- targets: CreateTargets{Players=true,NPCs=true} - no Targets block on our page

## Chams (BwChams)
- targets: CreateTargets{Players=true,NoPriority=true} - no Targets block on our page
- list: 'Style' cat Highlight/Model/X-Ray/ForceField/Neon/Grid/Scanlines/Hex mine Highlight/Model/X-Ray/ForceField/Neon/Grid/Scanlines (BwChamsStyle) L770

## ESP (BwEsp)
- targets: CreateTargets{Players=true,NoPriority=true} - no Targets block on our page

## AutoShoot (BwAutoShoot)
- targets: CreateTargets{Players=true,Walls=true} - no Targets block on our page

## Block-In (BwBlockIn)
- list: 'Mode' cat On bind/When near mine Legit/Blatant (BwBlockInPlacement) L906
- default: 'Mode' cat On bind mine Legit (BwBlockInPlacement)

## Options with no row of the same name on our pages (to check one by one: missing, or only named differently)
- Clock: Toggle Render background
- Compass: Toggle Render background
- Coords: Toggle Render background
- FFlagEditor: TextBox FFlags
- FFlagEditor: Button Import from file
- FFlagEditor: Button Export to file
- FFlagEditor: Button Reset
- MotionBlur: Dropdown Mode
- Shaders: Dropdown Mode
- Shaders: Dropdown Moon cycle
- StaffDetector: Dropdown Profile
- StaffDetector: Toggle Compact
- StaffDetector: Toggle b7
- AntiFall: Toggle Work on flag
- CannonSpeed: Button Sync to legit speed
- FastBreak: Button Sync to legit speed
- InfiniteJump: Dropdown Mode
- InfiniteJump: Toggle TP down
- Killaura: TwoSlider Air hit chance
- LongJump: Toggle Show Progressbar
- AimAssist: TwoSlider Aim speed
- AutoClicker: TwoSlider Swing CPS
- AutoClicker: TwoSlider Buy CPS
- AutoClicker: Toggle Touch place
- AutoClicker: TwoSlider Place CPS
- Reach: Button Sync to legit range
- SilentAim: Toggle Show FOV
- SilentAim: ColorSlider FOV color
- SilentAim: Slider FOV thickness
- SilentAim: Toggle FOV filled
- SilentAim: Toggle Server side only
- SilentAura: TwoSlider Air hit chance
- TriggerBot: TwoSlider CPS
- AutoBuy: Toggle `Buy {c7}`
- AutoConsume: Toggle Animation
- AutoFish: TwoSlider Cast delay
- DamageIndicator: Dropdown Font
- HitColor: ColorSlider Color
- PotionStatus: Toggle Render background
- ViewModel: Slider cR
- Chams: ColorSlider Fill color
- ESP: ColorSlider Name color
- ESP: Slider Name scale
- ESP: Slider Distance scale
- ESP: ColorSlider Distance color
- ESP: Toggle Box name
- ESP: Toggle Drawing
- ItemESP: Slider Name scale
- ItemESP: Slider Icon scale
- ItemESP: Slider Amount scale
- ItemESP: TextList Allowed items
- KitESP: ColorSlider Distance color
- KitESP: ColorSlider Box color
- CheatDetector: Toggle cK
- KitExtender: Toggle cE.
- Name
- KitExtender: Slider `{cE.Name} multiplier`
- NickHider: Toggle Hide kit
- Scaffold: Dropdown Tower mode
- BedProtector: Toggle No Animation
- CrosshairPlace: Toggle Hold to place
- CrosshairPlace: TwoSlider Place CPS
- Nuker: Toggle Show block breaking
