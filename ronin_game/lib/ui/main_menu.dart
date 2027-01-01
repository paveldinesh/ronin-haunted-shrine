import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Main menu screen with 3-layer parallax shrine background, gold-trimmed title plate,
/// and pixel-art PLAY / CONTINUE / SETTINGS / BACK buttons.
class MainMenu extends StatefulWidget {
  const MainMenu({
    super.key,
    required this.isReady,
    this.loadError,
    required this.rainEnabled,
    required this.reduceFlashes,
    required this.hasActiveRun,
    required this.onStart,
    required this.onStartSurvival,
    required this.onOpenScores,
    required this.onReplayIntro,
    required this.onContinue,
    required this.onToggleRain,
    required this.onToggleReduceFlashes,
    required this.onOpenCustomLayout,
  });

  final bool isReady;
  final String? loadError;
  final bool rainEnabled;
  final bool reduceFlashes;
  final bool hasActiveRun;
  final VoidCallback onStart;
  final VoidCallback onStartSurvival;
  final VoidCallback onOpenScores;
  final VoidCallback onReplayIntro;
  final VoidCallback onContinue;
  final VoidCallback onToggleRain;
  final VoidCallback onToggleReduceFlashes;
  final VoidCallback onOpenCustomLayout;

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  bool _showSettings = false;
  double _phase = 0;
  Offset _pointerOffset = Offset.zero;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!mounted || widget.reduceFlashes) return;
      setState(() {
        _phase += 0.016;
        // Smoothly ease pointer offset back toward center
        _pointerOffset = Offset.lerp(_pointerOffset, Offset.zero, 0.04)!;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseDx = widget.reduceFlashes
        ? 0.0
        : math.sin(_phase) * 18.0 + _pointerOffset.dx;
    final baseDy = widget.reduceFlashes
        ? 0.0
        : math.cos(_phase * 0.7) * 5.0 + _pointerOffset.dy;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanUpdate: widget.reduceFlashes
          ? null
          : (d) {
              setState(() {
                _pointerOffset = Offset(
                  (_pointerOffset.dx + d.delta.dx * 0.35).clamp(-22.0, 22.0),
                  (_pointerOffset.dy + d.delta.dy * 0.25).clamp(-10.0, 10.0),
                );
              });
            },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 3-layer parallax background (sky -> shrine -> foreground)
          _ParallaxLayer(
            path: 'assets/menu/menu_bg_sky.png',
            offsetX: baseDx * 0.2,
            offsetY: baseDy * 0.2,
          ),
          _ParallaxLayer(
            path: 'assets/menu/menu_bg_shrine.png',
            offsetX: baseDx * 0.55,
            offsetY: baseDy * 0.55,
          ),
          _ParallaxLayer(
            path: 'assets/menu/menu_bg_foreground.png',
            offsetX: baseDx,
            offsetY: baseDy,
          ),
          Container(color: const Color(0x44050E12)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: _showSettings ? _buildSettings() : _buildMain(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMain() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(
              'assets/menu/menu_title_plate.png',
              width: 340,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
            ),
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'RONIN',
                  style: TextStyle(
                    color: Color(0xFFFFE082),
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                    letterSpacing: 3.0,
                    shadows: [
                      Shadow(color: Colors.black, offset: Offset(2, 2)),
                    ],
                  ),
                ),
                Text(
                  'HAUNTED SHRINE',
                  style: TextStyle(
                    color: Color(0xFFE0F2F1),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                    letterSpacing: 2.0,
                    shadows: [
                      Shadow(color: Colors.black, offset: Offset(1, 1)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (widget.loadError != null) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'LOAD ERROR: ${widget.loadError}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFFF8A80),
                fontSize: 10,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
        _PixelMenuButton(
          label: widget.isReady ? 'STANDARD' : 'LOADING...',
          normalPath: 'assets/buttons/btn_play_normal.png',
          pressedPath: 'assets/buttons/btn_play_pressed.png',
          disabledPath: 'assets/buttons/btn_play_disabled.png',
          enabled: widget.isReady,
          onTap: widget.onStart,
        ),
        const SizedBox(height: 8),
        _PixelMenuButton(
          label: 'SURVIVAL',
          normalPath: 'assets/buttons/btn_play_normal.png',
          pressedPath: 'assets/buttons/btn_play_pressed.png',
          disabledPath: 'assets/buttons/btn_play_disabled.png',
          enabled: widget.isReady,
          onTap: widget.onStartSurvival,
        ),
        const SizedBox(height: 8),
        _PixelMenuButton(
          label: 'CONTINUE',
          normalPath: 'assets/buttons/btn_continue_normal.png',
          pressedPath: 'assets/buttons/btn_continue_pressed.png',
          disabledPath: 'assets/buttons/btn_continue_disabled.png',
          enabled: widget.hasActiveRun,
          onTap: widget.onContinue,
        ),
        const SizedBox(height: 8),
        _PixelMenuButton(
          label: 'BEST SCORES',
          normalPath: 'assets/buttons/btn_settings_normal.png',
          pressedPath: 'assets/buttons/btn_settings_pressed.png',
          disabledPath: 'assets/buttons/btn_settings_disabled.png',
          enabled: true,
          onTap: widget.onOpenScores,
        ),
        const SizedBox(height: 8),
        _PixelMenuButton(
          label: 'REPLAY INTRO',
          normalPath: 'assets/buttons/btn_settings_normal.png',
          pressedPath: 'assets/buttons/btn_settings_pressed.png',
          disabledPath: 'assets/buttons/btn_settings_disabled.png',
          enabled: true,
          onTap: widget.onReplayIntro,
        ),
        const SizedBox(height: 8),
        _PixelMenuButton(
          label: 'SETTINGS',
          normalPath: 'assets/buttons/btn_settings_normal.png',
          pressedPath: 'assets/buttons/btn_settings_pressed.png',
          disabledPath: 'assets/buttons/btn_settings_disabled.png',
          enabled: true,
          onTap: () => setState(() => _showSettings = true),
        ),
      ],
    );
  }

  Widget _buildSettings() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 340),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        image: const DecorationImage(
          image: AssetImage('assets/panels/pause_panel.png'),
          fit: BoxFit.fill,
          filterQuality: FilterQuality.none,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'SETTINGS',
            style: TextStyle(
              color: Color(0xFFFFE082),
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          _SettingsToggleRow(
            iconPath: 'assets/icons/rain.png',
            label: widget.rainEnabled ? 'RAIN EFFECTS: ON' : 'RAIN EFFECTS: OFF',
            onTap: widget.onToggleRain,
          ),
          const SizedBox(height: 8),
          _SettingsToggleRow(
            iconPath: 'assets/icons/settings.png',
            label: widget.reduceFlashes ? 'REDUCE FLASHES: ON' : 'REDUCE FLASHES: OFF',
            onTap: widget.onToggleReduceFlashes,
          ),
          const SizedBox(height: 8),
          _SettingsToggleRow(
            iconPath: 'assets/icons/dodge.png',
            label: 'CUSTOM BUTTON LAYOUT',
            onTap: widget.onOpenCustomLayout,
          ),
          const SizedBox(height: 14),
          _PixelMenuButton(
            label: 'BACK',
            normalPath: 'assets/buttons/btn_back_normal.png',
            pressedPath: 'assets/buttons/btn_back_pressed.png',
            disabledPath: 'assets/buttons/btn_back_disabled.png',
            enabled: true,
            onTap: () => setState(() => _showSettings = false),
          ),
        ],
      ),
    );
  }
}

class _ParallaxLayer extends StatelessWidget {
  const _ParallaxLayer({
    required this.path,
    required this.offsetX,
    required this.offsetY,
  });

  final String path;
  final double offsetX;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(offsetX, offsetY),
      child: Transform.scale(
        scale: 1.12,
        child: Image.asset(
          path,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.none,
        ),
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  const _SettingsToggleRow({
    required this.iconPath,
    required this.label,
    required this.onTap,
  });

  final String iconPath;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xAA0A1A20),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF4DB6AC)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              iconPath,
              width: 18,
              height: 18,
              filterQuality: FilterQuality.none,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFE0F2F1),
                fontSize: 12,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PixelMenuButton extends StatefulWidget {
  const _PixelMenuButton({
    required this.label,
    required this.normalPath,
    required this.pressedPath,
    required this.disabledPath,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final String normalPath;
  final String pressedPath;
  final String disabledPath;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_PixelMenuButton> createState() => _PixelMenuButtonState();
}

class _PixelMenuButtonState extends State<_PixelMenuButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final asset = !widget.enabled
        ? widget.disabledPath
        : (_pressed ? widget.pressedPath : widget.normalPath);

    return GestureDetector(
      onTapDown: widget.enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onTap();
            }
          : null,
      onTapCancel: () => setState(() => _pressed = false),
      child: SizedBox(
        width: 196,
        height: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(
              asset,
              width: 196,
              height: 44,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.none,
            ),
            Text(
              widget.label,
              style: TextStyle(
                color: widget.enabled ? const Color(0xFFFFF8E1) : Colors.white38,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
                letterSpacing: 1.5,
                shadows: const [
                  Shadow(color: Colors.black, offset: Offset(1, 1)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
