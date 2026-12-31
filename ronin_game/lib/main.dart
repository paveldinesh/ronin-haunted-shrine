import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'components/effects/focus_overlay.dart';
import 'game/ronin_game.dart';
import 'ui/game_over_screen.dart';
import 'ui/hud_overlay.dart';
import 'ui/level_up_menu.dart';
import 'ui/main_menu.dart';
import 'ui/pause_menu.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final game = RoninGame();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            GameWidget(game: game),
            ValueListenableBuilder<int>(
              valueListenable: game.hudTick,
              builder: (context, _, _) {
                if (!game.isStarted) {
                  return MainMenu(
                    isReady: game.isLoadedReady,
                    rainEnabled: game.rainEnabled,
                    reduceFlashes: game.reduceFlashes,
                    hasActiveRun: game.hasSavedRun && game.gameResult == GameResult.playing,
                    onStart: game.startRun,
                    onContinue: game.continueRun,
                    onToggleRain: game.toggleRain,
                    onToggleReduceFlashes: game.toggleReduceFlashes,
                  );
                }
                return Stack(
                  children: [
                    FocusOverlay(
                      focusActive: game.isFocusActive,
                      damageFlashOpacity: game.damageFlashOpacity,
                      reduceFlashes: game.reduceFlashes,
                    ),
                    HudOverlay(game: game),
                    if (game.isPaused)
                      PauseMenu(
                        rainEnabled: game.rainEnabled,
                        reduceFlashes: game.reduceFlashes,
                        onResume: game.togglePause,
                        onToggleRain: game.toggleRain,
                        onToggleReduceFlashes: game.toggleReduceFlashes,
                        onRestart: game.startRun,
                        onMainMenu: game.returnToMainMenu,
                      ),
                    if (game.isLevelUpOpen)
                      LevelUpMenu(
                        level: game.level,
                        choices: game.levelUpChoices,
                        onSelect: game.applyUpgrade,
                      ),
                    if (game.gameResult != GameResult.playing)
                      GameOverScreen(
                        victory: game.gameResult == GameResult.victory,
                        level: game.level,
                        kills: game.kills,
                        hasShrineBlade: game.hasShrineBlade,
                        onRestart: game.startRun,
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}
