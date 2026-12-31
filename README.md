# Ronin Game Starter Pack

This pack has everything to start the ronin zombie game in Antigravity:

- `GAME_PROMPT.md`: the full build prompt, with all the features we agreed on.
- `ENGINE_GUIDE.md`: engine recommendation and free open-source resources.
- `assets/`: the cleaned 64×64 ronin and zombie sprites, with previews.
- `flame_starter/`: a small Flutter + Flame starter (untested, see below).
- `asf/`: the Agent Sprite Forge skills, copied from github.com/0x0funky/agent-sprite-forge (MIT). The `LICENSE` and `THIRD_PARTY_NOTICES.md` files are included.

## Setup

1. **Install Flutter** from flutter.dev, and set up an Android emulator or connect a phone.
2. **Install Python 3** and check it works: `python3 --version`.
3. **Install the sprite skills** from inside this folder:
   ```bash
   cd asf
   python3 -m pip install -r requirements.txt
   python3 tools/install_skills.py --apply --host agents
   ```
   The repo's README lists the same steps, and it notes that Antigravity uses the `agents` host option.
4. **Create the Flutter project:**
   ```bash
   flutter create ronin_game
   cd ronin_game
   flutter pub add flame
   ```
   Then copy `../flame_starter/lib/main.dart` over the generated `lib/main.dart`, and copy `../assets/` into `ronin_game/assets/`. Add the `assets/` folder to `pubspec.yaml` under `flutter:`, as shown in `flame_starter/pubspec_snippet.yaml`.
5. **Open the `ronin_game` folder in Antigravity** and paste the contents of `GAME_PROMPT.md` into the agent.

## Important notes

- **The Flame starter is untested.** Flutter wasn't available when I built this pack. Run `flutter pub get` and `flutter run`, and let the agent fix any compile errors. Flame's API changes between versions, so the agent should check the current docs if something fails.
- **The sprites are early tests.** The ronin is a reference, not a final character design. Run the sprite skills on a new prompt if you want a cleaner version.
- **The zombie sprite has a katana and a samurai outfit.** Decide whether that fits the game before building the zombie roster.
- **Engine choice:** `ENGINE_GUIDE.md` recommends Godot 4 for performance. If you switch, ask the agent to rebuild the starter in Godot and keep the same prompt.
