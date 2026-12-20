# Potent BedWars: independence from CatVape

Checked 2026-12-19 (script bw-131 / bw-132). Potent runs with CatVape's folder, server and key all absent.
The CatVape files stay on the PC only as reference for future ports (`catvape/`, `TwentyOne/cv/`,
`.roblox-mcp/BedWars/catvape_loader.txt`); nothing at run time reads them.

## What the audit looked for, and what was found

| Looked for | Found | Done |
|---|---|---|
| Reads or loads from the `catvape` folder (or `catrewrite`, `catsix`, `catv6`, `newvape`, `vape`) | none in the script or the hub | nothing to do |
| Calls to `api.catvape.dev` or any of their hosts | none. The only web call in the script is `games.roblox.com/v1/games/<place>/servers/Public` (server hop) | nothing to do |
| Their asset files (`catvape/ui/assets`, weather pictures, fonts) | none used. Menu icons are the owner's own pictures, embedded in the script and written to `PotentHub/` | nothing to do |
| Asset ids taken from their script | 12 ids: Killaura particle picture, rain streak, 7 moon phases, 2 kit icons, the Auto Bridge button fallback | all replaced (below) |
| `shared` / `getgenv` values their script sets (`shared.Cat`, `shared.vape`) | none read. Globals used: `shared.BedWars`, `shared.PotentUniversal`, `getgenv().BedWars*`, `getgenv().PotentSilentAimHook` | nothing to do |
| Their profiles folder (`catvape/dropdown/profiles`) | not read at run time. Legit and SS were converted once, at build time, and are built into the script | nothing to do |
| The hub entry that started CatVape | `Potent/scripts/BedWars.lua` was their loader line (with the key); the hub ran it for BedWars | replaced (below) |

## Changes

- **Hub:** `Potent/scripts/BedWars.lua` is now Potent's own script (the build writes it there). `Potent/PotentHub.lua`'s BedWars entry
  starts that file and nothing else. `Potent/scripts/BedWarsPotent.lua` is a two-line forwarder to it. The loader line with the key
  no longer exists in the Potent folder.
- **Profiles:** Legit, SS and Blatant are built into the script and written to `BedWars/profiles/<name>.json` in Potent's own format
  (flat `Bw...` keys). The id of CatVape's particle picture is stripped from them when they are generated.
- **Assets, all shipped inside the script and written to `PotentHub/*.png`:**
  - Killaura target particles: own glow picture (`fx_Glow`). The Texture box still takes an image id of your choice.
  - Shaders rain: own streak picture (`fx_Rain`).
  - Shaders moon cycle: seven own moon-phase pictures (`moon_2` .. `moon_8`).
  - KitESP icons for Jailor and Spirit Gardener: the game's own `spirit` item picture, read from the game's item list.
  - CrosshairPlace: the Auto Bridge button picture is read from the game's own image list; the hard-coded fallback id is gone.
- **Still referenced by number:** `rbxassetid://12187365364` (Inter) and `rbxassetid://12187372847` (Barlow) are Roblox Creator Store
  font families, not CatVape's. The old particle id appears once as text, only so a saved copy of it is treated as "none".

## The proof run

1. CatVape unloaded (`shared.Cat.Destroy()`), its teleport queue cleared, the hub queued alone.
2. The `catvape` folder taken away. The PC has no rename available to me (no shell on the device, the executor has no rename), so the
   folder was copied file by file to `Potent/_catvape_off` (183 files, 9,140,011 bytes, every file read back and compared, sizes
   checked on disk), then `catvape` was deleted. First attempt: CatVape's own teleport queue re-downloaded the folder in the next
   server; that queue was then cleared and the folder removed again.
3. **Fresh match server** (private custom match, new job id), started by the hub from the teleport queue. Log line written by the
   queue itself: `catvape folder present: false; shared.Cat: false`.
   - Loaded: bw-131, hub script "BedWars", no load errors, no CatVape menu, `shared.Cat` nil.
   - Menus: the Potent menu and the V4 menu both built; V4 windows Combat, Blatant, Render, Utility, World, Inventory, Kits, Legit,
     Profiles and Main all present with their rows. Menu modules by tab: Combat 9, Blatant 18, Render 14, Utility 21, World 14,
     Inventory 9, Kits 86, Legit 25.
   - Profiles: Blatant, SS and Legit each loaded with no errors (38, 8 and 15 menu modules on).
   - Modules: every menu module except 23 movement / queue / shop ones was switched on for 0.75 s and off again: 171 ran
     (Blatant 9, Combat 9, Inventory 7, Kits 83, Legit 23, Render 14, Utility 15, World 11). Two reported their own, expected
     refusal: HitFix ("couldn't find the sword raycast reference": the game no longer needs the fix) and DaveyAim ("Kit check is on
     and your kit is not Davey"). Not run: AntiVoidFlag, CannonSpeed, Fly, HighJump, InfiniteFly, InfiniteJump, LongJump, Speed,
     Spider, AutoGamble, AutoMatchDodge, AutoQueue, AutoVoidDrop, FakeLag, StunDisabler, Nuker, PhaseMine, PhasePlace, AutoBank,
     AutoBuy, AutoVoidKnight, AutoVoidRegent, Speedmeter.
   - A watcher on `request`, `readfile`, `isfile`, `isfolder`, `listfiles`, `loadfile`, `getcustomasset`, `writefile` and `makefolder`
     logged every call naming "catvape" or "vape" during the profile and module runs: the only entries were my own
     `isfolder("catvape")` checks.
4. **Fresh lobby server** (new job id), again started by the hub alone: bw-131, no load errors, `shared.Cat` nil, folder still absent.
   Both menus built, all three profiles loaded, and SkinChanger, KitSkinChanger, MatchHistoryViewer, SetEmote, Clock, Compass,
   Coords, FPS, Keystrokes, Memory and Ping ran without errors.
5. The folder was copied back from `Potent/_catvape_off` (183 files, 9,140,011 bytes, each compared), and the copy deleted.

## Found by the run and fixed in bw-132

- In the lobby, match modules that were switched on tried to start, failed, and switched themselves off in the saved settings
  (AutoDavey in the Legit profile; FastBreak with Blatant). Now only lobby modules start in the lobby; match modules wait for a match.
- Lobby and match keep separate on/off states for the lobby modules (see the guide, bw-132).

## Not covered

- The other cat folders (`catrewrite`, `catsix`, `catv6`, `newvape`, `vape`) were left in place; the script has no reference to them.
- The 23 modules not run above were not exercised in this run (they were exercised earlier, with CatVape present).
