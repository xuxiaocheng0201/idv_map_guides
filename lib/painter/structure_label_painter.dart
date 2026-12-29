import 'package:flutter/rendering.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/painter/painter_common.dart';

typedef StructureLabelResolver = String? Function(String typeName);

const Color _structureLabelColor = Color(0xFFFFFFFF);
const Color _structureLabelShadowColor = Color(0xCC000000);
const double _structureLabelMaxScale = 1.15;
const double _structureLabelMinFontSize = 4.0;
const double _structureLabelPaddingScale = 0.22;
const double _structureLabelVerticalAspect = 1.6;

/// 在结构内部绘制结构名。
///
/// 只绘制 [labelOf] 返回非空名称的结构；文字排在结构内最大的轴对齐矩形中，
/// 高瘦矩形里的纯中文名称改为逐字竖排
void paintLayerStructureLabels(
  Canvas canvas,
  World world,
  GroundLayer layer,
  double cellSize,
  CellRectFn cellRect, {
  StructureLabelResolver? labelOf,
  Rect? clip,
}) {
  if (labelOf == null || cellSize <= 0) return;
  if (clip != null) {
    canvas.save();
    canvas.clipRect(clip);
  }
  for (final placed in world.structures.values) {
    if (placed.layer != layer) continue;
    if (placed.structure.isCorridor) continue;
    final label = labelOf(placed.structure.name);
    if (label == null || label.isEmpty) continue;
    _paintStructureLabel(canvas, placed, label, cellSize, cellRect);
  }
  if (clip != null) canvas.restore();
}

void _paintStructureLabel(
  Canvas canvas,
  PlacedStructure placed,
  String label,
  double cellSize,
  CellRectFn cellRect,
) {
  final cells = <(int, int)>{
    for (final position in placed.placedCells) (position.x, position.y),
  };
  if (cells.isEmpty) return;

  final rectangle = _largestInscribedRectangle(cells);
  if (rectangle == null) return;

  final rect = Rect.fromPoints(
    cellRect(rectangle.x, rectangle.y + rectangle.height - 1).topLeft,
    cellRect(rectangle.x + rectangle.width - 1, rectangle.y).bottomRight,
  );
  final padding = cellSize * _structureLabelPaddingScale;
  final maxWidth = rect.width - padding * 2;
  final maxHeight = rect.height - padding * 2;
  if (maxWidth <= 0 || maxHeight <= 0) return;

  final vertical =
      _isCjkOnly(label) &&
      rect.height > rect.width * _structureLabelVerticalAspect;
  final text = vertical
      ? label.runes.map(String.fromCharCode).join('\n')
      : label;
  final maxFontSize = cellSize * _structureLabelMaxScale;

  TextPainter layout(double fontSize) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: _structureLabelColor,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          height: 1.05,
          shadows: [
            Shadow(
              color: _structureLabelShadowColor,
              blurRadius: fontSize * 0.18,
              offset: Offset(0, fontSize * 0.05),
            ),
          ],
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    painter.layout(maxWidth: maxWidth);
    return painter;
  }

  bool fits(TextPainter painter) {
    if (painter.height > maxHeight + 0.01) return false;
    for (final line in painter.computeLineMetrics()) {
      if (line.width > maxWidth + 0.01) return false;
    }
    return true;
  }

  TextPainter? chosen;
  double? chosenFontSize;
  final atMax = layout(maxFontSize);
  if (fits(atMax)) {
    chosen = atMax;
    chosenFontSize = maxFontSize;
  } else {
    double low = _structureLabelMinFontSize;
    double high = maxFontSize;
    while (high - low > 0.2) {
      final mid = (low + high) / 2;
      final candidate = layout(mid);
      if (fits(candidate)) {
        low = mid;
        chosen = candidate;
        chosenFontSize = mid;
      } else {
        high = mid;
      }
    }
  }
  if (chosen == null ||
      chosenFontSize == null ||
      chosenFontSize < _structureLabelMinFontSize) {
    return;
  }

  chosen.paint(
    canvas,
    Offset(
      rect.center.dx - chosen.width / 2,
      rect.center.dy - chosen.height / 2,
    ),
  );
}

bool _isCjkOnly(String text) =>
    text.isNotEmpty &&
    text.runes.every((rune) => rune >= 0x3400 && rune <= 0x9FFF);

/// 求单元格集合内面积最大的轴对齐矩形（直方图法）
({int x, int y, int width, int height})? _largestInscribedRectangle(
  Set<(int, int)> cells,
) {
  var minX = cells.first.$1, maxX = minX;
  var minY = cells.first.$2, maxY = minY;
  for (final (x, y) in cells) {
    if (x < minX) minX = x;
    if (x > maxX) maxX = x;
    if (y < minY) minY = y;
    if (y > maxY) maxY = y;
  }

  final columns = maxX - minX + 1;
  final heights = List<int>.filled(columns, 0);
  final stack = <int>[];
  var bestArea = 0;
  var bestX = 0, bestY = 0, bestWidth = 0, bestHeight = 0;

  for (var y = minY; y <= maxY; y++) {
    for (var i = 0; i < columns; i++) {
      heights[i] = cells.contains((minX + i, y)) ? heights[i] + 1 : 0;
    }
    stack.clear();
    for (var i = 0; i <= columns; i++) {
      final currentHeight = i == columns ? 0 : heights[i];
      while (stack.isNotEmpty && heights[stack.last] > currentHeight) {
        final height = heights[stack.removeLast()];
        final left = stack.isEmpty ? 0 : stack.last + 1;
        final width = i - left;
        final area = width * height;
        if (area > bestArea) {
          bestArea = area;
          bestX = minX + left;
          bestY = y - height + 1;
          bestWidth = width;
          bestHeight = height;
        }
      }
      if (i < columns) stack.add(i);
    }
  }

  if (bestArea == 0) return null;
  return (x: bestX, y: bestY, width: bestWidth, height: bestHeight);
}
