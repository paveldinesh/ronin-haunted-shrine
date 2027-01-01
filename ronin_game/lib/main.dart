import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'components/effects/focus_overlay.dart';
import 'game/ronin_game.dart';
import 'game/score_manager.dart';
import 'ui/best_scores_modal.dart';
import 'ui/game_over_screen.dart';
import 'ui/hud_overlay.dart';
import 'ui/level_up_menu.dart';
import 'ui/main_menu.dart';
import 'ui/manga_intro_overlay.dart';
import 'ui/pause_menu.dart';
import 'ui/splash_screen.dart';
import 'ui/sword_reward_modal.dart';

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
  final IntroStorage _introStorage = IntroStorage();
  bool _splashDone = false;
  bool _showIntro = false;
  bool _showBestScores = false;

  @override
  void initState() {
    super.initState();
    _showIntro = !_introStorage.hasSeenIntro();
  }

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
                if (_showIntro) {
                  return MangaIntroOverlay(
                    onFinished: () {
                      _introStorage.markIntroSeen();
                      setState(() => _showIntro = false);
                    },
                  );
                }
                if (!_game.isStarted) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      MainMenu(
                        isReady: _game.isLoadedReady,
                        loadError: _game.loadError,
                        rainEnabled: _game.rainEnabled,
                        reduceFlashes: _game.reduceFlashes,
                        hasActiveRun:
                            _game.hasSavedRun && _game.gameResult == GameResult.playing,
                        onStart: () => _game.startRun(mode: GameMode.standard),
                        onStartSurvival: () => _game.startRun(mode: GameMode.survival),
                        onOpenScores: () => setState(() => _showBestScores = true),
                        onReplayIntro: () => setState(() => _showIntro = true),
                        onContinue: _game.continueRun,
                        onToggleRain: _game.toggleRain,
                        onToggleReduceFlashes: _game.toggleReduceFlashes,
                        onOpenCustomLayout: () => _game.openCustomLayout(fromMainMenu: true),
                      ),
                      if (_showBestScores)
                        BestScoresModal(
                          standardBest:
                              _game.scoreManager.bestByMode[GameMode.standard] ??
                                  const ModeBestScore(),
                          survivalBest:
                              _game.scoreManager.bestByMode[GameMode.survival] ??
                                  const ModeBestScore(),
                          onClose: () => setState(() => _showBestScores = false),
                        ),
                    ],
                  );
                }
                return Stack(
                  children: [
                    FocusOverlay(
                      focusActive: _game.isFocusActive,
                      damageFlashOpacity: _game.damageFlashOpacity,
                      reduceFlashes: _game.reduceFlashes,
                      lightningFlashOpacity: _game.weatherController.flashOpacity(
                        reduceFlashes: _game.reduceFlashes,
                      ),
                      lightningDimTintOpacity: _game.weatherController.dimTintOpacity(
                        reduceFlashes: _game.reduceFlashes,
                      ),
                      lightningWarningOpacity: _game.weatherController.warningSkyBrighten(
                        reduceFlashes: _game.reduceFlashes,
                      ),
                      blackoutOpacity: _game.weatherController.blackoutOverlayOpacity,
                      playerLightRadius: _game.weatherController.playerLightRadius,
                    ),
                    HudOverlay(game: _game),
                    if (_game.isPaused)
                      PauseMenu(
                        rainEnabled: _game.rainEnabled,
                        reduceFlashes: _game.reduceFlashes,
                        blackoutEnabled: _game.weatherController.blackoutEnabled,
                        brightness: _game.weatherController.userBrightness,
                        debugCamera: _game.debugCamera,
                        cameraMode: _game.cameraController.mode,
                        onResume: _game.togglePause,
                        onToggleRain: _game.toggleRain,
                        onToggleReduceFlashes: _game.toggleReduceFlashes,
                        onToggleBlackout: _game.toggleBlackout,
                        onBrightnessChanged: _game.setBrightness,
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
                    if (_game.pendingSwordReward != null)
                      SwordRewardModal(
                        currentSword: _game.katana.currentSword,
                        newSword: _game.pendingSwordReward!,
                        onKeepCurrent: _game.keepCurrentSword,
                        onSwitchPermanent: _game.switchSwordPermanently,
                      ),
                    if (_game.gameResult != GameResult.playing)
                      GameOverScreen(
                        victory: _game.gameResult == GameResult.victory,
                        level: _game.level,
                        kills: _game.kills,
                        score: _game.scoreManager.score,
                        hasShrineBlade: _game.hasShrineBlade,
                        onRestart: () => _game.startRun(mode: _game.gameMode),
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
