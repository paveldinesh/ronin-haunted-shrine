import 'dart:typed_data';

import 'package:flame/components.dart';
import '../config/game_config.dart';

/// Shared zero-allocation BFS flow field for routing 100+ zombies around
/// shrine walls and statues toward the player.
class FlowField {
  FlowField({
    this.cols = GameConfig.worldTilesX,
    this.rows = GameConfig.worldTilesY,
    this.tileSize = GameConfig.tileSize,
  })  : blocked = Uint8List(cols * rows),
        _dist = Int32List(cols * rows),
        _dirX = Float32List(cols * rows),
        _dirY = Float32List(cols * rows),
        _queue = Int32List(cols * rows);

  final int cols;
  final int rows;
  final double tileSize;

  final Uint8List blocked;
  final Int32List _dist;
  final Float32List _dirX;
  final Float32List _dirY;
  final Int32List _queue;

  int _lastGoalTileX = -1;
  int _lastGoalTileY = -1;

  bool isBlockedTile(int tx, int ty) {
    if (tx < 0 || ty < 0 || tx >= cols || ty >= rows) return true;
    return blocked[ty * cols + tx] != 0;
  }

  void setBlockedTile(int tx, int ty, bool isBlocked) {
    if (tx < 0 || ty < 0 || tx >= cols || ty >= rows) return;
    blocked[ty * cols + tx] = isBlocked ? 1 : 0;
  }

  bool isBlockedWorld(double wx, double wy) {
    final tx = (wx / tileSize).floor();
    final ty = (wy / tileSize).floor();
    return isBlockedTile(tx, ty);
  }

  /// Recomputes the flow field only when the player moves to a new tile.
  void updateGoal(Vector2 goalWorldPos, {bool force = false}) {
    final gx = (goalWorldPos.x / tileSize).floor().clamp(0, cols - 1);
    final gy = (goalWorldPos.y / tileSize).floor().clamp(0, rows - 1);
    if (!force && gx == _lastGoalTileX && gy == _lastGoalTileY) {
      return;
    }
    _lastGoalTileX = gx;
    _lastGoalTileY = gy;

    const int inf = 0x3FFFFFFF;
    _dist.fillRange(0, _dist.length, inf);
    _dirX.fillRange(0, _dirX.length, 0);
    _dirY.fillRange(0, _dirY.length, 0);

    final goalIdx = gy * cols + gx;
    if (blocked[goalIdx] != 0) return;

    int head = 0;
    int tail = 0;
    _dist[goalIdx] = 0;
    _queue[tail++] = goalIdx;

    // 4-neighbor BFS for clean corner-safe distances
    while (head < tail) {
      final idx = _queue[head++];
      final cx = idx % cols;
      final cy = idx ~/ cols;
      final nextDist = _dist[idx] + 1;

      if (cx > 0) {
        final n = idx - 1;
        if (blocked[n] == 0 && _dist[n] > nextDist) {
          _dist[n] = nextDist;
          _queue[tail++] = n;
        }
      }
      if (cx + 1 < cols) {
        final n = idx + 1;
        if (blocked[n] == 0 && _dist[n] > nextDist) {
          _dist[n] = nextDist;
          _queue[tail++] = n;
        }
      }
      if (cy > 0) {
        final n = idx - cols;
        if (blocked[n] == 0 && _dist[n] > nextDist) {
          _dist[n] = nextDist;
          _queue[tail++] = n;
        }
      }
      if (cy + 1 < rows) {
        final n = idx + cols;
        if (blocked[n] == 0 && _dist[n] > nextDist) {
          _dist[n] = nextDist;
          _queue[tail++] = n;
        }
      }
    }

    // Compute normalized flow vectors pointing to the lowest-distance neighbor
    for (int ty = 0; ty < rows; ty++) {
      for (int tx = 0; tx < cols; tx++) {
        final idx = ty * cols + tx;
        if (blocked[idx] != 0 || _dist[idx] >= inf) continue;

        int bestDist = _dist[idx];
        int bestDx = 0;
        int bestDy = 0;

        for (int dy = -1; dy <= 1; dy++) {
          for (int dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final nx = tx + dx;
            final ny = ty + dy;
            if (nx < 0 || ny < 0 || nx >= cols || ny >= rows) continue;
            final nIdx = ny * cols + nx;
            if (blocked[nIdx] != 0) continue;
            // Prevent diagonal corner-cutting through walls
            if (dx != 0 && dy != 0) {
              if (blocked[ty * cols + nx] != 0 || blocked[ny * cols + tx] != 0) {
                continue;
              }
            }
            if (_dist[nIdx] < bestDist) {
              bestDist = _dist[nIdx];
              bestDx = dx;
              bestDy = dy;
            }
          }
        }

        if (bestDx != 0 || bestDy != 0) {
          final len = (bestDx != 0 && bestDy != 0) ? 1.41421356237 : 1.0;
          _dirX[idx] = bestDx / len;
          _dirY[idx] = bestDy / len;
        }
      }
    }
  }

  /// Writes the flow direction at [worldPos] into [outDir] without allocating.
  void sampleDirection(Vector2 worldPos, Vector2 outDir) {
    final tx = (worldPos.x / tileSize).floor().clamp(0, cols - 1);
    final ty = (worldPos.y / tileSize).floor().clamp(0, rows - 1);
    final idx = ty * cols + tx;
    outDir.setValues(_dirX[idx], _dirY[idx]);
  }
}
