# Settings parity with the reference (source 19f6dfc67b), 2026-12-20, bw-157

Rule from the owner: every setting the same as the reference unless Potent's is certainly better.

Checked by script (`bw-src/tools/settings_compare.py`, `settings_compare_colors.py`; inputs outside the repo):
586 sliders, toggles and dropdowns plus every colour and list option, against the reference source's own
Min / Max / Default / Decimal / List.

Changed to match:
- 106 defaults (59 colour parts, 44 target priorities None -> Players, AutoFish complete delay 0.1-0.9,
  AutoShoot fire rate 0.05-0.12 and switch delay 0.02-0.04, ProjectileAura fire rate 0.05-0.12, FastConsume 0,
  Killaura target mode Damage).
- 44 slider steps.
- Labels: FOV slider is "FOV"; HUD rows are "Render background" / "Background Color" with the reference defaults.
- InfiniteJump list order Velocity / Jump.
- Blatant profile: every option value is now the reference default; the profile only chooses which modules are on.
  Kept on purpose: KitExtender's per-kit switches (off by default, the module does nothing without them).

Still different:
- Chams style "Hex" (not built). MotionBlur "Mode" (In-game / Shader app). DamageIndicator "Font".
- TexturePacks module (owner: not built). SkinChanger per-item dropdowns, SetEmote dropdown (see OPTION_PARITY.md).
- BedAssist and AutoQueue default mode: the reference picks the first entry of a list built at run time; not checked.
- Killaura particle texture default: the reference uses its own asset id; Potent keeps its own picture (independence rule).
- Not covered by this check: what each module DOES with a setting (see UNWIRED.md and the guide's bw-156 entry).
