# Ronin Game: Antigravity Build Prompt

Paste everything between the lines below into Antigravity's agent. Plan first, then build one milestone at a time and stop after each so you can test it.

---

Build a 2D pixel-art action game for Android using Flutter and the Flame engine. Plan the project first and show me the plan. Then build milestone by milestone and stop after each one so I can test it.

Use the Agent Sprite Forge skills in the `asf/` folder to make and check sprites. Use `assets/ronin_64px.png` and `assets/zombie_samurai_64px.png` as the style reference for the player and zombies.

## ART STYLE
- Japanese night shrine setting, matching the reference: teal-blue night palette, glowing paper lanterns, torii gates, stone lanterns, moss-covered stone statues, misty mountains, large moon.
- Do NOT include water or koi ponds.
- Camera: 3/4 top-down (isometric-like) view, as in the reference.
- Use a fixed-resolution viewport with nearest-neighbor scaling so pixels stay sharp.
- Defaults (change if needed): characters 64x64, tiles 32x32, about 16 colors per area.

## WORLD
- One large explorable outdoor area with shrine structures, stone paths and steps, grass, and mist.
- Camera follows the player smoothly.
- Lanterns emit a soft glow.
- Light rain that starts gently and slowly increases. Include a settings toggle to turn rain off for performance.

## PLAYER: RONIN
- Masterless samurai with a straw hat, torn cloak, and hannya-style mask.
- 8-direction movement with an on-screen joystick on the left side of the screen.
- Two weapons: the M4 rifle (ranged) and a special katana (melee).
- M4:
  - Fire button on the right side.
  - 30-round magazine.
  - Smooth reload animation (about 1.5 seconds: magazine out, magazine in, bolt release). Movement stays enabled during reload.
  - Basic melee: a short rifle-butt strike.
- Katana:
  - Melee swing that spawns a slice effect: a crescent-shaped arc that travels a fixed distance (default 3 tiles) and damages enemies in a narrow line.
  - Cooldown of about 1.5 seconds.
- Dodge button on the right side, near the fire button:
  - Single tap: a short sidestep (about 1 tile, 0.2 seconds) in the movement direction, or backward if the player isn't moving.
  - Double tap (window of about 250 ms): a roll (about 2 tiles, 0.5 seconds) with brief invincibility (about 0.3 seconds at the start of the roll).
  - Dodge has a cooldown of about 1 second. Rolls use the same cooldown.
  - Dodging can cancel a reload, but not a katana swing in progress.

## ZOMBIES
- One zombie class at first.
- Spawns gradually, and the number on screen rises over time.
- Spawn just outside the visible screen at random points around the player, from all sides.
- Difficulty is controlled by a single difficulty value that sets spawn count, zombie speed, and zombie health.
- Zombies walk toward the player using a shared flow field (one path map that routes around walls and statues).
- A small separation force keeps zombies from stacking on top of each other.
- Zombies attack at close range.
- Zombies are drawn in depth order (sorted by their screen y-position) so the closer ones appear in front.
- Zombies drop ammo when they die (default: 40% chance, 5 rounds per drop).

## DROPS AND PICKUPS
- Ammo pickups have a small magnet: when the player is within 2 tiles, the pickup slides toward them and is collected on contact.
- The magnet applies to all pickups (ammo, XP orbs, and the special-weapon drop), with the same radius by default.

## SPECIAL POWER: FOCUS MODE
- Special button on the right side, above the dodge button.
- A charge meter fills as the player kills zombies (default: 25 kills to full). Full meter = special ready.
- Pressing special when ready activates focus mode:
  - Everything except the player runs at 30% speed: zombies, bullets, pickups, rain, effects.
  - The player moves, dodges, rolls, and reloads at 150% speed. Shooting and katana timing stay normal so they remain fair.
  - Lasts 4 seconds.
  - Screen edges tint blue, with a short start and end sound.
- Using focus mode empties the charge meter.
- Focus mode does not slow the HUD, menus, or the magnet pull radius.

## PROGRESSION
- Enemies give XP. Leveling up opens a menu of weapon customization choices. Only level-ups unlock customization.
- Customization options: M4 scope, suppressor, extended magazine, damage increase, and katana slice-distance increase.
- At level 5, a large multi-phase boss appears in the area. Defeating it drops a special weapon (placeholder name: "Shrine Blade").
- Win and lose conditions are placeholders: a run ends on death. Killing the boss is a win.

## UI
- HUD: health, ammo count, reload indicator, katana cooldown bar, special (focus) charge meter, level and XP bar, boss health bar.
- Screens: main menu, pause menu, level-up menu, game over screen.

## TECH
- Flutter stable, latest Flame, flame_audio for sound.
- Start from the `flame_starter/` folder in this pack.
- Keep code split into components (player, weapons, zombies, boss, pickups, effects, HUD). Do not put everything in one file.
- Avoid per-frame allocations in hot loops (zombie updates, rain particles).

## MILESTONES
1. Project setup, camera, and player movement with joystick.
2. M4 firing and smooth reload.
3. Katana slice effect.
4. Zombie spawning, flow-field pathing, and difficulty scaling.
5. Dodge, roll, and double-tap detection.
6. Rain and lantern lighting.
7. Ammo drops, magnet pickups, and the focus-mode special.
8. XP, level-up menu, and weapon customization.
9. Level 5 boss and special weapon drop.
10. HUD, menus, and polish.

## ACCEPTANCE FOR THE DEMO
- Runs on a mid-range Android phone at about 60 FPS with 100 zombies on screen.
- No crashes in a 10-minute session.
- A README explains how to build and run the game.
- Every number above is in one config file so it can be tuned without code changes.

---

## Open decisions (answer these and the prompt gets more exact)
- Is the setting historical, modern, or fantasy? (A samurai with an M4 is a deliberate mix.)
- Target device: minimum Android version.
- Monetization: none, ads, or purchases?
