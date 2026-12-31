# Engine and Resource Guide

## Recommendation

**For the best visuals and performance for this game, use Godot 4.** It's free and open source (MIT), has a 2D renderer built for games, and exports to Android. It handles tile maps, particles (for rain and slice effects), shaders (for lantern glow and focus-mode tint), and many sprites well. The Agent Sprite Forge repo ships Godot examples, so the sprite pipeline has a direct path into it.

**Keep Flame if you must stay in Flutter.** Flame is MIT-licensed and fine for a prototype. For 100 or more zombies with depth sorting, rain, and lighting on a mid-range phone, though, Godot has more room to grow.

I haven't benchmarked either engine on your target phone, so test both with 100 zombies before committing. The Flame starter in this pack is untested because Flutter wasn't available when I built it.

## Engine options

| Engine | License | Language | Best for | Watch out for |
|---|---|---|---|---|
| Godot 4 | MIT | GDScript or C# | 2D games, performance, built-in particles and shaders | Learning a new editor and language |
| Flame (Flutter) | MIT | Dart | Staying in Flutter and Antigravity | Depth sorting and heavy effects need manual work |
| Defold | Free, source-available | Lua | Small, fast mobile 2D | Smaller community |

## Free open-source tools

Check each tool's license before shipping. The licenses below are the ones I know of.

- **Godot 4**: game engine, MIT.
- **Flame + flame_audio**: Flutter game engine and audio, MIT.
- **Tiled**: tile map editor, free (GPL). Works with Flame and Godot.
- **Pixelorama**: pixel art editor, MIT.
- **Piskel**: web-based pixel art editor, Apache-2.0.
- **LibreSprite**: free fork of an older Aseprite codebase (GPLv2). Aseprite itself is paid.
- **Agent Sprite Forge**: sprite and map pipeline for agents, MIT. Included in `asf/`.

## Free art and sound

- **Kenney.nl**: many free asset packs, mostly CC0 (no attribution needed). Good for tiles, props, UI, and sound.
- **OpenGameArt.org**: large library with mixed licenses. Check each asset's page.
- **Freesound.org**: sound effects with mixed Creative Commons licenses. Check each file.

## Performance checklist
- Use one sprite sheet per character, not one image per frame.
- Sort depth on a simple numeric priority, not on every frame for every object.
- Cap rain particles and turn rain off in settings for weaker phones.
- Pool zombies and bullets instead of creating and destroying them.
