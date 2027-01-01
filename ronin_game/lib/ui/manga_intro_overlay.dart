import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

/// Persists whether the first-launch manga intro has been seen.
class IntroStorage {
  IntroStorage({String? storagePath})
      : _storagePath =
            storagePath ?? '${Directory.systemTemp.path}/ronin_intro_seen.json';

  final String _storagePath;

  bool hasSeenIntro() {
    try {
      final f = File(_storagePath);
      if (!f.existsSync()) return false;
      final decoded = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      return decoded['seen'] == true;
    } catch (_) {
      return false;
    }
  }

  void markIntroSeen() {
    try {
      File(_storagePath).writeAsStringSync(jsonEncode({'seen': true}));
    } catch (_) {}
  }
}

class _MangaPanel {
  const _MangaPanel({
    required this.title,
    required this.caption,
    required this.bgAsset,
    required this.accent,
  });

  final String title;
  final String caption;
  final String bgAsset;
  final Color accent;
}

const List<_MangaPanel> _storyPanels = [
  _MangaPanel(
    title: '01 / AMBUSH AT COVER',
    caption: 'The extraction mission went wrong. Heavy fire pinned the squad behind broken stone cover.',
    bgAsset: 'assets/menu/menu_bg_sky.png',
    accent: Color(0xFFFF7043),
  ),
  _MangaPanel(
    title: '02 / INTO THE NIGHT',
    caption: 'Outnumbered and cut off, the ronin broke cover and ran into the rain-soaked forest.',
    bgAsset: 'assets/menu/menu_bg_shrine.png',
    accent: Color(0xFF4DD0E1),
  ),
  _MangaPanel(
    title: '03 / THE PURSUIT',
    caption: 'Footsteps echoed through the mist. His suppressed M4 was running dry.',
    bgAsset: 'assets/menu/menu_bg_foreground.png',
    accent: Color(0xFF80CBC4),
  ),
  _MangaPanel(
    title: '04 / THE FALLEN SAMURAI',
    caption: 'Beneath a flickering stone lantern, he found a samurai kneeling in the mud.',
    bgAsset: 'assets/menu/menu_bg_shrine.png',
    accent: Color(0xFFFFD54F),
  ),
  _MangaPanel(
    title: '05 / A SILENT OATH',
    caption: 'With his final breath, the samurai pointed toward the cursed torii on the hill.',
    bgAsset: 'assets/menu/menu_bg_sky.png',
    accent: Color(0xFFFFB74D),
  ),
  _MangaPanel(
    title: '06 / THE KATANA',
    caption: 'The ronin picked up the samurai\'s katana — steel to answer what bullets could not.',
    bgAsset: 'assets/weapons/katana.png',
    accent: Color(0xFF4DD0E1),
  ),
  _MangaPanel(
    title: '07 / HAUNTED SHRINE',
    caption: 'Under the crimson moon, the ronin reached the shrine gates. The dead began to rise.',
    bgAsset: 'assets/menu/menu_bg_foreground.png',
    accent: Color(0xFFEF5350),
  ),
];

/// Skippable 7-panel manga-style intro shown on first launch or via Replay.
class MangaIntroOverlay extends StatefulWidget {
  const MangaIntroOverlay({
    super.key,
    required this.onFinished,
  });

  final VoidCallback onFinished;

  @override
  State<MangaIntroOverlay> createState() => _MangaIntroOverlayState();
}

class _MangaIntroOverlayState extends State<MangaIntroOverlay> {
  int _index = 0;

  void _next() {
    if (_index + 1 >= _storyPanels.length) {
      widget.onFinished();
    } else {
      setState(() => _index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final panel = _storyPanels[_index];
    final isLast = _index == _storyPanels.length - 1;
    return Container(
      color: const Color(0xFF050A0E),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0B141A),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 2.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        panel.title,
                        style: TextStyle(
                          color: panel.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          letterSpacing: 1.2,
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onFinished,
                        child: const Text(
                          'SKIP >>',
                          style: TextStyle(
                            color: Color(0xFFB2DFDB),
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Manga panel frame
                  Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFF091217),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: 0.72,
                          child: Image.asset(
                            panel.bgAsset,
                            fit: panel.bgAsset.contains('katana.png')
                                ? BoxFit.contain
                                : BoxFit.cover,
                            filterQuality: FilterQuality.none,
                          ),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            color: Colors.black87,
                            child: Text(
                              '${_index + 1} / ${_storyPanels.length}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Manga caption box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: Text(
                      panel.caption,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: _next,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: panel.accent,
                        foregroundColor: Colors.black,
                      ),
                      child: Text(
                        isLast ? 'ENTER THE SHRINE' : 'NEXT PANEL',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
