import 'package:flame/components.dart' show Vector2;
import 'package:material_ui/material_ui.dart';
import '../components/player/joystick_pad.dart';
import '../components/weapons/m4_rifle.dart';
import '../config/game_config.dart';
import '../game/ronin_game.dart';

/// Compact pixel-art HUD using Menu UI Graphics bars, control states,
/// and SafeArea responsive layout.
class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});

  final RoninGame game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          // Top-left compact survival HUD panel
          Positioned(
            left: 12,
            top: 10,
            child: ValueListenableBuilder<int>(
              valueListenable: game.hudTick,
              builder: (context, _, _) {
                final m4 = game.m4Rifle;
                final player = game.player;
                final hpFrac = (player.health / player.maxHealth).clamp(0.0, 1.0);
                final stageLabel = switch (m4.reloadStage) {
                  ReloadStage.magOut => 'OUT',
                  ReloadStage.magIn => 'IN',
                  ReloadStage.boltRelease => 'BOLT',
                  ReloadStage.none => '',
                };

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xBB09181D),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xAA3A6B6E), width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Health bar (fill clipped under frame) + Level + Kills
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/icons/health.png',
                            width: 14,
                            height: 14,
                            filterQuality: FilterQuality.none,
                          ),
                          const SizedBox(width: 4),
                          _ClippedHudBar(
                            width: 96,
                            height: 12,
                            progress: hpFrac,
                            fillPath: 'assets/hud/health_bar_fill.png',
                            framePath: 'assets/hud/health_bar_frame.png',
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'LV ${game.level}',
                            style: const TextStyle(
                              color: Color(0xFF4DD0E1),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'K:${game.kills}  S:${game.scoreManager.score}'
                            '${game.scoreManager.comboCount >= 2 ? ' (x${game.scoreManager.comboMultiplier})' : ''}',
                            style: const TextStyle(
                              color: Color(0xFFB2DFDB),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // XP bar (fill clipped under frame)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/icons/xp.png',
                            width: 12,
                            height: 12,
                            filterQuality: FilterQuality.none,
                          ),
                          const SizedBox(width: 6),
                          _ClippedHudBar(
                            width: 148,
                            height: 9,
                            progress: game.xpProgress,
                            fillPath: 'assets/hud/xp_bar_fill.png',
                            framePath: 'assets/hud/xp_bar_frame.png',
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      // M4 Ammo + Focus meter
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/icons/ammo.png',
                            width: 13,
                            height: 13,
                            filterQuality: FilterQuality.none,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${m4.ammoInMag}/${m4.magSize}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                          Text(
                            ' +${m4.reserveAmmo}',
                            style: const TextStyle(
                              color: Color(0xFF80CBC4),
                              fontSize: 10,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Image.asset(
                            'assets/icons/focus.png',
                            width: 13,
                            height: 13,
                            filterQuality: FilterQuality.none,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            game.isFocusActive
                                ? '${game.focusRemaining.toStringAsFixed(1)}s'
                                : '${game.focusCharge}/${GameConfig.focusKillsRequired}',
                            style: const TextStyle(
                              color: Color(0xFF64B5F6),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      if (m4.isReloading) ...[
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 112,
                              child: LinearProgressIndicator(
                                value: m4.reloadProgress,
                                backgroundColor: const Color(0xFF1C2D33),
                                color: const Color(0xFFFFB74D),
                                minHeight: 4,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              stageLabel,
                              style: const TextStyle(
                                color: Color(0xFFFFE082),
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
          // Top-center Boss Health Bar
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(
              child: ValueListenableBuilder<int>(
                valueListenable: game.hudTick,
                builder: (context, _, _) {
                  final boss = game.shrineBoss;
                  if (!boss.active && !(game.bossDefeated && !game.hasShrineBlade)) {
                    return const SizedBox.shrink();
                  }
                  final bossFrac = (boss.health / boss.maxHealth).clamp(0.0, 1.0);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        boss.active
                            ? '${boss.currentBossName.toUpperCase()} (${boss.phase.name.toUpperCase()})'
                            : 'COLLECT THE SHRINE BLADE!',
                        style: const TextStyle(
                          color: Color(0xFFFFCDD2),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          shadows: [Shadow(color: Colors.black, offset: Offset(1, 1))],
                        ),
                      ),
                      if (boss.active)
                        Text(
                          'WEAK POINT: ${boss.currentWeakPoint.toUpperCase()}',
                          style: const TextStyle(
                            color: Color(0xFFFFD54F),
                            fontSize: 9,
                            fontFamily: 'monospace',
                          ),
                        ),
                      if (boss.active) ...[
                        const SizedBox(height: 3),
                        _ClippedHudBar(
                          width: 210,
                          height: 14,
                          progress: bossFrac,
                          fillPath: 'assets/hud/boss_bar_fill.png',
                          framePath: 'assets/hud/boss_bar_frame.png',
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
          // Controls & Custom Layout Editor
          Positioned.fill(
            child: ValueListenableBuilder<int>(
              valueListenable: game.hudTick,
              builder: (context, _, _) {
                final katana = game.katana;
                final player = game.player;
                final focusReady = game.isFocusReady;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final maxW = constraints.maxWidth;
                    final maxH = constraints.maxHeight;

                    Widget rightBottomControl({
                      required String id,
                      required double baseRight,
                      required double baseBottom,
                      required double baseSize,
                      required Widget Function(double size) builder,
                    }) {
                      final scale = game.controlScale(id);
                      final size = baseSize * scale;
                      final offset = game.controlOffset(id);
                      final maxR = (maxW - size).clamp(0.0, double.infinity);
                      final maxB = (maxH - size).clamp(0.0, double.infinity);
                      final right = (baseRight - offset.dx).clamp(0.0, maxR);
                      final bottom = (baseBottom + offset.dy).clamp(0.0, maxB);
                      final selected = game.selectedLayoutControl == id;
                      final child = builder(size);

                      return Positioned(
                        right: right,
                        bottom: bottom,
                        child: game.isCustomLayoutOpen
                            ? GestureDetector(
                                onTap: () {
                                  game.selectedLayoutControl = id;
                                  game.hudTick.value++;
                                },
                                onPanStart: (_) {
                                  game.selectedLayoutControl = id;
                                  game.hudTick.value++;
                                },
                                onPanUpdate: (d) {
                                  final nextRight = (right - d.delta.dx)
                                      .clamp(0.0, maxR);
                                  final nextBottom = (bottom - d.delta.dy)
                                      .clamp(0.0, maxB);
                                  game.controlOffsets[id] = Offset(
                                    baseRight - nextRight,
                                    nextBottom - baseBottom,
                                  );
                                  game.hudTick.value++;
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected
                                          ? const Color(0xFF4DD0E1)
                                          : const Color(0xFFFFE082),
                                      width: selected ? 2.5 : 1.5,
                                    ),
                                  ),
                                  child: IgnorePointer(child: child),
                                ),
                              )
                            : child,
                      );
                    }

                    final pauseScale = game.controlScale('pause');
                    final pauseOffset = game.controlOffset('pause');
                    final pauseSize = 48.0 * pauseScale;
                    final pauseMaxR = (maxW - pauseSize).clamp(0.0, double.infinity);
                    final pauseMaxT = (maxH - pauseSize).clamp(0.0, double.infinity);
                    final pauseRight = (12.0 - pauseOffset.dx).clamp(0.0, pauseMaxR);
                    final pauseTop = (10.0 + pauseOffset.dy).clamp(0.0, pauseMaxT);
                    final pauseSelected = game.selectedLayoutControl == 'pause';
                    final pauseBtn = _SpriteActionButton(
                      size: pauseSize,
                      normalPath: 'assets/controls/pause_normal.png',
                      pressedPath: 'assets/controls/pause_pressed.png',
                      cooldownProgress: 0,
                      onTapDown: game.togglePause,
                    );

                    final joyScale = game.controlScale('joystick');
                    final joySize = GameConfig.joystickRadius * 2 * joyScale;
                    final joyMaxL = (maxW - joySize).clamp(0.0, double.infinity);
                    final joyMaxB = (maxH - joySize).clamp(0.0, double.infinity);
                    final joyLeft = (14.0 + game.joystickOffset.dx).clamp(0.0, joyMaxL);
                    final joyBottom = (14.0 + game.joystickOffset.dy).clamp(0.0, joyMaxB);
                    final joySelected = game.selectedLayoutControl == 'joystick';
                    final selectedId = game.selectedLayoutControl;
                    final selectedScale =
                        selectedId != null ? game.controlScale(selectedId) : 1.0;

                    return Stack(
                      children: [
                        if (game.isCustomLayoutOpen)
                          Positioned(
                            left: joyLeft,
                            bottom: joyBottom,
                            child: GestureDetector(
                              onTap: () {
                                game.selectedLayoutControl = 'joystick';
                                game.hudTick.value++;
                              },
                              onPanStart: (_) {
                                game.selectedLayoutControl = 'joystick';
                                game.hudTick.value++;
                              },
                              onPanUpdate: (d) {
                                final nextLeft = (joyLeft + d.delta.dx)
                                    .clamp(0.0, joyMaxL);
                                final nextBottom = (joyBottom - d.delta.dy)
                                    .clamp(0.0, joyMaxB);
                                game.joystickOffset = Offset(
                                  nextLeft - 14.0,
                                  nextBottom - 14.0,
                                );
                                game.hudTick.value++;
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: joySelected
                                        ? const Color(0xFF4DD0E1)
                                        : const Color(0xFFFFE082),
                                    width: joySelected ? 2.5 : 1.5,
                                  ),
                                ),
                                child: IgnorePointer(
                                  child: JoystickPad(
                                    scale: joyScale,
                                    onChanged: (_) {},
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            width: maxW * 0.5,
                            child: _FloatingLeftJoystick(
                              restingLeft: joyLeft,
                              restingBottom: joyBottom,
                              scale: joyScale,
                              onChanged: game.setMoveInput,
                            ),
                          ),
                        Positioned(
                          right: pauseRight,
                          top: pauseTop,
                          child: game.isCustomLayoutOpen
                              ? GestureDetector(
                                  onTap: () {
                                    game.selectedLayoutControl = 'pause';
                                    game.hudTick.value++;
                                  },
                                  onPanStart: (_) {
                                    game.selectedLayoutControl = 'pause';
                                    game.hudTick.value++;
                                  },
                                  onPanUpdate: (d) {
                                    final nextRight = (pauseRight - d.delta.dx)
                                        .clamp(0.0, pauseMaxR);
                                    final nextTop = (pauseTop + d.delta.dy)
                                        .clamp(0.0, pauseMaxT);
                                    game.controlOffsets['pause'] = Offset(
                                      12.0 - nextRight,
                                      nextTop - 10.0,
                                    );
                                    game.hudTick.value++;
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: pauseSelected
                                            ? const Color(0xFF4DD0E1)
                                            : const Color(0xFFFFE082),
                                        width: pauseSelected ? 2.5 : 1.5,
                                      ),
                                    ),
                                    child: IgnorePointer(child: pauseBtn),
                                  ),
                                )
                              : pauseBtn,
                        ),
                        rightBottomControl(
                          id: 'fire',
                          baseRight: 14,
                          baseBottom: 14,
                          baseSize: 104,
                          builder: (size) => _AimFireButton(
                            size: size,
                            onFireChanged: game.setFiring,
                            onAimChanged: game.setAimInput,
                          ),
                        ),
                        rightBottomControl(
                          id: 'melee',
                          baseRight: 130,
                          baseBottom: 14,
                          baseSize: 52,
                          builder: (size) => _MeleeFallbackButton(
                            size: size,
                            onTapDown: () => game.triggerRifleMelee(),
                          ),
                        ),
                        rightBottomControl(
                          id: 'dodge',
                          baseRight: 192,
                          baseBottom: 14,
                          baseSize: 54,
                          builder: (size) => _SpriteActionButton(
                            size: size,
                            normalPath: 'assets/controls/dodge_normal.png',
                            pressedPath: 'assets/controls/dodge_pressed.png',
                            cooldownProgress: player.dodgeCooldownProgress,
                            onTapDown: () => game.triggerDodge(),
                          ),
                        ),
                        rightBottomControl(
                          id: 'katana',
                          baseRight: 14,
                          baseBottom: 128,
                          baseSize: 58,
                          builder: (size) => _SpriteActionButton(
                            size: size,
                            normalPath: katana.isReady
                                ? 'assets/controls/katana_normal.png'
                                : 'assets/controls/katana_cooldown.png',
                            pressedPath: 'assets/controls/katana_pressed.png',
                            cooldownProgress: katana.cooldownProgress,
                            onTapDown: () => game.triggerKatana(),
                          ),
                        ),
                        rightBottomControl(
                          id: 'reload',
                          baseRight: 82,
                          baseBottom: 128,
                          baseSize: 52,
                          builder: (size) => _SpriteActionButton(
                            size: size,
                            normalPath: 'assets/controls/reload_normal.png',
                            pressedPath: 'assets/controls/reload_pressed.png',
                            cooldownProgress: game.m4Rifle.isReloading
                                ? game.m4Rifle.reloadProgress
                                : 0.0,
                            onTapDown: () => game.triggerReload(),
                          ),
                        ),
                        rightBottomControl(
                          id: 'focus',
                          baseRight: 144,
                          baseBottom: 128,
                          baseSize: 52,
                          builder: (size) => _SpriteActionButton(
                            size: size,
                            normalPath: focusReady || game.isFocusActive
                                ? 'assets/controls/special_ready.png'
                                : 'assets/controls/special_empty.png',
                            pressedPath: 'assets/controls/special_normal.png',
                            cooldownProgress: game.isFocusActive
                                ? (game.focusRemaining / GameConfig.focusDuration)
                                : (1.0 - game.focusChargeProgress),
                            onTapDown: () => game.activateFocusMode(),
                          ),
                        ),
                        rightBottomControl(
                          id: 'flare',
                          baseRight: 204,
                          baseBottom: 128,
                          baseSize: 48,
                          builder: (size) => _SpriteActionButton(
                            size: size,
                            normalPath: 'assets/ui/btn_flare.png',
                            pressedPath: 'assets/ui/btn_flare.png',
                            cooldownProgress: game.flareCooldownProgress,
                            onTapDown: () => game.triggerRedFlare(),
                          ),
                        ),
                        if (game.isCustomLayoutOpen)
                          Positioned(
                            top: 12,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xEE09181D),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFFFE082),
                                    width: 1.5,
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          selectedId == null
                                              ? 'TAP TO RESIZE • DRAG TO MOVE'
                                              : '${selectedId.toUpperCase()} SIZE: ${(selectedScale * 100).round()}%',
                                          style: const TextStyle(
                                            color: Color(0xFFFFE082),
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            fontFamily: 'monospace',
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        TextButton(
                                          onPressed: game.resetCustomLayout,
                                          child: const Text(
                                            'RESET',
                                            style: TextStyle(
                                              color: Color(0xFF80CBC4),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                        ElevatedButton(
                                          onPressed: game.closeCustomLayout,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF00695C),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 4,
                                            ),
                                          ),
                                          child: const Text(
                                            'DONE',
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (selectedId != null)
                                      SizedBox(
                                        width: 240,
                                        height: 28,
                                        child: Slider(
                                          value: selectedScale.clamp(0.6, 1.8),
                                          min: 0.6,
                                          max: 1.8,
                                          activeColor: const Color(0xFF4DD0E1),
                                          inactiveColor: const Color(0xFF264147),
                                          onChanged: (v) {
                                            game.controlScales[selectedId] = v;
                                            game.hudTick.value++;
                                          },
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ClippedHudBar extends StatelessWidget {
  const _ClippedHudBar({
    required this.width,
    required this.height,
    required this.progress,
    required this.fillPath,
    required this.framePath,
  });

  final double width;
  final double height;
  final double progress;
  final String fillPath;
  final String framePath;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: p,
              child: Image.asset(
                fillPath,
                width: width,
                height: height,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
              ),
            ),
          ),
          Image.asset(
            framePath,
            width: width,
            height: height,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
          ),
        ],
      ),
    );
  }
}

class _SpriteActionButton extends StatefulWidget {
  const _SpriteActionButton({
    required this.size,
    required this.normalPath,
    required this.pressedPath,
    required this.cooldownProgress,
    required this.onTapDown,
  });

  final double size;
  final String normalPath;
  final String pressedPath;
  final double cooldownProgress;
  final VoidCallback onTapDown;

  @override
  State<_SpriteActionButton> createState() => _SpriteActionButtonState();
}

class _SpriteActionButtonState extends State<_SpriteActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final cd = widget.cooldownProgress.clamp(0.0, 1.0);
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _pressed = true);
        widget.onTapDown();
      },
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 60),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Image.asset(
                _pressed ? widget.pressedPath : widget.normalPath,
                width: widget.size,
                height: widget.size,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.none,
              ),
              if (cd > 0.01)
                SizedBox(
                  width: widget.size - 4,
                  height: widget.size - 4,
                  child: CircularProgressIndicator(
                    value: 1.0 - cd,
                    strokeWidth: 2.5,
                    backgroundColor: const Color(0x33000000),
                    color: const Color(0xCC80CBC4),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeleeFallbackButton extends StatefulWidget {
  const _MeleeFallbackButton({required this.size, required this.onTapDown});

  final double size;
  final VoidCallback onTapDown;

  @override
  State<_MeleeFallbackButton> createState() => _MeleeFallbackButtonState();
}

class _MeleeFallbackButtonState extends State<_MeleeFallbackButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _pressed = true);
        widget.onTapDown();
      },
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 60),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xCC0B1C22),
            border: Border.all(color: const Color(0xAA4DB6AC), width: 1.5),
          ),
          child: Center(
            child: Image.asset(
              'assets/icons/m4.png',
              width: widget.size * 0.54,
              height: widget.size * 0.54,
              filterQuality: FilterQuality.none,
            ),
          ),
        ),
      ),
    );
  }
}

/// Twin-stick Fire & Aim button using `fire_normal.png` / `fire_pressed.png`.
class _AimFireButton extends StatefulWidget {
  const _AimFireButton({
    required this.size,
    required this.onFireChanged,
    required this.onAimChanged,
  });

  final double size;
  final ValueChanged<bool> onFireChanged;
  final ValueChanged<Vector2> onAimChanged;

  @override
  State<_AimFireButton> createState() => _AimFireButtonState();
}

class _AimFireButtonState extends State<_AimFireButton> {
  Offset _knob = Offset.zero;
  bool _firing = false;

  void _updateAim(Offset localPos) {
    final r = widget.size * 0.5;
    final delta = Offset(localPos.dx - r, localPos.dy - r);
    final dist = delta.distance;
    final clamped = dist > r ? delta * (r / dist) : delta;
    setState(() => _knob = clamped);
    if (dist > 6.0) {
      widget.onAimChanged(Vector2(clamped.dx / r, clamped.dy / r));
    }
  }

  void _end() {
    setState(() {
      _knob = Offset.zero;
      _firing = false;
    });
    widget.onFireChanged(false);
    widget.onAimChanged(Vector2.zero());
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (d) {
        setState(() => _firing = true);
        widget.onFireChanged(true);
        _updateAim(d.localPosition);
      },
      onPanUpdate: (d) => _updateAim(d.localPosition),
      onPanEnd: (_) => _end(),
      onPanCancel: _end,
      child: AnimatedScale(
        scale: _firing ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 60),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Transform.translate(
            offset: _knob * 0.25,
            child: Image.asset(
              _firing
                  ? 'assets/controls/fire_pressed.png'
                  : 'assets/controls/fire_normal.png',
              width: widget.size,
              height: widget.size,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
            ),
          ),
        ),
      ),
    );
  }
}

/// Free-location virtual joystick covering the left half of the screen.
/// Displays at a resting position when idle and anchors wherever the player touches.
class _FloatingLeftJoystick extends StatefulWidget {
  const _FloatingLeftJoystick({
    required this.restingLeft,
    required this.restingBottom,
    required this.scale,
    required this.onChanged,
  });

  final double restingLeft;
  final double restingBottom;
  final double scale;
  final ValueChanged<Vector2> onChanged;

  @override
  State<_FloatingLeftJoystick> createState() => _FloatingLeftJoystickState();
}

class _FloatingLeftJoystickState extends State<_FloatingLeftJoystick> {
  Offset? _touchOrigin;
  Offset _knobOffset = Offset.zero;

  void _startAt(Offset localPos) {
    setState(() {
      _touchOrigin = localPos;
      _knobOffset = Offset.zero;
    });
    widget.onChanged(Vector2.zero());
  }

  void _updateTo(Offset localPos) {
    final origin = _touchOrigin;
    if (origin == null) return;
    final r = GameConfig.joystickRadius * widget.scale;
    final delta = localPos - origin;
    final dist = delta.distance;
    final clamped = dist > r ? delta * (r / dist) : delta;

    setState(() {
      _knobOffset = clamped;
    });

    final normDist = (dist / r).clamp(0.0, 1.0);
    if (normDist < GameConfig.joystickDeadzone) {
      widget.onChanged(Vector2.zero());
    } else {
      widget.onChanged(Vector2(clamped.dx / r, clamped.dy / r));
    }
  }

  void _reset() {
    setState(() {
      _touchOrigin = null;
      _knobOffset = Offset.zero;
    });
    widget.onChanged(Vector2.zero());
  }

  @override
  Widget build(BuildContext context) {
    final r = GameConfig.joystickRadius * widget.scale;
    final origin = _touchOrigin;
    final pad = Opacity(
      opacity: origin == null ? 0.65 : 1.0,
      child: IgnorePointer(
        child: JoystickPad(
          onChanged: widget.onChanged,
          knobOffsetOverride: _knobOffset,
          scale: widget.scale,
        ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: (d) => _startAt(d.localPosition),
      onPanUpdate: (d) => _updateTo(d.localPosition),
      onPanEnd: (_) => _reset(),
      onPanCancel: _reset,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (origin != null)
            Positioned(
              left: origin.dx - r,
              top: origin.dy - r,
              child: pad,
            )
          else
            Positioned(
              left: widget.restingLeft,
              bottom: widget.restingBottom,
              child: pad,
            ),
        ],
      ),
    );
  }
}
