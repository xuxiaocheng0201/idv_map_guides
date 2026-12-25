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
  for (var i = 0; i < rotation.times(); i++) {
    current = _rotateOnce(current);
  }
  return RotatedCorridor(cells: current, originX: originX, originY: originY);
}

Map<Position, CellInfo> _rotateOnce(Map<Position, CellInfo> cells) {
  final minX = cells.keys.map((position) => position.x).reduce(min);
  final maxX = cells.keys.map((position) => position.x).reduce(max);
  final minY = cells.keys.map((position) => position.y).reduce(min);
  final width = maxX - minX + 1;

  final rotated = <Position, CellInfo>{};
  for (final entry in cells.entries) {
    final x = entry.key.x - minX;
    final y = entry.key.y - minY;
    rotated[Position(x: y, y: width - 1 - x)] = entry.value.rotation(Rotation.cw90);
  }
  return rotated;
}
