import 'dart:math';

import 'package:idv_map_guides/core/data.dart';

class RotatedCorridor {
  final Map<Position, CellInfo> cells;
  final int originX;
  final int originY;

  const RotatedCorridor({
    required this.cells,
    required this.originX,
    required this.originY,
  });
}

RotatedCorridor rotateCorridorCells({
  required Map<Position, CellInfo> cells,
  required int originX,
  required int originY,
  required Rotation rotation,
}) {
  var current = Map<Position, CellInfo>.of(cells);
  var x = originX;
  var y = originY;
  for (var i = 0; i < rotation.times(); i++) {
    final result = _rotateOnce(current);
    current = result.cells;
    x += result.dx;
    y += result.dy;
  }
  return RotatedCorridor(cells: current, originX: x, originY: y);
}

({Map<Position, CellInfo> cells, int dx, int dy}) _rotateOnce(Map<Position, CellInfo> cells) {
  final minX = cells.keys.map((position) => position.x).reduce(min);
  final maxX = cells.keys.map((position) => position.x).reduce(max);
  final minY = cells.keys.map((position) => position.y).reduce(min);
  final maxY = cells.keys.map((position) => position.y).reduce(max);
  final width = maxX - minX + 1;

  final rotated = <Position, CellInfo>{};
  for (final entry in cells.entries) {
    final x = entry.key.x - minX;
    final y = entry.key.y - minY;
    rotated[Position(x: y, y: width - 1 - x)] = entry.value.rotation(Rotation.cw90);
  }

  final dx = ((minX + maxX + minY - maxY) / 2).round();
  final dy = ((minX + minY + maxY - maxX) / 2).round();
  return (cells: rotated, dx: dx, dy: dy);
}
