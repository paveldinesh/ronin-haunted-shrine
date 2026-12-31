# Ronin: Haunted Shrine

A 2D 3/4 top-down pixel-art action game built with **Flutter** and the **Flame** engine for Android 10 (API 29)+.

## Requirements
- Flutter stable SDK (3.50+)
- Android SDK (API 29+) or Android emulator/device

## Build & Run
```bash
cd ronin_game
flutter pub get
flutter run
```

To build a release APK:
```bash
flutter build apk --release
```

## Tuning Gameplay
All gameplay, timing, difficulty, drop, and visual constants live in one file:
- `lib/config/game_config.dart`

## Controls
- **Left Joystick**: 8-direction movement
- **FIRE**: Hold or tap to shoot the M4 rifle (30-round mag, 1.5s staged reload)
- **RELOAD**: Manual reload (movement stays enabled)
- **MELEE**: Short rifle-butt strike
- **KATANA**: Crescent slice arc (3 tiles, 1.5s cooldown)
- **DODGE**: Single tap = 1-tile sidestep; double tap (<250 ms) = 2-tile roll with 0.3s i-frames (cancels reload, not katana swing)
- **FOCUS**: Activates Focus Mode at 25 kills (30% world speed, 150% player move/dodge/roll/reload for 4s)
- **PAUSE**: Pause menu with Rain performance toggle
