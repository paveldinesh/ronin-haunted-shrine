import 'package:flame/components.dart' show Vector2;
import 'package:material_ui/material_ui.dart';
import '../components/player/joystick_pad.dart';
import '../components/weapons/m4_rifle.dart';
import '../config/game_config.dart';
import '../game/ronin_game.dart';

/// In-game HUD: health, ammo, reload indicator, katana cooldown,
/// focus charge meter, level/XP bar, boss health bar, pause button, and controls.
class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});

  final RoninGame game;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Top-left stats panel
        Positioned(
          left: 16,
          top: 14,
          child: ValueListenableBuilder<int>(
            valueListenable: game.hudTick,
            builder: (context, _, _) {
              final m4 = game.m4Rifle;
              final katana = game.katana;
              final player = game.player;
              final spawner = game.zombieSpawner;
              final stageLabel = switch (m4.reloadStage) {
                ReloadStage.magOut => 'MAG OUT',
                ReloadStage.magIn => 'MAG IN',
                ReloadStage.boltRelease => 'BOLT',
                ReloadStage.none => '',
              };
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xAA0E2329),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0x884DB6AC)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'HP: ${player.health.toInt()}/${player.maxHealth.toInt()}  |  LVL: ${game.level}  |  KILLS: ${game.kills}  |  ZOMBIES: ${spawner.activeCount}',
                      style: const TextStyle(
                        color: Color(0xFFE0F2F1),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'XP ',
                          style: TextStyle(
                            color: Color(0xFF4DD0E1),
                            fontSize: 10,
                            fontFamily: 'monospace',
                          ),
                        ),
                        SizedBox(
                          width: 118,
                          child: LinearProgressIndicator(
                            value: game.xpProgress,
                            backgroundColor: Colors.white24,
                            color: const Color(0xFF4DD0E1),
                            minHeight: 4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'M4: ${m4.ammoInMag}/${m4.magSize} (RES ${m4.reserveAmmo})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'KATANA ',
                          style: TextStyle(
                            color: Color(0xFF80CBC4),
                            fontSize: 10,
                            fontFamily: 'monospace',
                          ),
                        ),
                        SizedBox(
                          width: 88,
                          child: LinearProgressIndicator(
                            value: 1.0 - katana.cooldownProgress,
                            backgroundColor: Colors.white24,
                            color: katana.isReady
                                ? const Color(0xFF80CBC4)
                                : const Color(0x884DB6AC),
                            minHeight: 5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          game.isFocusActive
                              ? 'FOCUS ${game.focusRemaining.toStringAsFixed(1)}s '
                              : 'FOCUS ${game.focusCharge}/${GameConfig.focusKillsRequired} ',
                          style: const TextStyle(
                            color: Color(0xFF64B5F6),
                            fontSize: 10,
                            fontFamily: 'monospace',
                          ),
                        ),
                        SizedBox(
                          width: 78,
                          child: LinearProgressIndicator(
                            value: game.isFocusActive
                                ? (game.focusRemaining / GameConfig.focusDuration)
                                : game.focusChargeProgress,
                            backgroundColor: Colors.white24,
                            color: game.isFocusReady || game.isFocusActive
                                ? const Color(0xFF42A5F5)
                                : const Color(0x881E88E5),
                            minHeight: 5,
                          ),
                        ),
                      ],
                    ),
                    if (m4.isReloading) ...[
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 140,
                        child: LinearProgressIndicator(
                          value: m4.reloadProgress,
                          backgroundColor: Colors.white24,
                          color: const Color(0xFF4DB6AC),
                          minHeight: 5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'RELOADING: $stageLabel',
                        style: const TextStyle(
                          color: Color(0xFF80CBC4),
                          fontSize: 10,
                          fontFamily: 'monospace',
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
          top: 14,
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
                  width: 260,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xCC1A0909),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE53935)),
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
        // Top-right Pause button
        Positioned(
          right: 16,
          top: 14,
          child: GestureDetector(
            onTap: game.togglePause,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xAA0E2329),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0x884DB6AC)),
              ),
              child: const Text(
                'PAUSE',
                style: TextStyle(
                  color: Color(0xFFE0F2F1),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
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
        // Right-side combat buttons
        Positioned(
          right: 16,
          bottom: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: game.hudTick,
                    builder: (context, _, _) {
                      return _ActionButton(
                        label: 'FOCUS',
                        size: 46,
                        color: game.isFocusReady
                            ? const Color(0xEE1565C0)
                            : const Color(0x661565C0),
                        onTapDown: () => game.activateFocusMode(),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    label: 'RELOAD',
                    size: 44,
                    color: const Color(0xAA143138),
                    onTapDown: () => game.triggerReload(),
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    label: 'KATANA',
                    size: 50,
                    color: const Color(0xCC00695C),
                    onTapDown: () => game.triggerKatana(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _ActionButton(
                    label: 'DODGE',
                    size: 48,
                    color: const Color(0xCC00838F),
                    onTapDown: () => game.triggerDodge(),
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    label: 'MELEE',
                    size: 44,
                    color: const Color(0xAA263238),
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
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.size,
    required this.color,
    required this.onTapDown,
  });

  final String label;
  final double size;
  final Color color;
  final VoidCallback onTapDown;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => onTapDown(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: Colors.white70, width: 2),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

/// Twin-stick Fire & Aim button: hold to fire, drag to aim independently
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
    setState(() => _knob = Offset.zero);
    widget.onFireChanged(false);
    widget.onAimChanged(Vector2.zero());
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (d) {
        widget.onFireChanged(true);
        _updateAim(d.localPosition);
      },
      onPanUpdate: (d) => _updateAim(d.localPosition),
      onPanEnd: (_) => _end(),
      onPanCancel: _end,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xCCE65100),
          border: Border.all(color: Colors.white70, width: 2),
        ),
        child: Center(
          child: Transform.translate(
            offset: _knob * 0.45,
            child: const Text(
              'FIRE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
