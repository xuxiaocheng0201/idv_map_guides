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

  /// 交叉断口：同一格子上竖直穿过与水平穿过相遇时，给先画的那条让出的空隙
  /// （cellSize 倍数，两侧各让出这么多，0 表示不断口）。
  ///
  /// 断口是几何断口——把线切成两段、中间留空，露出下方地图，不需要混合模式。
  final double crossingHalo;

  /// 资源归属断口：不是领取者的路线经过该资源格时让出的空隙
  /// （cellSize 倍数，两侧各让出这么多，0 表示不断口）。
  final double ownerHalo;

  /// 直角拐角的圆角半径（cellSize 倍数，0 表示保持直角）。
  ///
  /// 圆角会把拐角切进它自己所在的象限，因此同一个格子上两个不同方向的转弯
  /// 会自然分开，不再合成一个分不清来去的十字。
  final double cornerRadius;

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
    this.crossingHalo = 0.0,
    this.ownerHalo = 0.10,
    this.cornerRadius = 0.0,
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

  /// 半透明叠加 + 圆角拐弯 + 交叉断口（默认样式）。
  ///
  /// 圆角把 90° 拐弯收进它自己所在的象限，两个不同方向的转弯因此各自缩开；
  /// crossingHalo 只在同格「竖直直穿 × 水平直穿」时让先画的那条让出空隙。
  static const PathStyle translucentOverpass = PathStyle(
    opacity: 0.8,
    crossingHalo: 0.08,
    ownerHalo: 0.10,
    cornerRadius: 0.34,
  );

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
        other.flowAlpha == flowAlpha &&
        other.crossingHalo == crossingHalo &&
        other.ownerHalo == ownerHalo &&
        other.cornerRadius == cornerRadius;
  }

  @override
  int get hashCode => Object.hash(
        lineWidth, opacity, casingColor, casingWidth, cutCrossings, cutGap,
        glowSigma, glowAlpha, laneSpacing, arrowSize, arrowStrokeWidth,
        flowDash, flowPeriod, flowWidth, flowAlpha, crossingHalo, ownerHalo,
        cornerRadius,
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

  /// 这条路线属于哪位玩家（1 / 2）；0 表示无归属概念（单路线）。
  ///
  /// 用于资源归属绘制：不是领取者的路线在经过该资源格时会断开一小段。
  final int player;

  const RouteLine({required this.path, required this.color, this.laneOrder = 0, this.player = 0});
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


const int _armNorth = 1;
const int _armEast = 2;
const int _armSouth = 4;
const int _armWest = 8;
const int _armsVertical = _armNorth | _armSouth;
const int _armsHorizontal = _armEast | _armWest;

/// 路线在某个格子上的一次经过：由进入、离开两个方向构成的“臂”。
class _CellPass {
  final int routeIndex;
  final int polylineIndex;
  final int nodeIndex;
  final int arms;
  final Node node;
  final Offset point;

  const _CellPass(this.routeIndex, this.polylineIndex, this.nodeIndex, this.arms, this.node, this.point);

  bool get straightVertical => arms == _armsVertical;
  bool get straightHorizontal => arms == _armsHorizontal;
}

int _comparePassOrder(_CellPass a, _CellPass b) {
  if (a.routeIndex != b.routeIndex) return a.routeIndex.compareTo(b.routeIndex);
  if (a.polylineIndex != b.polylineIndex) return a.polylineIndex.compareTo(b.polylineIndex);
  return a.nodeIndex.compareTo(b.nodeIndex);
}

int _armBetween(Node from, Node to) {
  final dx = to.x - from.x;
  final dy = to.y - from.y;
  if (dx == 0 && dy == 0) return 0;
  if (dy.abs() >= dx.abs()) return dy > 0 ? _armNorth : _armSouth;
  return dx > 0 ? _armEast : _armWest;
}

int _armsAt(List<Node> nodes, int index) {
  var arms = 0;
  if (index > 0) arms |= _armBetween(nodes[index - 1], nodes[index]);
  if (index + 1 < nodes.length) arms |= _armBetween(nodes[index], nodes[index + 1]);
  return arms;
}

/// 一次竖直穿过与一次水平穿过互不相邻地遇见 → 需要立交断口。
bool _needsBridge(_CellPass lower, _CellPass upper) {
  if ((lower.arms & upper.arms) != 0) return false;
  return (lower.straightVertical && upper.straightHorizontal) ||
      (lower.straightHorizontal && upper.straightVertical);
}

/// 上层路线与 [lower] 的交点坐标（[lower] 只看紧邻该节点的两条线段）。
Offset? _crossingPoint(List<Offset> points, _CellPass lower, _CellPass upper) {
  final vertical = lower.straightVertical;
  final target = vertical ? upper.point.dy : upper.point.dx;
  for (int s = lower.nodeIndex - 1; s <= lower.nodeIndex; s++) {
    if (s < 0 || s + 1 >= points.length) continue;
    final a = points[s];
    final b = points[s + 1];
    final from = vertical ? a.dy : a.dx;
    final to = vertical ? b.dy : b.dx;
    if ((to - from).abs() < 1e-6) continue;
    final lo = math.min(from, to);
    final hi = math.max(from, to);
    if (target < lo - 1e-6 || target > hi + 1e-6) continue;
    return vertical ? Offset(a.dx, target) : Offset(target, a.dy);
  }
  return null;
}

/// 折线上离 [target] 最近的点的弧长位置。
double? _arcNearest(List<Offset> points, Offset target) {
  double best = double.infinity;
  double? arc;
  double acc = 0;
  for (int i = 0; i + 1 < points.length; i++) {
    final a = points[i];
    final b = points[i + 1];
    final v = b - a;
    final len = v.distance;
    if (len < 1e-6) continue;
    final d = target - a;
    final t = ((d.dx * v.dx + d.dy * v.dy) / (len * len)).clamp(0.0, 1.0);
    final closest = a + v * t;
    final dist = (closest - target).distance;
    if (dist < best - 1e-9) {
      best = dist;
      arc = acc + t * len;
    }
    acc += len;
  }
  return arc;
}

/// 把直角顶点削成小圆角（用两段二次贝塞尔近似成折线，便于后续按弧长切片）。
List<Offset> _roundCorners(List<Offset> points, double radius) {
  if (radius <= 0 || points.length < 3) return points;
  final out = <Offset>[points.first];
  for (int i = 1; i + 1 < points.length; i++) {
    final cur = points[i];
    final v1 = points[i - 1] - cur;
    final v2 = points[i + 1] - cur;
    final l1 = v1.distance;
    final l2 = v2.distance;
    if (l1 < 1e-6 || l2 < 1e-6) continue;
    final u1 = v1 / l1;
    final u2 = v2 / l2;
    final dot = u1.dx * u2.dx + u1.dy * u2.dy;
    // 直行（dot≈-1）和折返（dot≈1）都不做圆角
    if (dot < -0.999 || dot > 0.999) {
      out.add(cur);
      continue;
    }
    final r = math.min(radius, math.min(l1, l2) * 0.5);
    if (r < 1e-3) {
      out.add(cur);
      continue;
    }
    final t1 = cur + u1 * r;
    final t2 = cur + u2 * r;
    out.add(t1);
    for (int k = 1; k <= 2; k++) {
      final t = k / 3.0;
      final mt = 1 - t;
      out.add(t1 * (mt * mt) + cur * (2 * t * mt) + t2 * (t * t));
    }
    out.add(t2);
  }
  out.add(points.last);
  return out;
}

/// 弧长区间列表：总长度减去若干断口区间。
List<(double, double)> _visibleIntervals(double total, List<(double, double)> gaps) {
  if (total <= 1e-6) return const [];
  if (gaps.isEmpty) return [(0.0, total)];
  final sorted = [...gaps]..sort((a, b) => a.$1.compareTo(b.$1));
  final out = <(double, double)>[];
  double cursor = 0;
  for (final gap in sorted) {
    final s = math.max(0.0, gap.$1);
    final e = math.min(total, gap.$2);
    if (e <= s) continue;
    if (s > cursor) out.add((cursor, s));
    if (e > cursor) cursor = e;
  }
  if (cursor < total) out.add((cursor, total));
  return [for (final interval in out) if (interval.$2 - interval.$1 > 1e-6) interval];
}

bool _inGap(List<(double, double)> gaps, double arc) {
  for (final gap in gaps) {
    if (arc > gap.$1 && arc < gap.$2) return true;
  }
  return false;
}

List<List<Offset>> _sliceOutGaps(List<Offset> points, List<(double, double)> gaps) {
  if (points.length < 2) return const [];
  if (gaps.isEmpty) return [points];
  final total = _arcLength(points);
  final out = <List<Offset>>[];
  for (final (start, end) in _visibleIntervals(total, gaps)) {
    final slice = _sliceByArc(points, start, end);
    if (slice.length >= 2) out.add(slice);
  }
  return out;
}

/// 折线上弧长 [arc] 处的点与前进方向。
(Offset, Offset)? _sampleAtArc(List<Offset> points, double arc) {
  double acc = 0;
  for (int i = 0; i + 1 < points.length; i++) {
    final v = points[i + 1] - points[i];
    final len = v.distance;
    if (len < 1e-6) continue;
    if (acc + len >= arc) {
      final dir = v / len;
      return (points[i] + dir * (arc - acc), dir);
    }
    acc += len;
  }
  return null;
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
/// - 列表顺序即绘制顺序，靠后的路线显示在上层；[RouteLine.laneOrder] 决定车道次序（小者在上/左侧）；
/// - [owners] 给出每个资源点由哪位玩家领取，不属于自己的资源格会让出 [PathStyle.ownerHalo] 的断口。
void paintRoutes(
  Canvas canvas,
  double cellSize,
  List<RouteLine> routes,
  GroundLayer layer,
  Offset Function(int, int, double) cellCenter, {
  PathStyle style = PathStyle.darkCasing,
  double reveal = 1.0,
  double? flowPhase,
  Map<Node, int> owners = const <Node, int>{},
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

  // 3.5 交叉断口：同一个格子上，竖直穿过与水平穿过相遇时，让先画的那一条断开，
  // 后画的线从上面跨过——读起来就是立交，而不是糊成一团的十字。
  final crossingMarks = <List<List<Offset>>>[
    for (final geometry in geometries)
      [for (final _ in geometry.polylines) <Offset>[]],
  ];
  if (style.crossingHalo > 0) {
    final passesByCell = <(int, int), List<_CellPass>>{};
    for (int r = 0; r < geometries.length; r++) {
      final polylines = geometries[r].polylines;
      for (int p = 0; p < polylines.length; p++) {
        final nodes = polylines[p];
        for (int i = 0; i < nodes.length; i++) {
          final arms = _armsAt(nodes, i);
          if (arms == 0) continue;
          passesByCell.putIfAbsent((nodes[i].x, nodes[i].y), () => <_CellPass>[]).add(
            _CellPass(r, p, i, arms, nodes[i], routePoints[r][p][i]),
          );
        }
      }
    }
    for (final passes in passesByCell.values) {
      if (passes.length < 2) continue;
      passes.sort(_comparePassOrder);
      for (int k = 1; k < passes.length; k++) {
        for (int j = 0; j < k; j++) {
          final lower = passes[j];
          final upper = passes[k];
          if (!_needsBridge(lower, upper)) continue;
          final points = routePoints[lower.routeIndex][lower.polylineIndex];
          final mark = _crossingPoint(points, lower, upper);
          if (mark == null) continue;
          crossingMarks[lower.routeIndex][lower.polylineIndex].add(mark);
        }
      }
    }
  }

  // 3.5b 资源归属断口：该资源不是这条路线所属玩家的，就让出一点空隙，
  // 读起来是「这条线只是路过，不负责取」。领取者那条仍然实线压过去。
  final ownerMarks = <List<List<Offset>>>[
    for (final geometry in geometries) [for (final _ in geometry.polylines) <Offset>[]],
  ];
  if (style.ownerHalo > 0 && owners.isNotEmpty) {
    for (int r = 0; r < geometries.length; r++) {
      final player = geometries[r].line.player;
      if (player <= 0) continue;
      final polylines = geometries[r].polylines;
      for (int p = 0; p < polylines.length; p++) {
        final nodes = polylines[p];
        for (int i = 0; i < nodes.length; i++) {
          final owner = owners[nodes[i]];
          if (owner == null || owner == 0 || owner == player) continue;
          ownerMarks[r][p].add(routePoints[r][p][i]);
        }
      }
    }
  }

  // 3.6 圆角：把直角顶点削成小圆角。拐角切进它自己所在的象限，所以同一格子上
  // 两个不同方向的转弯会各自缩开，不会叠成一个分不清来去的十字。
  final drawnPoints = <List<List<Offset>>>[
    for (final polylines in routePoints)
      [
        for (final points in polylines) _roundCorners(points, cellSize * style.cornerRadius),
      ],
  ];

  // 3.7 把交叉点换算成圆角折线上的弧长断口
  final crossingGaps = <List<List<(double, double)>>>[
    for (final polylines in drawnPoints) [for (final _ in polylines) <(double, double)>[]],
  ];
  if (style.crossingHalo > 0) {
    final half = cellSize * (style.lineWidth * 0.5 + style.crossingHalo);
    for (int r = 0; r < crossingMarks.length; r++) {
      for (int p = 0; p < crossingMarks[r].length; p++) {
        final points = drawnPoints[r][p];
        for (final mark in crossingMarks[r][p]) {
          final arc = _arcNearest(points, mark);
          if (arc == null) continue;
          crossingGaps[r][p].add((arc - half, arc + half));
        }
      }
    }
  }

  // 3.8 归属断口换算成弧长区间
  if (style.ownerHalo > 0) {
    final half = cellSize * (style.lineWidth * 0.5 + style.ownerHalo);
    for (int r = 0; r < ownerMarks.length; r++) {
      for (int p = 0; p < ownerMarks[r].length; p++) {
        final points = drawnPoints[r][p];
        for (final mark in ownerMarks[r][p]) {
          final arc = _arcNearest(points, mark);
          if (arc == null) continue;
          crossingGaps[r][p].add((arc - half, arc + half));
        }
      }
    }
  }

  // 4. 按揭示进度截断
  final visiblePoints = <List<List<Offset>>>[
    for (final polylines in drawnPoints) _revealPolylines(polylines, reveal),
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
    _paintRoutesPlain(canvas, cellSize, geometries, visiblePoints, style, crossingGaps);
  }

  // 5. 流光：沿行进方向滚动的高亮虚线，只在已揭示的部分上运动
  if (flowPhase != null) {
    _drawFlow(canvas, cellSize, visiblePoints, [
      for (final geo in geometries) geo.line.color,
    ], style, flowPhase, crossingGaps);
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
  List<List<List<(double, double)>>> gaps,
) {
  for (int r = 0; r < geometries.length; r++) {
    final color = geometries[r].line.color;
    final polylines = visiblePoints[r];
    final paths = <Path>[];
    for (int p = 0; p < polylines.length; p++) {
      for (final slice in _sliceOutGaps(polylines[p], gaps[r][p])) {
        paths.add(_polylinePath(slice));
      }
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
    for (int p = 0; p < polylines.length; p++) {
      _drawArrows(canvas, polylines[p], gaps[r][p], cellSize, style, color);
    }
  }
}

/// 每条直线段只画一个箭头，落在段中点；中点落进断口时跳过。
void _drawArrows(
  Canvas canvas,
  List<Offset> points,
  List<(double, double)> gaps,
  double cellSize,
  PathStyle style,
  Color color,
) {
  double arc = 0;
  for (final run in _splitRuns(points)) {
    final runArc = _arcLength(run);
    final mid = arc + runArc / 2;
    arc += runArc;
    // 圆角会把一个直角切成几个很短的子段，太短的段不画箭头
    if (runArc < cellSize * 0.5 || _inGap(gaps, mid)) continue;
    final sample = _sampleAtArc(points, mid);
    if (sample == null) continue;
    _drawArrow(canvas, sample.$1, sample.$2, cellSize, style, color);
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
        final runArc = _arcLength(run);
        final sample = _sampleAtArc(run, runArc / 2);
        if (sample != null) {
          _drawArrow(canvas, sample.$1, sample.$2, cellSize, style, color);
        }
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

void _drawArrow(
  Canvas canvas,
  Offset at,
  Offset dir,
  double cellSize,
  PathStyle style,
  Color color,
) {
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
  List<List<List<(double, double)>>> gaps,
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
    for (int pi = 0; pi < routePoints[r].length; pi++) {
      final points = routePoints[r][pi];
      if (points.length < 2) continue;
      final total = _arcLength(points);
      if (total <= 1e-6) continue;
      for (final (from, to) in _visibleIntervals(total, gaps[r][pi])) {
        // 只把出发点往后挪整数个周期，亮段节奏与整体相位保持一致。
        double p = shift;
        if (from - p >= period) {
          p += ((from - p) / period).floor() * period;
        }
        for (; p < to; p += period) {
          final s = math.max(p, from);
          final e = math.min(p + dash, to);
          if (e - s <= 1e-6) continue;
          final slice = _sliceByArc(points, s, e);
          if (slice.length < 2) continue;
          canvas.drawPath(_polylinePath(slice), paint);
        }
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
