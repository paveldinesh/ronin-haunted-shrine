# Ronin: Haunted Shrine — Unified High-Detail Asset Pack (v5)

Every single character, enemy, boss, elemental katana, and VFX sprite in this pack is extracted from the same hand-shaded, dark-ink-outlined pixel-art style so the entire game looks cohesive.

## Folder Structure
- `characters/player/ghost_body_64px.png`: Weapon-free Ghost Spec-Ops body (`640x576`, `64x64` cells) with 4-direction Idle & Run, Single-Tap Sidestep (`dodge_1_sidestep`), Double-Tap Weighted Roll (`dodge_2_roll`), Hurt, and Death.
- `characters/enemies/`: All 5 detailed enemy sheets matching the Shield Zombie's exact shading & outline weight:
  1. `enemy_1_runner_zombie_64px.png` (`512x128`, `64x64` cells)
  2. `enemy_2_shield_zombie_64px.png` (`512x128`, `64x64` cells)
  3. `enemy_3_spitter_zombie_64px.png` (`512x128`, `64x64` cells)
  4. `enemy_4_brute_zombie_96px.png` (`768x192`, `96x96` cells)
  5. `enemy_5_lantern_wraith_64px.png` (`512x128`, `64x64` cells)
- `characters/bosses/`: All 20 Big Boss sprite sheets (`boss_01_cursed_knight_96px.png` @ `96x96`, and `boss_02` through `boss_20` @ `128x128`, 8 cols x 4 rows following the exact Idle/Walk, Attack A/B, Special/Hurt/Phase, Death/Defeated template).
- `weapons/`:
  - `m4_rifle_directional_64px.png` (`512x192`): 8-direction aiming, recoil shoot, and reload.
  - `katana_directional_64px.png` (`512x128`): 8-direction aiming and swing arc.
  - `boss_katanas_20_64px.png` (`640x128`): 20 intricate boss-drop katanas (Fire, Frost/Snow, Lightning, Crimson, Venom, Foxfire, Bamboo, Tengu, Shogun, Shrine Heart, etc.).
  - `sword_elemental_auras_64px.png` (`512x64`): 8 elemental blade aura overlays.
  - `scabbards_and_elemental_gems_64px.png` (`256x64`): 2 ornate scabbards + 2 elemental gems.
- `vfx/`: High-detail `f01`–`f12` VFX sheets + `f13_bullet_casings_32px.png`.
- `ui/hud_player_status_panel.png`: Diamond-framed Ghost Spec-Ops portrait with crimson HP bar, ice-blue Focus bar, level badge, and XP bar.
