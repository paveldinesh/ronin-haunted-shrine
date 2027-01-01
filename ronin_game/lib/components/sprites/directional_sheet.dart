import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Image;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';

/// Cached sprite manifest loaded from `assets/sprite_manifest.json`.
class SpriteManifest {
  SpriteManifest._(this._animations);

  final Map<String, Map<String, dynamic>> _animations;

  static Future<SpriteManifest> load() async {
    final raw = await rootBundle.loadString('assets/sprite_manifest.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final anims = decoded['animations'] as Map<String, dynamic>;
    final typed = <String, Map<String, dynamic>>{};
    for (final entry in anims.entries) {
      typed[entry.key] = entry.value as Map<String, dynamic>;
    }
    return SpriteManifest._(typed);
  }

  Map<String, dynamic>? operator [](String key) => _animations[key];
}

/// Helper for slicing 8-direction sprite sheets matching `sprite_manifest.json`
/// (`directionOrder: ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]`).
class DirectionalSheet {
  DirectionalSheet._();

  /// Maps a 2D direction vector to row index 0..7 (`S, SW, W, NW, N, NE, E, SE`).
  static int directionRow(Vector2 dir) {
    if (dir.length2 == 0) return 0; // S
    final deg = math.atan2(dir.y, dir.x) * 180.0 / math.pi;
    final shifted = ((deg - 90.0) % 360.0 + 360.0) % 360.0;
    return ((shifted + 22.5) ~/ 45.0) % 8;
  }

  /// Loads 8 [SpriteAnimation]s from [manifest] using metadata dimensions,
  /// frame counts, durations, and loop flags (no hardcoded frame counts).
  static Future<List<SpriteAnimation>> loadFromManifest(
    FlameGame game,
    SpriteManifest manifest,
    String key, {
    bool? overrideLoop,
  }) async {
    final meta = manifest[key];
    if (meta == null) {
      throw ArgumentError('Missing animation key in sprite_manifest.json: $key');
    }

    var assetPath = meta['path'] as String;
    if (assetPath.startsWith('assets/')) {
      assetPath = assetPath.substring('assets/'.length);
    }
    final frameW = (meta['frameWidth'] as num).toDouble();
    final frameH = (meta['frameHeight'] as num).toDouble();
    final columns = (meta['columns'] as num).toInt();
    final rows = (meta['rows'] as num).toInt();
    final stepTime = (meta['frameDurationMs'] as num).toDouble() / 1000.0;
    final loop = overrideLoop ?? (meta['loop'] as bool? ?? true);

    final image = await game.images.load(assetPath);
    final size = Vector2(frameW, frameH);

    return List<SpriteAnimation>.generate(8, (row) {
      final safeRow = row < rows ? row : 0;
      return SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: columns,
          stepTime: stepTime,
          textureSize: size,
          texturePosition: Vector2(0, safeRow * frameH),
          loop: loop,
        ),
      );
    }, growable: false);
  }

  /// Loads a single-row [SpriteAnimation] from a multi-animation sprite sheet
  /// (e.g. `characters/ronin_ghost_64px.png` or `characters/medieval_zombie_64px.png`).
  static SpriteAnimation loadRowFromImage(
    Image image, {
    required int row,
    required int frames,
    required double fps,
    required bool loop,
    double frameWidth = 64.0,
    double frameHeight = 64.0,
  }) {
    return SpriteAnimation.fromFrameData(
      image,
      SpriteAnimationData.sequenced(
        amount: frames,
        stepTime: 1.0 / fps,
        textureSize: Vector2(frameWidth, frameHeight),
        texturePosition: Vector2(0, row * frameHeight),
        loop: loop,
      ),
    );
  }

  /// Loads specific column indices [cols] from a single [row] of a sprite sheet.
  static SpriteAnimation loadColsFromImage(
    Image image, {
    required int row,
    required List<int> cols,
    required double fps,
    required bool loop,
    double frameWidth = 64.0,
    double frameHeight = 64.0,
  }) {
    final stepTime = 1.0 / fps;
    final srcSize = Vector2(frameWidth, frameHeight);
    final frameData = cols
        .map(
          (col) => SpriteAnimationFrameData(
            srcPosition: Vector2(col * frameWidth, row * frameHeight),
            srcSize: srcSize,
            stepTime: stepTime,
          ),
        )
        .toList(growable: false);
    return SpriteAnimation.fromFrameData(
      image,
      SpriteAnimationData(frameData, loop: loop),
    );
  }
}
