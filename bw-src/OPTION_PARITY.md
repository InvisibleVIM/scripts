# Option parity for the non-kit features

{"range": 0, "default": 1, "list": 2, "unmatched": 125}

Modules with CreateTargets: 12, of which 10 have our Targets block.

## Chams (BwChams)
- targets: CreateTargets{Players=true,NoPriority=true} - no Targets block on our page
- list: 'Style' cat Highlight/Model/X-Ray/ForceField/Neon/Grid/Scanlines/Hex mine Highlight/Model/X-Ray/ForceField/Neon/Grid/Scanlines (BwChamsStyle) L799

## ESP (BwEsp)
- targets: CreateTargets{Players=true,NoPriority=true} - no Targets block on our page

## Block-In (BwBlockIn)
- list: 'Mode' cat On bind/When near mine Legit/Blatant (BwBlockInPlacement) L935
- default: 'Mode' cat On bind mine Legit (BwBlockInPlacement)

## True gap list (bw-113, from the live menu)

Source of truth: the reference menu itself. A probe walks every module's option rows in its gui (name, type, value, hidden or not, in order) and writes `TwentyOne/cv/live_options.json` (170 modules, 1211 option rows; the Legit-window modules are not in it yet). `bw-src/option_truth.py` compares that with the hub's exported registry (`BW.menuRegistry` -> `TwentyOne/cv/registry.json`).
The earlier lists made from the saved profile files are withdrawn: those files still hold keys of options that no longer exist (52 in legit, 178 in SS).

Settings present: 1145 of 1211. Missing: 66.
A setting being present does not mean the module uses it: see `bw-src/UNWIRED.md` for the ones that are only stored so far.

- **Killaura** (1): Sync to legit ranges (button)
- **KitSkinChanger** (3): Kit (dropdown); Kit skin (dropdown); Kit item skins (toggle)
- **SkinChanger** (60): Apple (dropdown); Axe (dropdown); Bee (dropdown); Bee Net (dropdown); Beehive (dropdown); Beehive Grenade (dropdown); Bow (dropdown); Camera Turret (dropdown) ...
- **SetEmote** (1): Emote (dropdown (mine is text))
- **AutoHotbar** (1): Hotbars (other)

## Profile values (bw-113)

Legit: every option that exists in the live menu now receives its value, except AutoEldric Targets/Priority (the hub has another "Priority" row there).
SS: 14 left - Target Mode "Damage" (Killaura, SilentAim, AutoZeno, AutoRamil, AutoCaitlyn: lists lack the extra sort modes), Targets of AutoYeti / AutoArachne / AutoShielderUlt / AutoWarrior, BedProtector Mode "Toggle" and BedAssist Mode "Simple" (old values the live menu no longer offers), Clutch Blacklist, StaffDetector Users, AutoEldric priority. BowAssist is an old key with no module in the live menu.
