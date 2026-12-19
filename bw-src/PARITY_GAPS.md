# Parity gaps: CatVape options not found on our pages

Automatic, name-based (a renamed row can show up here wrongly). 101 of 629 options not found, in 43 features.

Most missing first: SilentAura (7), FPSBooster (6), BedProtector (6), AutoFish (6), AimAssist (5), ViewModel (4), TriggerBot (4), CrossHair (4), ChestSteal (4), StaffDetector (3), Shaders (3), FakeLag (3), FFlagEditor (3), Clock (3), BlockOverlay (3), Speed (2), PotionStatus (2), KitExtender (2), InfiniteJump (2), CrosshairPlace (2), Coords (2), Compass (2), Block-In (2), BedAssist (2), SilentAim (1), Nuker (1), NickHider (1), MotionBlur (1), LongJump (1), KitESP (1), HitColor (1), Fly (1), FPS (1), ESP (1), DamageIndicator (1), BedPlates (1), BedAlarm (1), AutoShoot (1), AutoQueue (1), AutoConsume (1), AutoClicker (1), AutoBuy (1), AntiFall (1)

## Clock (`BwClock`): 3 of 4 options not found
- [Dropdown] **Clock Type** List={'Analog',
'Digital'}
- [Toggle] **Render background** Default=true
- [ColorSlider] **Background Color** 

## Compass (`BwCompass`): 2 of 2 options not found
- [Toggle] **Render background** Default=true
- [ColorSlider] **Background Color** 

## Coords (`BwCoords`): 2 of 3 options not found
- [Toggle] **Render background** Default=true
- [ColorSlider] **Background Color** 

## FFlagEditor (`BwFFlagEditor`): 3 of 5 options not found
- [Button] **Import from file** 
- [Button] **Export to file** 
- [Button] **Reset** 

## FPS (`BwFps`): 1 of 1 options not found
- [Font] **Font** 

## MotionBlur (`BwMotionBlur`): 1 of 5 options not found
- [Dropdown] **Mode** List={'In-game','Shader app'} — Shader app hands the camera motion to motionblur.exe, which smears the picture along your turn. Without that p

## Shaders (`BwShaders`): 3 of 5 options not found
- [Dropdown] **Mode** Default=Roblox, List={'Roblox','Drawing'
} — Drawing adds HLSL bloom and lens glare if your executor supports Drawing shaders
- [Dropdown] **Moon cycle** Default=Auto, List={'Auto','New','Waxing Crescent','First Quarter','Waxing Gibbous','Full','Waning Gibbous','Last Quarter','Waning Crescent'} — Auto tracks the real lunar phase; applies in Night time
- [Dropdown] **Quality** Default=High, List={'Low','Balanced','High',
'Ultra'}

## FakeLag (`BwFakeLag`): 3 of 4 options not found
- [Dropdown] **Mode** List={'Dynamic'}
- [Toggle] **Show bar** Default=true
- [ColorSlider] **Visual Color** 

## StaffDetector (`BwStaffDetector`): 3 of 5 options not found
- [Dropdown] **Profile** Default=default, List=GetProfiles() — Profile to switch to when Action is set to Profile
- [Toggle] **Compact** Default=true — Shows a compacted version of the player viewer, with only the number count of each roles (you can still view e
- [Toggle] **b7** Default=true — `Enables the {c.lower(b7)} staff check`

## AntiFall (`BwAntiFall`): 1 of 6 options not found
- [Toggle] **Work on flag**  — AntiFall will work even if you get flagged

## Fly (`BwFly`): 1 of 5 options not found
- [Toggle] **Show Progressbar** Default=true — Shows a bar counting down to the next TP Down while you have no balloons

## InfiniteJump (`BwInfJump`): 2 of 2 options not found
- [Dropdown] **Mode** Default=Jump, List={'Velocity','Jump'} — Jump - Every jump press jumps again Velocity - Every second press gives you a normal jump's worth of upward sp
- [Toggle] **TP down**  — After 1.7 seconds in the air, touches the ground for a moment and returns, so you don't get flagged for floati

## LongJump (`BwLongJump`): 1 of 3 options not found
- [Toggle] **Show Progressbar** Default=true

## Speed (`BwSpeed`): 2 of 8 options not found
- [Toggle] **Damage Boost**  — Goes faster for a moment after you take knockback, while the server still allows it
- [Toggle] **Auto calculate** Default=true — Works the extra speed out from the knockback you took and your ping

## AimAssist (`BwAim`): 5 of 17 options not found
- [Toggle] **Check block break** 
- [Toggle] **Projectiles**  — While you hold a bow or another damaging projectile, aims where the shot will meet a moving target instead of 
- [Slider] **Projectile Range** Min=1, Max=300, Default=200 — How far away a target can be while you hold a projectile, used instead of Distance
- [Toggle] **Show aim direction**  — Draws an arrow around your cursor pointing where third person aiming is turning your character
- [ColorSlider] **Aim direction color** 
- (has a Targets picker: Players=true, Walls=true)

## AutoClicker (`BwClicker`): 1 of 10 options not found
- [Toggle] **Touch place**  — Hold anywhere on the screen on mobile to keep placing blocks while holding one

## SilentAim (`BwSilentAim`): 1 of 17 options not found
- [Toggle] **Server side only**  — Your shot flies exactly where you aimed on your own screen and only the server gets the aimed one Needs an exe
- (has a Targets picker: Players=true, Walls=true)

## SilentAura (`BwAura`): 7 of 16 options not found
- [Slider] **Aim speed** Min=1, Max=10, Default=6 — How fast the Aura is going to aim
- [Dropdown] **Aim perspective** Default=Dynamic, List={'Dynamic',
'First person','Third person'} — Which view the Aura turns you in Dynamic aims in both First person only aims while you are zoomed all the way 
- [Toggle] **Dynamic hits** Default=true — Syncs your hits to the server tick for 36 hits every 10 seconds instead of a safe 34
- [Toggle] **Silent Aim** Default=true — Uses catvape's aiming technology to silently aim while looking legit
- [Toggle] **Show aim direction**  — Draws an arrow at your feet pointing where Silent Aim is actually aiming you
- [ColorSlider] **Target color** 
- [ColorSlider] **Attack color** 
- (has a Targets picker: Players=true, NPCs=true)

## TriggerBot (`BwTrigger`): 4 of 14 options not found
- [Toggle] **Region check** Default=true — Also swings when the game reports anything inside your sword region
- [Dropdown] **Box Animation** List=c2
- [Slider] **Animation Speed** Min=0, Max=10, Default=0.9
- [ColorSlider] **Target Color** 
- (has a Targets picker: Players=true, NPCs=true, Walls=true)

## AutoBuy (`BwAutoBuy`): 1 of 9 options not found
- [Toggle] **`Buy {c7}`** Default=(c4=='ARMOR'or c4=='DAMAGE')

## AutoConsume (`BwAutoConsume`): 1 of 12 options not found
- [Toggle] **Animation** Default=true — Plays the pickup animation

## AutoFish (`BwAutoFish`): 6 of 10 options not found
- [Toggle] **Auto Minigame** Default=true — Automatically completes the minigame
- [Dropdown] **Minigame mode** List={
'Instant','Legit'} — Instant wins the moment the minigame opens, Legit plays the bar out itself
- [TwoSlider] **Complete delay** Min=0, Max=25, DefaultMin=0.1, DefaultMax=0.9
- [TwoSlider] **Reaction** Min=0, Max=1, DefaultMin=0.06, DefaultMax=0.19 — How long it takes to notice the fish moved away before it lets go
- [TwoSlider] **Clicks** Min=3, Max=20, DefaultMin=8, DefaultMax=13 — How fast it taps to hover the bar on the fish
- [Toggle] **GUI Check**  — Waits while a game menu like the shop or ur inventory is open before casting or playing the minigame

## BedAlarm (`BwBedAlarm`): 1 of 4 options not found
- [Toggle] **Pearl detection** Default=true — Also alarms the moment an enemy throws a pearl that lands at your bed

## BlockOverlay (`BwBlockOverlay`): 3 of 4 options not found
- [ColorSlider] **Fill Color** 
- [ColorSlider] **Outline Color** 
- [Toggle] **Animate** Default=true — Glides the overlay onto the next block instead of snapping to it

## CrossHair (`BwCrossHair`): 4 of 11 options not found
- [Dropdown] **Mode** Default=Custom, List={'Custom',
'Image'} — Custom - Draws your own crosshair from the options below Image - Uses one of the game's crosshairs or any imag
- [Dropdown] **Image** Default=PC, List={'PC','Mobile','Turret','Mouse lock',
'Image ID'}
- [TextBox] **Image ID** 
- [ColorSlider] **Outline Color** 

## DamageIndicator (`BwDamageIndicator`): 1 of 4 options not found
- [Dropdown] **Font** List=cz

## HitColor (`BwHitColor`): 1 of 1 options not found
- [ColorSlider] **Color** 

## PotionStatus (`BwPotionStatus`): 2 of 3 options not found
- [Toggle] **Render background** Default=true
- [ColorSlider] **Background Color** 

## ViewModel (`BwViewModel`): 4 of 9 options not found
- [Slider] **cR** Min=0, Max=360
- [Toggle] **Visuals**  — Highlights the item held in your hand
- [ColorSlider] **Fill Color** 
- [ColorSlider] **Outline Color** 

## BedPlates (`BwBedPlates`): 1 of 5 options not found
- [ColorSlider] **Counter Text Color** 

## ESP (`BwEsp`): 1 of 39 options not found
- [Toggle] **Drawing** 
- (has a Targets picker: Players=true)

## FPSBooster (`BwFpsBooster`): 6 of 16 options not found
- [Toggle] **Cosmetics** Default=true — Hides everyone else's skins, the biggest win of the four. Bodies and held items stay visible
- [Toggle] **Freeze animations**  — Stops everyone else animating, they slide around instead. Unverified on your machine, A/B it yourself
- [Toggle] **Compatibility lighting** Default=true — Drops the map to compatibility lighting, the cheapest renderer Roblox has
- [Toggle] **Kill effects**  — Stops other peoples kill effects from playing
- [Toggle] **Visualizer**  — Turns off the games own visual effect helpers
- [Toggle] **Nametags**  — Hides the game nametags once the match starts

## KitESP (`BwKitEsp`): 1 of 12 options not found
- [ColorSlider] **Box color** 

## AutoQueue (`BwAutoQueue`): 1 of 2 options not found
- [Toggle] **Random**  — Chooses a random mode

## AutoShoot (`BwAutoShoot`): 1 of 7 options not found
- [Toggle] **Auto Frosty**  — Also shoots sophia's frost staff, swapping it out of mist mode on its own
- (has a Targets picker: Players=true, Walls=true)

## KitExtender (`BwKitExtender`): 2 of 5 options not found
- [Toggle] **cE.
Name**  — cE.Tooltip
- [Slider] **`{cE.Name} multiplier`** Min=1, Max=5, Default=2

## NickHider (`BwNickHider`): 1 of 5 options not found
- [Toggle] **Hide kit**  — Hides your kit icon in the tab list

## BedAssist (`BwBedAssist`): 2 of 10 options not found
- [Toggle] **Show aim direction**  — Draws an arrow at your feet pointing where Silent mode is actually aiming you
- [ColorSlider] **Aim direction color** 

## BedProtector (`BwBedProtector`): 6 of 12 options not found
- [Dropdown] **Mode** Default=Build, List={'Build','Patch'} — Build places layers of your strongest blocks around the bed Patch puts back the blocks an enemy broke out of y
- [Toggle] **Auto Switch** 
- [Toggle] **Auto Layer**  — Counts the layers already placed around your bed and keeps that many filled
- [TextList] **Whitelist** Default={'wool','obsidian'}
- [Slider] **Defense Radius** Min=3, Max=30, Default=15 — How far out from the bed still counts as your defense
- [Toggle] **No Animation**  — Hides the arm swing every patched block would otherwise play

## Block-In (`BwBlockIn`): 2 of 10 options not found
- [Toggle] **Switch** Default=true
- [Toggle] **Return to last slot** Default=true

## ChestSteal (`BwChestSteal`): 4 of 7 options not found
- [ColorSlider] **Fill Color** 
- [Toggle] **Animate** Default=true — Glides the box onto the next chest instead of snapping to it
- [Slider] **Animation time** Min=0.01, Max=0.5, Default=0.08
- [Toggle] **Legit mode** 

## CrosshairPlace (`BwCrosshairPlace`): 2 of 4 options not found
- [Toggle] **Hold to place** Default=true — Keeps placing blocks at your crosshair while holding the Auto Bridge button
- [TwoSlider] **Place CPS** Min=1, Max=20, DefaultMin=12, DefaultMax=12 — Blocks per second while holding the Auto Bridge button

## Nuker (`BwNuker`): 1 of 22 options not found
- [Toggle] **Show block breaking** 
