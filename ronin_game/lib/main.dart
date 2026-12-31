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
import 'ui/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  runApp(const _RoninApp());
}

class _RoninApp extends StatefulWidget {
  const _RoninApp();

  @override
  State<_RoninApp> createState() => _RoninAppState();
}

class _RoninAppState extends State<_RoninApp> {
  final RoninGame _game = RoninGame();
  bool _splashDone = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            GameWidget(game: _game),
            ValueListenableBuilder<int>(
              valueListenable: _game.hudTick,
              builder: (context, _, _) {
                if (!_splashDone) {
                  return SplashScreen(
                    isReady: _game.isLoadedReady || _game.loadError != null,
                    onFinished: () => setState(() => _splashDone = true),
                  );
                }
                if (!_game.isStarted) {
                  return MainMenu(
                    isReady: _game.isLoadedReady,
                    loadError: _game.loadError,
                    rainEnabled: _game.rainEnabled,
                    reduceFlashes: _game.reduceFlashes,
                    hasActiveRun:
                        _game.hasSavedRun && _game.gameResult == GameResult.playing,
                    onStart: _game.startRun,
                    onContinue: _game.continueRun,
                    onToggleRain: _game.toggleRain,
                    onToggleReduceFlashes: _game.toggleReduceFlashes,
                    onOpenCustomLayout: () => _game.openCustomLayout(fromMainMenu: true),
                  );
                }
                return Stack(
                  children: [
                    FocusOverlay(
                      focusActive: _game.isFocusActive,
                      damageFlashOpacity: _game.damageFlashOpacity,
                      reduceFlashes: _game.reduceFlashes,
                    ),
                    HudOverlay(game: _game),
                    if (_game.isPaused)
                      PauseMenu(
                        rainEnabled: _game.rainEnabled,
                        reduceFlashes: _game.reduceFlashes,
                        debugCamera: _game.debugCamera,
                        cameraMode: _game.cameraController.mode,
                        onResume: _game.togglePause,
                        onToggleRain: _game.toggleRain,
                        onToggleReduceFlashes: _game.toggleReduceFlashes,
                        onToggleDebugCamera: _game.toggleDebugCamera,
                        onToggleCameraMode: _game.toggleCameraMode,
                        onOpenCustomLayout: _game.openCustomLayout,
                        onRestart: _game.startRun,
                        onMainMenu: _game.returnToMainMenu,
                      ),
                    if (_game.isLevelUpOpen)
                      LevelUpMenu(
                        level: _game.level,
                        choices: _game.levelUpChoices,
                        onSelect: _game.applyUpgrade,
                      ),
                    if (_game.gameResult != GameResult.playing)
                      GameOverScreen(
                        victory: _game.gameResult == GameResult.victory,
                        level: _game.level,
                        kills: _game.kills,
                        hasShrineBlade: _game.hasShrineBlade,
                        onRestart: _game.startRun,
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
