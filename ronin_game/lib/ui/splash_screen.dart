import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Full-screen pixel-art splash screen shown on startup while assets load.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.isReady,
    required this.onFinished,
  });

  final bool isReady;
  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _progress = 0.0;
  bool _minTimeDone = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!mounted) return;
      setState(() {
        _progress = (_progress + 0.025).clamp(0.0, widget.isReady ? 1.0 : 0.85);
        if (_progress >= 1.0 && !_minTimeDone) {
          _minTimeDone = true;
          _timer?.cancel();
          widget.onFinished();
        }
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
    final p = widget.isReady ? _progress : _progress.clamp(0.0, 0.85);
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/splash/ronin_splash.png',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.none,
        ),
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x33050E12),
                Color(0x00050E12),
                Color(0xCC050E12),
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
        ),
        SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text(
                'RONIN: HAUNTED SHRINE',
                style: TextStyle(
                  color: Color(0xFFFFE082),
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                  letterSpacing: 2.5,
                  shadows: [Shadow(color: Colors.black, offset: Offset(2, 2))],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: 240,
                height: 14,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: p,
                        child: Image.asset(
                          'assets/splash/splash_loading_fill.png',
                          width: 240,
                          height: 14,
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.none,
                        ),
                      ),
                    ),
                    Image.asset(
                      'assets/splash/splash_loading_frame.png',
                      width: 240,
                      height: 14,
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.none,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
            ],
          ),
        ),
      ],
    );
  }
}
