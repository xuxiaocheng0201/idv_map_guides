import 'dart:math' as math;
import 'dart:ui';

import 'package:idv_map_guides/core/data.dart';

const pathColor = Color(0xFF00EEFF);
const path2Color = Color(0xFFE066FF);
const pathStartColor = Color(0xFF00DD77);
const pathEndColor = Color(0xFFFF3399);
const pathMarkerColor = Color(0xFFFFFFFF);

// 以下尺寸均为 cellSize 的倍数
const double _markerRadius = 0.26;
const double _markerBorderWidth = 0.06;

/// 路线绘制样式。
class PathStyle {
  /// 主线宽度（cellSize 倍数）
  final double lineWidth;

  /// 主线不透明度
  final double opacity;

  /// 外描边颜色；为 null 时不画描边
  final Color? casingColor;

  /// 外描边宽度（cellSize 倍数）
  final double casingWidth;

  /// 交叉处是否在上层路线处给下层路线擦出断口（立交效果）
  final bool cutCrossings;

  /// 断口在主线（或描边）两侧额外留出的宽度（cellSize 倍数）
  final double cutGap;

  /// 柔光模糊半径（cellSize 倍数），0 表示不画柔光
  final double glowSigma;

  /// 柔光不透明度
  final double glowAlpha;

  /// 共用走廊的车道间距（cellSize 倍数）
  final double laneSpacing;

  /// 箭头大小（cellSize 倍数）
  final double arrowSize;

  /// 箭头线宽（cellSize 倍数）
  final double arrowStrokeWidth;

  /// 流光虚线段长度（cellSize 倍数）
  final double flowDash;

  /// 流光周期（cellSize 倍数），一个周期 = 一段亮线 + 一段间隔
  final double flowPeriod;

  /// 流光线宽（cellSize 倍数）
  final double flowWidth;

  /// 流光不透明度
  final double flowAlpha;

  const PathStyle({
    this.lineWidth = 0.12,
    this.opacity = 1.0,
    this.casingColor,
    this.casingWidth = 0.0,
    this.cutCrossings = false,
    this.cutGap = 0.05,
    this.glowSigma = 0.0,
    this.glowAlpha = 0.55,
    this.laneSpacing = 0.28,
    this.arrowSize = 0.28,
    this.arrowStrokeWidth = 0.075,
    this.flowDash = 0.55,
    this.flowPeriod = 1.80,
    this.flowWidth = 0.06,
    this.flowAlpha = 0.95,
  });

  /// 深色描边（阶段一使用的样式）
  static const PathStyle darkCasing = PathStyle(
    lineWidth: 0.10,
    casingColor: Color(0xFF0C151E),
    casingWidth: 0.20,
  );

  /// 纯色线
  static const PathStyle flat = PathStyle();

  /// 纯色线 + 断口
  static const PathStyle flatCut = PathStyle(cutCrossings: true);

  /// 柔光 + 断口
  static const PathStyle glowCut = PathStyle(
    lineWidth: 0.11,
    cutCrossings: true,
    glowSigma: 0.10,
    glowAlpha: 0.55,
  );

  /// 半透明轻描边 + 断口
  static const PathStyle lightCasingCut = PathStyle(
    lineWidth: 0.11,
    casingColor: Color(0x59000000),
    casingWidth: 0.17,
    cutCrossings: true,
  );

  /// 半透明叠加（不压断）
  static const PathStyle translucent = PathStyle(opacity: 0.8);

  @override
  bool operator ==(Object other) {
    return other is PathStyle &&
        other.lineWidth == lineWidth &&
        other.opacity == opacity &&
        other.casingColor == casingColor &&
        other.casingWidth == casingWidth &&
        other.cutCrossings == cutCrossings &&
        other.cutGap == cutGap &&
        other.glowSigma == glowSigma &&
        other.glowAlpha == glowAlpha &&
        other.laneSpacing == laneSpacing &&
        other.arrowSize == arrowSize &&
        other.arrowStrokeWidth == arrowStrokeWidth &&
        other.flowDash == flowDash &&
        other.flowPeriod == flowPeriod &&
        other.flowWidth == flowWidth &&
        other.flowAlpha == flowAlpha;
  }

  @override
  int get hashCode => Object.hash(
        lineWidth, opacity, casingColor, casingWidth, cutCrossings, cutGap,
        glowSigma, glowAlpha, laneSpacing, arrowSize, arrowStrokeWidth,
        flowDash, flowPeriod, flowWidth, flowAlpha,
      );
}

void _drawPathStart(Canvas canvas, Offset center, double cellSize, Color color, PathStyle style) {
  final radius = cellSize * _markerRadius;
  final haloColor = style.casingColor ?? const Color(0x59000000);
  final casingPaint = Paint()
    ..color = haloColor
    ..style = PaintingStyle.fill;
  final fillPaint = Paint()
    ..color = pathStartColor
    ..style = PaintingStyle.fill;
  final borderPaint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = cellSize * _markerBorderWidth;
  final innerPaint = Paint()
    ..color = pathMarkerColor
    ..style = PaintingStyle.fill;
  canvas.drawCircle(center, radius + cellSize * _markerBorderWidth, casingPaint);
  canvas.drawCircle(center, radius, fillPaint);
  canvas.drawCircle(center, radius, borderPaint);
  canvas.drawCircle(center, radius * 0.36, innerPaint);
}

void _drawPathEnd(Canvas canvas, Offset center, double cellSize, Color color, PathStyle style) {
  final radius = cellSize * _markerRadius;
  final haloColor = style.casingColor ?? const Color(0x59000000);
  final casingPaint = Paint()
    ..color = haloColor
    ..style = PaintingStyle.fill;
  final fillPaint = Paint()
    ..color = pathEndColor
    ..style = PaintingStyle.fill;
  final borderPaint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = cellSize * _markerBorderWidth;
  final innerPaint = Paint()
    ..color = pathMarkerColor
    ..style = PaintingStyle.fill;
  canvas.drawCircle(center, radius + cellSize * _markerBorderWidth, casingPaint);
  canvas.drawCircle(center, radius, fillPaint);
  canvas.drawCircle(center, radius, borderPaint);
  final side = radius * 0.8;
  canvas.drawRect(Rect.fromCenter(center: center, width: side, height: side), innerPaint);
}

/// 将完整的跨层路线，切成只连续出现在 [layer] 本层的若干路线段。
///
/// - 同层相邻移动的节点归入同一段；
/// - 传送等同层跳转（或从其他层回到本层）后，第一个本层节点作为新路段的起点保留，不会丢失；
/// - 本层节点之后紧邻的其他层节点（楼梯/洞口出口）补入当前路段末尾，使线段画到出口处。
List<List<Node>> splitPathPolylines(List<Node> path, GroundLayer layer) {
  final polylines = <List<Node>>[];
  List<Node>? current;
  Node? prevNode;
  void flush() {
    final c = current;
    if (c != null && c.isNotEmpty) polylines.add(c);
    current = null;
  }
  for (final node in path) {
    final nodeOnThisLayer = node.layer == layer;
    final isPlainMove = prevNode != null && (node.x - prevNode.x).abs() + (node.y - prevNode.y).abs() == 1;
    final isCrossLayerEntry = prevNode != null && prevNode.layer == layer && !nodeOnThisLayer && isPlainMove;
    if (nodeOnThisLayer) {
      final continues = current != null && prevNode != null && prevNode.layer == layer && isPlainMove;
      if (!continues) flush();
      (current ??= <Node>[]).add(node);
      prevNode = node;
    } else if (isCrossLayerEntry) {
      (current ??= <Node>[]).add(node);
      prevNode = node;
    } else {
      flush();
      prevNode = node;
    }
  }
  flush();
  return polylines;
}

/// 一条待绘制的路线。
class RouteLine {
  final List<Node> path;
  final Color color;

  /// 车道优先级：数值越小，在共用走廊中越靠上/左。
  /// 绘制顺序由传入列表的顺序决定，靠后的路线显示在上层。
  final int laneOrder;

  const RouteLine({required this.path, required this.color, this.laneOrder = 0});
}

class _PathSegment {
  final int routeIndex;
  final int polylineIndex;
  final int segmentIndex;

  /// 该线段是否沿 x 轴方向（水平）。
  final bool horizontal;

  /// 共用边分配到的车道偏移向量（像素）；未共用时为 [Offset.zero]。
  Offset offset = Offset.zero;

  _PathSegment(this.routeIndex, this.polylineIndex, this.segmentIndex, this.horizontal);
}

class _RouteGeometry {
  final RouteLine line;
  final List<List<Node>> polylines;
  final List<List<_PathSegment>> segments;

  _RouteGeometry(this.line, this.polylines, this.segments);
}

bool _cellLess((int, int) a, (int, int) b) {
  return a.$1 < b.$1 || (a.$1 == b.$1 && a.$2 < b.$2);
}

/// 同时绘制多条路线。
///
/// - 共用同一条边的路线会沿法线方向分配车道，不再叠在一起；
/// - [PathStyle.cutCrossings] 为 true 时，上层路线会在交叉处把下层路线擦出断口（透明断口，露出地图）；
/// - [PathStyle.cutCrossings] 为 false 且带描边时，后画路线的描边会盖住下层路线；
/// - 箭头按直线段降密，每段直线只画一个；
/// - [reveal] 为 0~1 的揭示进度，用于绘制动画；1 表示完整绘制；
/// - 列表顺序即绘制顺序，靠后的路线显示在上层；[RouteLine.laneOrder] 决定车道次序（小者在上/左侧）。
void paintRoutes(
  Canvas canvas,
  double cellSize,
  List<RouteLine> routes,
  GroundLayer layer,
  Offset Function(int, int, double) cellCenter, {
  PathStyle style = PathStyle.darkCasing,
  double reveal = 1.0,
  double? flowPhase,
}) {
  if (routes.isEmpty || cellSize <= 0 || reveal <= 0) return;

  // 1. 拆出本层折线，并为每条边建立线段记录
  final geometries = <_RouteGeometry>[];
  for (int r = 0; r < routes.length; r++) {
    final route = routes[r];
    final polylines = route.path.isEmpty ? const <List<Node>>[] : splitPathPolylines(route.path, layer);
    final segments = <List<_PathSegment>>[];
    for (int p = 0; p < polylines.length; p++) {
      final nodes = polylines[p];
      final list = <_PathSegment>[];
      for (int s = 0; s + 1 < nodes.length; s++) {
        list.add(_PathSegment(r, p, s, nodes[s].y == nodes[s + 1].y));
      }
      segments.add(list);
    }
    geometries.add(_RouteGeometry(route, polylines, segments));
  }

  // 2. 统计每条边被哪些线段共用，并给共用边分配车道偏移
  final edgeUsages = <((int, int), (int, int)), List<_PathSegment>>{};
  for (final geo in geometries) {
    for (int p = 0; p < geo.polylines.length; p++) {
      final nodes = geo.polylines[p];
      for (int s = 0; s + 1 < nodes.length; s++) {
        final a = (nodes[s].x, nodes[s].y);
        final b = (nodes[s + 1].x, nodes[s + 1].y);
        if (a == b) continue;
        final key = _cellLess(a, b) ? (a, b) : (b, a);
        edgeUsages.putIfAbsent(key, () => <_PathSegment>[]).add(geo.segments[p][s]);
      }
    }
  }
  for (final entry in edgeUsages.entries) {
    final usages = entry.value;
    if (usages.length < 2) continue;
    final horizontal = entry.key.$1.$2 == entry.key.$2.$2;
    final normal = horizontal ? const Offset(0, 1) : const Offset(1, 0);
    usages.sort((x, y) {
      final a = geometries[x.routeIndex].line.laneOrder;
      final b = geometries[y.routeIndex].line.laneOrder;
      if (a != b) return a.compareTo(b);
      if (x.routeIndex != y.routeIndex) return x.routeIndex.compareTo(y.routeIndex);
      if (x.polylineIndex != y.polylineIndex) return x.polylineIndex.compareTo(y.polylineIndex);
      return x.segmentIndex.compareTo(y.segmentIndex);
    });
    final n = usages.length;
    for (int k = 0; k < n; k++) {
      final t = (k - (n - 1) / 2) * style.laneSpacing * cellSize;
      usages[k].offset = normal * t;
    }
  }

  // 3. 计算每个节点的最终绘制位置
  final routePoints = <List<List<Offset>>>[];
  for (final geo in geometries) {
    final pointsByPolyline = <List<Offset>>[];
    for (int p = 0; p < geo.polylines.length; p++) {
      final nodes = geo.polylines[p];
      final segments = geo.segments[p];
      final points = <Offset>[];
      for (int i = 0; i < nodes.length; i++) {
        final incoming = i > 0 ? segments[i - 1].offset : Offset.zero;
        final outgoing = i < segments.length ? segments[i].offset : Offset.zero;
        Offset offset;
        if (incoming == Offset.zero || outgoing == Offset.zero) {
          offset = incoming + outgoing;
        } else if (segments[i - 1].horizontal == segments[i].horizontal) {
          // 直行穿过共用段：两侧车道一致，取平均以平滑车道数量变化
          offset = (incoming + outgoing) / 2;
        } else {
          // 共用段内转弯：把拐角切成斜角，保持两条车道平行
          offset = incoming + outgoing;
        }
        points.add(cellCenter(nodes[i].x, nodes[i].y, cellSize) + offset);
      }
      pointsByPolyline.add(points);
    }
    routePoints.add(pointsByPolyline);
  }

  // 4. 按揭示进度截断
  final visiblePoints = <List<List<Offset>>>[
    for (final polylines in routePoints) _revealPolylines(polylines, reveal),
  ];

  // 起终点标记位置（用完整坐标，避免随动画抖动）
  final startMarkers = <(Offset, Color)>[];
  final endMarkers = <(Offset, Color)>[];
  for (int r = 0; r < geometries.length; r++) {
    final route = geometries[r].line;
    final points = routePoints[r];
    if (points.isEmpty) continue;
    if (route.path.first.layer == layer && points.first.isNotEmpty) {
      startMarkers.add((points.first.first, route.color));
    }
    if (route.path.last.layer == layer && points.last.isNotEmpty && reveal >= 1) {
      endMarkers.add((points.last.last, route.color));
    }
  }

  if (style.cutCrossings) {
    _paintRoutesWithCut(canvas, cellSize, geometries, visiblePoints, style);
  } else {
    _paintRoutesPlain(canvas, cellSize, geometries, visiblePoints, style);
  }

  // 5. 流光：沿行进方向滚动的高亮虚线，只在已揭示的部分上运动
  if (flowPhase != null) {
    _drawFlow(canvas, cellSize, visiblePoints, [
      for (final geo in geometries) geo.line.color,
    ], style, flowPhase);
  }

  // 6. 起终点标记画在最上层，边框使用路线颜色以便区分玩家
  for (final (center, color) in startMarkers) {
    _drawPathStart(canvas, center, cellSize, color, style);
  }
  for (final (center, color) in endMarkers) {
    _drawPathEnd(canvas, center, cellSize, color, style);
  }
}

void _paintRoutesPlain(
  Canvas canvas,
  double cellSize,
  List<_RouteGeometry> geometries,
  List<List<List<Offset>>> visiblePoints,
  PathStyle style,
) {
  for (int r = 0; r < geometries.length; r++) {
    final color = geometries[r].line.color;
    final polylines = visiblePoints[r];
    final paths = <Path>[];
    for (final points in polylines) {
      if (points.length < 2) continue;
      paths.add(_polylinePath(points));
    }
    if (style.glowSigma > 0) {
      final glowPaint = _glowPaint(cellSize, style, color);
      for (final path in paths) {
        canvas.drawPath(path, glowPaint);
      }
    }
    if (style.casingColor != null && style.casingWidth > 0) {
      final casingPaint = _casingPaint(cellSize, style);
      for (final path in paths) {
        canvas.drawPath(path, casingPaint);
      }
    }
    final linePaint = _linePaint(cellSize, style, color);
    for (final path in paths) {
      canvas.drawPath(path, linePaint);
    }
    for (final points in polylines) {
      for (final run in _splitRuns(points)) {
        _drawArrowOnRun(canvas, run, cellSize, style, color);
      }
    }
  }
}

void _paintRoutesWithCut(
  Canvas canvas,
  double cellSize,
  List<_RouteGeometry> geometries,
  List<List<List<Offset>>> visiblePoints,
  PathStyle style,
) {
  final bounds = _boundsOf(visiblePoints, cellSize, style);
  if (bounds.isEmpty) return;
  // 路线画进独立图层：BlendMode.clear 只擦除下层路线，露出下方真实地图
  canvas.saveLayer(bounds, Paint());
  final cutWidth = cellSize * (math.max(style.casingWidth, style.lineWidth) + style.cutGap * 2);
  final cutPaint = Paint()
    ..blendMode = BlendMode.clear
    ..style = PaintingStyle.stroke
    ..strokeWidth = cutWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  var firstRun = true;
  for (int r = 0; r < geometries.length; r++) {
    final color = geometries[r].line.color;
    for (final points in visiblePoints[r]) {
      for (final run in _splitRuns(points)) {
        final path = _polylinePath(run);
        if (!firstRun) {
          canvas.drawPath(path, cutPaint);
        }
        firstRun = false;
        if (style.glowSigma > 0) {
          canvas.drawPath(path, _glowPaint(cellSize, style, color));
        }
        if (style.casingColor != null && style.casingWidth > 0) {
          canvas.drawPath(path, _casingPaint(cellSize, style));
        }
        canvas.drawPath(path, _linePaint(cellSize, style, color));
        _drawArrowOnRun(canvas, run, cellSize, style, color);
      }
    }
  }
  canvas.restore();
}

Paint _glowPaint(double cellSize, PathStyle style, Color color) {
  return Paint()
    ..color = color.withValues(alpha: style.glowAlpha)
    ..style = PaintingStyle.stroke
    ..strokeWidth = cellSize * style.lineWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, cellSize * style.glowSigma);
}

Paint _casingPaint(double cellSize, PathStyle style) {
  return Paint()
    ..color = style.casingColor!
    ..style = PaintingStyle.stroke
    ..strokeWidth = cellSize * style.casingWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
}

Paint _linePaint(double cellSize, PathStyle style, Color color) {
  return Paint()
    ..color = color.withValues(alpha: style.opacity)
    ..style = PaintingStyle.stroke
    ..strokeWidth = cellSize * style.lineWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
}

Path _polylinePath(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (int i = 1; i < points.length; i++) {
    path.lineTo(points[i].dx, points[i].dy);
  }
  return path;
}

Rect _boundsOf(List<List<List<Offset>>> routePoints, double cellSize, PathStyle style) {
  double minX = double.infinity, minY = double.infinity;
  double maxX = -double.infinity, maxY = -double.infinity;
  for (final polylines in routePoints) {
    for (final points in polylines) {
      for (final p in points) {
        if (p.dx < minX) minX = p.dx;
        if (p.dy < minY) minY = p.dy;
        if (p.dx > maxX) maxX = p.dx;
        if (p.dy > maxY) maxY = p.dy;
      }
    }
  }
  if (minX > maxX) return Rect.zero;
  final margin = cellSize * (math.max(style.casingWidth, style.lineWidth) / 2 + style.cutGap + style.glowSigma * 3 + 1.0);
  return Rect.fromLTRB(minX - margin, minY - margin, maxX + margin, maxY + margin);
}

List<List<Offset>> _revealPolylines(List<List<Offset>> polylines, double fraction) {
  if (fraction >= 1) return polylines;
  if (fraction <= 0) return const <List<Offset>>[];
  double total = 0;
  for (final pts in polylines) {
    for (int i = 0; i + 1 < pts.length; i++) {
      total += (pts[i + 1] - pts[i]).distance;
    }
  }
  if (total <= 1e-6) return polylines;
  double remain = total * fraction;
  final result = <List<Offset>>[];
  for (final pts in polylines) {
    if (pts.isEmpty) continue;
    if (remain <= 0) break;
    final out = <Offset>[pts.first];
    for (int i = 0; i + 1 < pts.length; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      final len = (b - a).distance;
      if (len < 1e-6) continue;
      if (remain >= len) {
        out.add(b);
        remain -= len;
      } else {
        out.add(a + (b - a) * (remain / len));
        remain = 0;
        break;
      }
    }
    if (out.length >= 2) result.add(out);
  }
  return result;
}

/// 把折线按“连续同向”切成若干直线段。
List<List<Offset>> _splitRuns(List<Offset> points) {
  final runs = <List<Offset>>[];
  if (points.length < 2) return runs;
  int start = 0;
  Offset? runDir;
  for (int s = 0; s + 1 < points.length; s++) {
    final v = points[s + 1] - points[s];
    if (v.distance < 1e-6) continue;
    final dir = v / v.distance;
    if (runDir == null) {
      runDir = dir;
      start = s;
    } else if ((dir - runDir).distance > 1e-3) {
      runs.add(points.sublist(start, s + 1));
      start = s;
      runDir = dir;
    }
  }
  runs.add(points.sublist(start));
  return runs;
}

void _drawArrowOnRun(
  Canvas canvas,
  List<Offset> run,
  double cellSize,
  PathStyle style,
  Color color,
) {
  if (run.length < 2) return;
  double total = 0;
  for (int s = 0; s + 1 < run.length; s++) {
    total += (run[s + 1] - run[s]).distance;
  }
  if (total < 1e-6) return;
  final target = total / 2;
  double acc = 0;
  Offset? at;
  Offset? dir;
  for (int s = 0; s + 1 < run.length; s++) {
    final a = run[s];
    final b = run[s + 1];
    final v = b - a;
    final len = v.distance;
    if (len < 1e-6) continue;
    if (acc + len >= target) {
      dir = v / len;
      at = a + dir * (target - acc);
      break;
    }
    acc += len;
  }
  if (at == null || dir == null) return;
  final arrowSize = cellSize * style.arrowSize;
  final normal = Offset(-dir.dy, dir.dx);
  final tip = at + dir * (arrowSize * 0.5);
  final back = tip - dir * arrowSize;
  final left = back + normal * (arrowSize * 0.5);
  final right = back - normal * (arrowSize * 0.5);
  final path = Path()
    ..moveTo(left.dx, left.dy)
    ..lineTo(tip.dx, tip.dy)
    ..lineTo(right.dx, right.dy);
  if (style.casingColor != null && style.casingWidth > 0) {
    final arrowCasingPaint = Paint()
      ..color = style.casingColor!
      ..style = PaintingStyle.stroke
      ..strokeWidth = cellSize * (style.arrowStrokeWidth + style.casingWidth - style.lineWidth)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, arrowCasingPaint);
  }
  final colorPaint = Paint()
    ..color = color.withValues(alpha: style.opacity)
    ..style = PaintingStyle.stroke
    ..strokeWidth = cellSize * style.arrowStrokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  canvas.drawPath(path, colorPaint);
}

double _arcLength(List<Offset> points) {
  double total = 0;
  for (int i = 0; i + 1 < points.length; i++) {
    total += (points[i + 1] - points[i]).distance;
  }
  return total;
}

/// 取出折线上弧长区间 [start, end] 的子折线。
List<Offset> _sliceByArc(List<Offset> points, double start, double end) {
  final out = <Offset>[];
  if (end <= start) return out;
  double acc = 0;
  for (int i = 0; i + 1 < points.length; i++) {
    final a = points[i];
    final b = points[i + 1];
    final len = (b - a).distance;
    if (len < 1e-6) continue;
    final segStart = acc;
    final segEnd = acc + len;
    acc = segEnd;
    if (segEnd <= start) continue;
    if (segStart >= end) break;
    final from = (math.max(start, segStart) - segStart) / len;
    final to = (math.min(end, segEnd) - segStart) / len;
    if (out.isEmpty) out.add(a + (b - a) * from);
    out.add(a + (b - a) * to);
  }
  return out;
}


/// 沿路线滚动的流光：周期性亮段，相位 [phase] 从 0 走到 1 时正好移动一个周期。
void _drawFlow(
  Canvas canvas,
  double cellSize,
  List<List<List<Offset>>> routePoints,
  List<Color> colors,
  PathStyle style,
  double phase,
) {
  final period = cellSize * style.flowPeriod;
  if (period <= 1e-6) return;
  final dash = cellSize * style.flowDash;
  final strokeWidth = cellSize * style.flowWidth;
  // 相位取模后落在 (-period, 0]：相位增大时偏移量增大，亮段沿路线前进方向滑动；
  // 起点前的负偏移让亮段从路线开始处平滑滑入，而不是凭空出现。
  final shift = (phase % 1.0) * period - period;
  for (int r = 0; r < routePoints.length; r++) {
    final base = colors[r];
    final lit = Color.alphaBlend(const Color(0xCCFFFFFF), base);
    final paint = Paint()
      ..color = lit.withValues(alpha: style.flowAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final points in routePoints[r]) {
      if (points.length < 2) continue;
      final total = _arcLength(points);
      if (total <= 1e-6) continue;
      for (double p = shift; p < total; p += period) {
        final s = math.max(p, 0.0);
        final e = math.min(p + dash, total);
        if (e - s <= 1e-6) continue;
        final slice = _sliceByArc(points, s, e);
        if (slice.length < 2) continue;
        canvas.drawPath(_polylinePath(slice), paint);
      }
    }
  }
}


void paintPath(
  Canvas canvas,
  double cellSize,
  List<Node> path,
  GroundLayer layer,
  Offset Function(int, int, double) cellCenter,
  Color color,
) {
  if (path.isEmpty || cellSize <= 0) return;
  paintRoutes(canvas, cellSize, [RouteLine(path: path, color: color)], layer, cellCenter);
}
