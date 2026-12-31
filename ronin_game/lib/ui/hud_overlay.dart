import 'package:flame/components.dart' show Vector2;
import 'package:material_ui/material_ui.dart';
import '../components/player/joystick_pad.dart';
import '../components/weapons/m4_rifle.dart';
import '../config/game_config.dart';
import '../game/ronin_game.dart';

/// Compact pixel-art HUD with weapon, dodge, reload, and focus icons,
/// animated press feedback, and cooldown overlays.
class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});

  final RoninGame game;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Top-left compact survival HUD panel
        Positioned(
          left: 14,
          top: 12,
          child: ValueListenableBuilder<int>(
            valueListenable: game.hudTick,
            builder: (context, _, _) {
              final m4 = game.m4Rifle;
              final katana = game.katana;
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
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // HP + Level + Kills row
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/icons/health.png',
                          width: 14,
                          height: 14,
                          filterQuality: FilterQuality.none,
                        ),
                        const SizedBox(width: 5),
                        SizedBox(
                          width: 82,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: hpFrac,
                              backgroundColor: const Color(0xFF1C2D33),
                              color: hpFrac > 0.35
                                  ? const Color(0xFFEF5350)
                                  : const Color(0xFFFF1744),
                              minHeight: 7,
                            ),
                          ),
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
                        const SizedBox(width: 8),
                        Text(
                          'K:${game.kills}',
                          style: const TextStyle(
                            color: Color(0xFFB2DFDB),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    // XP bar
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
                        SizedBox(
                          width: 148,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: game.xpProgress,
                              backgroundColor: const Color(0xFF1C2D33),
                              color: const Color(0xFF4DD0E1),
                              minHeight: 4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // M4 Ammo + Katana + Focus compact strip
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
                      const SizedBox(height: 5),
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
                    if (!katana.isReady) ...[
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 158,
                        child: LinearProgressIndicator(
                          value: 1.0 - katana.cooldownProgress,
                          backgroundColor: const Color(0xFF1C2D33),
                          color: const Color(0xFF4DB6AC),
                          minHeight: 3,
                        ),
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
          top: 12,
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
                return Container(
                  width: 240,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xCC1A0909),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE53935), width: 1.5),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        boss.active
                            ? 'CURSED GUARDIAN (${boss.phase.name.toUpperCase()})'
                            : 'COLLECT THE SHRINE BLADE!',
                        style: const TextStyle(
                          color: Color(0xFFFFCDD2),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                        ),
                      ),
                      if (boss.active) ...[
                        const SizedBox(height: 3),
                        LinearProgressIndicator(
                          value: (boss.health / boss.maxHealth).clamp(0.0, 1.0),
                          backgroundColor: Colors.white24,
                          color: const Color(0xFFE53935),
                          minHeight: 6,
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        // Top-right Pause icon button
        Positioned(
          right: 14,
          top: 12,
          child: GestureDetector(
            onTap: game.togglePause,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xBB09181D),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xAA3A6B6E), width: 1.5),
              ),
              child: Center(
                child: Image.asset(
                  'assets/icons/pause.png',
                  width: 20,
                  height: 20,
                  filterQuality: FilterQuality.none,
                ),
              ),
            ),
          ),
        ),
        // Left-side Joystick
        Positioned(
          left: 16,
          bottom: 16,
          child: JoystickPad(onChanged: game.setMoveInput),
        ),
        // Right-side Icon Combat Controls with cooldown & press feedback
        Positioned(
          right: 16,
          bottom: 16,
          child: ValueListenableBuilder<int>(
            valueListenable: game.hudTick,
            builder: (context, _, _) {
              final katana = game.katana;
              final player = game.player;
              final focusReady = game.isFocusReady;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _IconActionButton(
                        iconPath: 'assets/icons/focus.png',
                        size: 46,
                        accent: focusReady
                            ? const Color(0xFF42A5F5)
                            : const Color(0xFF1E4E79),
                        cooldownProgress: game.isFocusActive
                            ? (game.focusRemaining / GameConfig.focusDuration)
                            : (1.0 - game.focusChargeProgress),
                        highlight: focusReady || game.isFocusActive,
                        onTapDown: () => game.activateFocusMode(),
                      ),
                      const SizedBox(width: 8),
                      _IconActionButton(
                        iconPath: 'assets/icons/reload.png',
                        size: 44,
                        accent: const Color(0xFF4DB6AC),
                        cooldownProgress:
                            game.m4Rifle.isReloading ? game.m4Rifle.reloadProgress : 0.0,
                        onTapDown: () => game.triggerReload(),
                      ),
                      const SizedBox(width: 8),
                      _IconActionButton(
                        iconPath: 'assets/icons/katana.png',
                        size: 50,
                        accent: const Color(0xFF26A69A),
                        cooldownProgress: katana.cooldownProgress,
                        highlight: katana.isReady,
                        onTapDown: () => game.triggerKatana(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _IconActionButton(
                        iconPath: 'assets/icons/dodge.png',
                        size: 48,
                        accent: const Color(0xFF00ACC1),
                        cooldownProgress: player.dodgeCooldownProgress,
                        highlight: player.canDodge,
                        onTapDown: () => game.triggerDodge(),
                      ),
                      const SizedBox(width: 8),
                      _IconActionButton(
                        iconPath: 'assets/icons/m4.png',
                        size: 44,
                        accent: const Color(0xFF78909C),
                        cooldownProgress: 0.0,
                        onTapDown: () => game.triggerRifleMelee(),
                      ),
                      const SizedBox(width: 10),
                      _AimFireButton(
                        size: 64,
                        onFireChanged: game.setFiring,
                        onAimChanged: game.setAimInput,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _IconActionButton extends StatefulWidget {
  const _IconActionButton({
    required this.iconPath,
    required this.size,
    required this.accent,
    required this.cooldownProgress,
    required this.onTapDown,
    this.highlight = false,
  });

  final String iconPath;
  final double size;
  final Color accent;
  final double cooldownProgress;
  final VoidCallback onTapDown;
  final bool highlight;

  @override
  State<_IconActionButton> createState() => _IconActionButtonState();
}

class _IconActionButtonState extends State<_IconActionButton> {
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
        scale: _pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 70),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xCC0B1C22),
                  border: Border.all(
                    color: widget.highlight ? widget.accent : const Color(0x883A6B6E),
                    width: widget.highlight ? 2.2 : 1.5,
                  ),
                ),
              ),
              if (cd > 0)
                SizedBox(
                  width: widget.size - 4,
                  height: widget.size - 4,
                  child: CircularProgressIndicator(
                    value: 1.0 - cd,
                    strokeWidth: 3,
                    backgroundColor: const Color(0x44000000),
                    color: widget.accent,
                  ),
                ),
              Opacity(
                opacity: cd > 0.05 ? 0.55 : 1.0,
                child: Image.asset(
                  widget.iconPath,
                  width: widget.size * 0.52,
                  height: widget.size * 0.52,
                  filterQuality: FilterQuality.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Twin-stick Fire & Aim button with M4 icon: hold to fire, drag to aim independently
/// while moving (Project Zomboid aim-strafe style).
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
        duration: const Duration(milliseconds: 70),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _firing ? const Color(0xEEE65100) : const Color(0xCCBF360C),
            border: Border.all(
              color: _firing ? const Color(0xFFFFE082) : Colors.white70,
              width: 2.2,
            ),
          ),
          child: Center(
            child: Transform.translate(
              offset: _knob * 0.42,
              child: Image.asset(
                'assets/icons/m4.png',
                width: widget.size * 0.52,
                height: widget.size * 0.52,
                filterQuality: FilterQuality.none,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
