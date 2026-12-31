import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/painter/painter_common.dart';
import 'package:idv_map_guides/painter/path_drawer.dart';
import 'package:idv_map_guides/painter/structure_label_painter.dart';

class WorldPainter extends CustomPainter {
  final World world;
  final GroundLayer layer;
  Set<Node> resources = const <Node>{};
  List<Node> path = [];
  List<Node> path2 = [];

  /// 每个资源点由哪位玩家领取：1 = 玩家一，2 = 玩家二，0 = 共用。
  Map<Node, int> resourceOwners = const <Node, int>{};
  PathStyle pathStyle = PathStyle.translucentOverpass;
  double pathReveal = 1.0;
  double? pathFlowPhase;
  StructureLabelResolver? labelOf;

  final int minX;
  final int maxX;
  final int minY;
  final int maxY;

  int get width => maxX - minX + 1;
  int get height => maxY - minY + 1;

  WorldPainter({
    required this.world,
    required this.layer,
    int? minX,
    int? maxX,
    int? minY,
    int? maxY,
    int padding = 1,
  }): minX = (minX ?? world.minX) - padding,
      maxX = (maxX ?? world.maxX) + padding,
      minY = (minY ?? world.minY) - padding,
      maxY = (maxY ?? world.maxY) + padding;

  factory WorldPainter.auto({
    required World world,
    required GroundLayer layer,
    int padding = 1,
  }) {
    int? contentMinX, contentMaxX, contentMinY, contentMaxY;
    for (int x = world.minX; x <= world.maxX; x++) {
      for (int y = world.minY; y <= world.maxY; y++) {
        final cell = world.cell(layer, x, y);
        if (cell != null && cell.structureId != null) {
          contentMinX = contentMinX == null ? x : min(contentMinX, x);
          contentMaxX = contentMaxX == null ? x : max(contentMaxX, x);
          contentMinY = contentMinY == null ? y : min(contentMinY, y);
          contentMaxY = contentMaxY == null ? y : max(contentMaxY, y);
        }
      }
    }
    return WorldPainter(
      world: world,
      layer: layer,
      minX: (contentMinX ?? world.minX) - padding,
      maxX: (contentMaxX ?? world.maxX) + padding,
      minY: (contentMinY ?? world.minY) - padding,
      maxY: (contentMaxY ?? world.maxY) + padding,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cellSize = min(size.width / width, size.height / height);
    drawBackground(canvas, width, height, cellSize);

    Offset pointOffset(double x, double y) =>
        Offset((x - minX) * cellSize, (maxY - y + 1) * cellSize);
    Rect cellRect(int x, int y) =>
        Rect.fromLTWH((x - minX) * cellSize, (maxY - y) * cellSize, cellSize, cellSize);

    paintLayerFills(canvas, world, layer, cellSize, pointOffset, cellRect);
    paintLayerOutlines(canvas, world, layer, cellSize, pointOffset);
    paintLayerCellEdges(canvas, world, layer, cellSize, cellRect, minX, maxX, minY, maxY);
    paintLayerCellDecorations(
      canvas, world, layer, cellSize, cellRect, minX, maxX, minY, maxY,
      shouldDrawResource: (x, y) => resources.contains(Node(layer, x, y)),
      drawResources: false,
    );
    paintLayerEntrances(canvas, world, layer, cellSize, cellRect, minX, maxX, minY, maxY, false);
    paintLayerStructureLabels(canvas, world, layer, cellSize, cellRect, labelOf: labelOf);

    // 归属外圈画在路线之下：路线从圈上压过，不会被圈遮断
    _paintResourceOwnerRings(canvas, cellSize, cellRect);

    paintRoutes(canvas, cellSize, [
      RouteLine(path: path2, color: path2Color, laneOrder: 2, player: 2),
      RouteLine(path: path, color: pathColor, laneOrder: 1, player: 1),
    ], layer, _cellCenter,
        style: pathStyle,
        reveal: pathReveal,
        flowPhase: pathFlowPhase,
        owners: resourceOwners);

    // 资源点最后绘制，避免被路线与 casing 遮挡
    paintLayerCellDecorations(
      canvas, world, layer, cellSize, cellRect, minX, maxX, minY, maxY,
      shouldDrawResource: (x, y) => resources.contains(Node(layer, x, y)),
      drawStairs: false,
    );

    // 归属角标压在资源点之上：颜色 + 数字 + 形状（1 圆、2 方）三重区分
    _paintResourceOwnerBadges(canvas, cellSize, cellRect);
  }

  Color _ownerColor(int owner) => switch (owner) {
    1 => pathColor,
    2 => path2Color,
    _ => pathMarkerColor,
  };

  /// 外圈紧贴资源点（半径 0.19 cell）：不会压到 ±0.14 cell 的车道；
  /// 非领取者那条线在资源格有断口，断口里正好露出这个圈。
  void _paintResourceOwnerRings(Canvas canvas, double cellSize, Rect Function(int, int) cellRect) {
    if (resourceOwners.isEmpty) return;
    for (final entry in resourceOwners.entries) {
      final node = entry.key;
      if (node.layer != layer) continue;
      final owner = entry.value;
      final center = cellRect(node.x, node.y).center;
      final ring = Paint()
        ..color = _ownerColor(owner).withValues(alpha: owner == 0 ? 0.55 : 0.95)
        ..style = PaintingStyle.stroke
        ..strokeWidth = cellSize * 0.05;
      canvas.drawCircle(center, cellSize * 0.19, ring);
    }
  }

  void _paintResourceOwnerBadges(Canvas canvas, double cellSize, Rect Function(int, int) cellRect) {
    if (resourceOwners.isEmpty) return;
    for (final entry in resourceOwners.entries) {
      final node = entry.key;
      if (node.layer != layer) continue;
      final owner = entry.value;
      if (owner == 0) continue;
      final rect = cellRect(node.x, node.y);
      final color = _ownerColor(owner);
      // 角标放在格子右上角，半径 0.18 cell：避开 ±0.14 cell 的车道
      final badgeCenter = Offset(rect.right - cellSize * 0.06, rect.top + cellSize * 0.06);
      final badgeRadius = cellSize * 0.18;
      final badgePaint = Paint()..color = color;
      if (owner == 2) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCircle(center: badgeCenter, radius: badgeRadius),
            Radius.circular(badgeRadius * 0.32),
          ),
          badgePaint,
        );
      } else {
        canvas.drawCircle(badgeCenter, badgeRadius, badgePaint);
      }
      _paintOwnerDigit(canvas, badgeCenter, cellSize, owner == 1 ? '1' : '2');
    }
  }

  void _paintOwnerDigit(Canvas canvas, Offset center, double cellSize, String digit) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: digit,
        style: TextStyle(
          color: const Color(0xFF07121B),
          fontSize: cellSize * 0.30,
          fontWeight: FontWeight.w800,
          fontFamily: 'Roboto',
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, center - Offset(textPainter.width / 2, textPainter.height / 2));
  }

  Offset _cellCenter(int x, int y, double cellSize) => Offset((x - minX + 0.5) * cellSize, (maxY - y + 0.5) * cellSize);

  @override
  bool shouldRepaint(covariant WorldPainter oldDelegate) {
    return oldDelegate.world != world ||
        oldDelegate.layer != layer ||
        oldDelegate.minX != minX ||
        oldDelegate.maxX != maxX ||
        oldDelegate.minY != minY ||
        oldDelegate.maxY != maxY ||
        !setEquals(oldDelegate.resources, resources) ||
        !listEquals(oldDelegate.path, path) ||
        !listEquals(oldDelegate.path2, path2) ||
        !mapEquals(oldDelegate.resourceOwners, resourceOwners) ||
        oldDelegate.pathStyle != pathStyle ||
        oldDelegate.pathReveal != pathReveal ||
        oldDelegate.pathFlowPhase != pathFlowPhase ||
        oldDelegate.labelOf != labelOf;
  }
}
