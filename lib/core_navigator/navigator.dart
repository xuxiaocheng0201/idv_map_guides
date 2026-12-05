import 'dart:math';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:comparators/comparators.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_navigator/graph.dart';
import 'package:idv_map_guides/core_navigator/serde.dart';
import 'package:squadron/squadron.dart';

import 'navigator.activator.g.dart';

part 'navigator.freezed.dart';
part 'navigator.worker.g.dart';

@freezed
abstract class KeyResource with _$KeyResource {
  KeyResource._();
  factory KeyResource({
    required Node position,
    required Node transport,
  }) = _KeyResource;
}

extension NodeIdentify on Node {
  String get identify => '${layer.index}.$x.$y';
}

@freezed
abstract class NavigateWeights with _$NavigateWeights {
  const NavigateWeights._();

  const factory NavigateWeights({
    /// 关键资源已取得（或地图没有关键资源）时的普通移动
    @Default(1) int normalWeight,
    /// 关键资源尚未取得时的移动，越大越倾向于先拿关键资源
    @Default(1) int keyResourceWeight,
    /// 双人模式下，队友在关键资源点等待时的移动
    @Default(1) int waitingWeight,
  }) = _NavigateWeights;

  String get identify => '$normalWeight/$keyResourceWeight/$waitingWeight';

  NavigateWeights normalized() => NavigateWeights(
    normalWeight: max(1, normalWeight),
    keyResourceWeight: max(1, keyResourceWeight),
    waitingWeight: max(1, waitingWeight),
  );

  int get minimumWeight => min(normalWeight, min(keyResourceWeight, waitingWeight));
}

@freezed
abstract class NavigateArguments with _$NavigateArguments {
  NavigateArguments._();
  factory NavigateArguments({
    required Node start,
    required Set<Node> resources,
    required Set<Node> exits,
    KeyResource? keyResource,
    @Default(<(Node, Node), int>{}) Map<(Node, Node), int> entranceLinks,
    @Default(NavigateWeights()) NavigateWeights weights,
  }) = _NavigateArguments;

  String get identify =>
      '${start.identify}'
      '/${resources.sorted(Comparable.compare).map((node) => node.identify).join(',')}'
      '/${exits.sorted(Comparable.compare).map((node) => node.identify).join(",")}'
      '/${keyResource == null ? 'null' : '${keyResource!.position.identify},${keyResource!.transport.identify}'}'
      '/${entranceLinks.entries.sorted(compareSequentially([
        compare<MapEntry<(Node, Node), int>>((e) => e.key.$1),
        compare<MapEntry<(Node, Node), int>>((e) => e.key.$2),
      ])).map((e) => '${e.key.$1.identify},${e.key.$2.identify},${e.value}').join('|')}'
      '/${weights.identify}';
}

/// 不可变的有序 [int] 集合，预计算 hashCode
/// 作为 A* 状态字段被反复哈希/比较时，比 [Set<int>] 快得多
class ResourceSet {
  final List<int> _items; // 严格升序、长度固定、外部不可改
  final int _hash;
  ResourceSet._(this._items, this._hash);

  static final ResourceSet empty = ResourceSet._(const <int>[], 0);
  factory ResourceSet.singleton(int x) {
    final items = <int>[x];
    return ResourceSet._(items, Object.hashAll(items));
  }
  factory ResourceSet.unsafeSorted(List<int> sorted) {
    assert(sorted.isSorted(Comparable.compare));
    return ResourceSet._(sorted, Object.hashAll(sorted));
  }

  /// 返回包含 [x] 的新集合；若已包含则返回 this
  ResourceSet add(int x) {
    final i = _lowerBound(x);
    if (i < _items.length && _items[i] == x) return this;
    final len = _items.length;
    final next = List<int>.filled(len + 1, 0, growable: false);
    for (int j = 0; j < i; j++) {
      next[j] = _items[j];
    }
    next[i] = x;
    for (int j = i; j < len; j++) {
      next[j + 1] = _items[j];
    }
    return ResourceSet._(next, Object.hashAll(next));
  }
  /// 返回包含原集合与 [elements] 中所有元素的新集合；
  /// 若没有新增任何元素，则返回 this。
  ResourceSet addAll(Iterable<int> elements) {
    final toAdd = elements.toSet().sorted(Comparable.compare);
    if (toAdd.isEmpty) return this;
    final n = _items.length;
    final m = toAdd.length;
    final next = <int>[];
    int i = 0, j = 0;
    while (i < n && j < m) {
      final a = _items[i];
      final b = toAdd[j];
      if (a < b) {
        next.add(a);
        i++;
      } else if (a > b) {
        next.add(b);
        j++;
      } else {
        next.add(a);
        i++;
        j++;
      }
    }
    while (i < n) {
      next.add(_items[i++]);
    }
    while (j < m) {
      next.add(toAdd[j++]);
    }
    if (next.length == n) return this;
    return ResourceSet._(next, Object.hashAll(next));
  }

  bool contains(int x) {
    final i = _lowerBound(x);
    return i < _items.length && _items[i] == x;
  }

  int get length => _items.length;

  int _lowerBound(int x) {
    int lo = 0;
    int hi = _items.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_items[mid] < x) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  @override
  int get hashCode => _hash;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ResourceSet) return false;
    if (_hash != other._hash) return false;
    final a = _items;
    final b = other._items;
    final n = a.length;
    if (n != b.length) return false;
    for (int i = 0; i < n; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  String toString() => 'ResourceSet($_items)';
}

@freezed
abstract class _AStarState with _$AStarState {
  _AStarState._();
  factory _AStarState({
    required int current,
    required ResourceSet arrived,
    required bool transported,
  }) = __AStarState;
}

int? minOfTwo(int? a, int? b) {
  if (a == null) return b;
  if (b == null) return a;
  return min(a, b);
}

List<Node> navigate(World world, NavigateArguments arguments) {
  var keyResource = arguments.keyResource;
  if (keyResource != null && !arguments.resources.contains(keyResource.position)) {
    keyResource = null;
  }
  final weights = arguments.weights.normalized();
  final normalWeight = weights.normalWeight;
  final keyResourceWeight = keyResource == null ? normalWeight : weights.keyResourceWeight;

  // 1. 构建可通行节点图

  final graph = NavigationGraph.build(world, entranceLinks: arguments.entranceLinks);
  if (graph.isEmpty) return [];
  final keyTransportNodeIndex = keyResource == null ? null : graph.indexOf(keyResource.transport);
  final exitNodeIndexes = arguments.exits.map(graph.indexOf).toSet();

  // 2. 构建地标图，简化原地图（入口+资源点）

  // 地标列表与映射
  final landmarkNodes = <Node>[];
  final landmarkToIndex = <Node, int>{};
  int addLandmark(Node node) {
    if (!landmarkToIndex.containsKey(node)) {
      landmarkToIndex[node] = landmarkNodes.length;
      landmarkNodes.add(node);
    }
    return landmarkToIndex[node]!;
  }
  // 起点
  final startLandmark = addLandmark(arguments.start);
  // 资源点
  for (final r in arguments.resources) {
    addLandmark(r);
  }
  /// 获取地标索引对应的节点索引
  int getLandmarkNode(int landmarkIndex) => graph.indexOf(landmarkNodes[landmarkIndex]);
  // 关键资源点
  final keyPositionLandmark = keyResource == null ? null : landmarkToIndex[keyResource.position]!;
  // 地标点总数
  final k = landmarkNodes.length;

  // 3. 计算地标图的邻接矩阵

  // 地标图有向邻接矩阵
  final distParentLandmarks = List<({List<int?> dist, List<int?> parent})>.generate(
    k, (landmarkIndex) => graph.distancesFrom(landmarkIndex == keyPositionLandmark ? keyTransportNodeIndex! : getLandmarkNode(landmarkIndex)), // (从关键资源点出发即从传送后资源点出发)
  );
  // 地标 i 到地标 j 的最短距离
  final distLandmarks = List<List<int?>>.generate(
    k, (i) => List<int?>.generate(k, (j) => distParentLandmarks[i].dist[getLandmarkNode(j)],
  ));
  /// 计算地标到最近出口的最短路线
  ({int? dist, int? exit}) distLandmarkToExit(int landmark) {
    if (exitNodeIndexes.isEmpty) return (dist: 0, exit: null);
    int? best;
    int? bestExit;
    for (final exit in exitNodeIndexes) {
      final dist = distParentLandmarks[landmark].dist[exit];
      if (dist == null) continue;
      if (best == null || dist < best) {
        best = dist;
        bestExit = exit;
      }
    }
    return (dist: best, exit: bestExit);
  }
  final distParentLandmarkExits = List<({int? dist, int? exit})>.generate(
    k, (landmarkIndex) => distLandmarkToExit(landmarkIndex),
  );
  // 地标 i 到出口的最短距离
  final distLandmarkExit = List<int>.generate(
    k, (landmarkIndex) => distParentLandmarkExits[landmarkIndex].dist!, // 出口一定可达
  );

  // 4. 计算上界: 贪心（最近邻）

  /// 计算从当前点开始，贪心到达所有剩余地标，再到出口，所需的路程长度，返回路径含起点[current]
  ({int dist, List<int> path})? greedy(int current, ResourceSet arrived) {
    int distTotal = 0;
    final path = <int>[current];
    while (arrived.length < k) {
      int? best;
      int? bestTarget;
      for (int r = 0; r < k; r++) {
        if (arrived.contains(r)) continue;
        final dist = distLandmarks[current][r];
        if (dist == null) continue;
        if (best == null || dist < best) {
          best = dist;
          bestTarget = r;
        }
      }
      if (best == null) return null;
      distTotal += best;
      current = bestTarget!;
      arrived = arrived.add(current);
      path.add(current);
    }
    final distExit = distLandmarkExit[current];
    return (dist: distTotal + distExit, path: path);
  }
  /// 2-opt 优化
  /// [path] 含起点不含出口
  /// [fixedPrefix] 为不允许参与反转的前缀长度（固定先取关键资源点）
  ({int dist, List<int> path}) twoOpt(List<int> path, int fixedPrefix) {
    int costOf(List<int> p) {
      int total = 0;
      bool keyed = keyResource == null || p.first == keyPositionLandmark;
      for (int i = 0; i + 1 < p.length; i++) {
        final d = distLandmarks[p[i]][p[i + 1]]!;
        total += d * (keyed ? normalWeight : keyResourceWeight);
        if (!keyed && p[i + 1] == keyPositionLandmark) keyed = true;
      }
      total += distLandmarkExit[p.last] * normalWeight;
      return total;
    }
    var bestPath = List<int>.from(path);
    var bestCost = costOf(bestPath);
    var improved = true;
    while (improved) {
      improved = false;
      // 反转 [i+1, j]，要求 i+1 >= fixedPrefix 以保留前缀
      for (var i = fixedPrefix - 1; i < bestPath.length - 1; i++) {
        for (var j = i + 2; j < bestPath.length; j++) {
          final candidate = List<int>.from(bestPath);
          candidate.replaceRange(
            i + 1,
            j + 1,
            candidate.sublist(i + 1, j + 1).reversed,
          );
          final c = costOf(candidate);
          if (c < bestCost) {
            bestCost = c;
            bestPath = candidate;
            improved = true;
          }
        }
      }
    }
    return (dist: bestCost, path: bestPath);
  }
  // 计算上界
  int? greedyCost;
  List<int>? greedyPath;
  if (keyResource != null && startLandmark != keyPositionLandmark!) {
    // 存在关键资源点，先获取并传送，再收集其他资源
    final distKey = distLandmarks[startLandmark][keyPositionLandmark];
    final result = greedy(keyPositionLandmark, ResourceSet.singleton(startLandmark).add(keyPositionLandmark));
    if (distKey != null && result != null) {
      greedyCost = distKey * keyResourceWeight + result.dist * normalWeight;
      greedyPath = <int>[startLandmark, ...result.path];
      final improved = twoOpt(greedyPath, 2);
      greedyCost = improved.dist;
      greedyPath = improved.path;
    }
  } else {
    // 不存在关键资源点/起点就是关键资源点(直接传送)，直接收集所有资源
    final result = greedy(startLandmark, ResourceSet.singleton(startLandmark));
    if (result != null) {
      greedyCost = result.dist * normalWeight;
      greedyPath = result.path;
      final improved = twoOpt(greedyPath, 1);
      greedyCost = improved.dist;
      greedyPath = improved.path;
    }
  }

  // 5. 计算下界: 剩余地标的 MST + 出口

  final mstCache = <ResourceSet, int>{};
  /// 计算 当前点 + 所有剩余地标 的最小生成树 + 出口
  int? mst(int current, ResourceSet arrived) {
    // 剩余地标（按地标索引升序）
    final remainingList = <int>[];
    for (int r = 0; r < k; r++) {
      if (r == current || !arrived.contains(r)) {
        remainingList.add(r);
      }
    }
    final remaining = ResourceSet.unsafeSorted(remainingList);
    final size = remaining.length;
    // 缓存
    final cached = mstCache[remaining];
    if (cached != null) return cached;
    // Prim 求 MST
    final visited = BoolList(size, fill: false);
    final pq = PriorityQueue<(int, int)>(compare<(int, int)>((p) => p.$2)); // 元素为 (v, cost)
    int total = 0;
    int visitedCount = 0;
    pq.add((0, 0));
    var flagConnected = true;
    while (pq.isNotEmpty && visitedCount < size) {
      final (u, cost) = pq.removeFirst();
      if (visited[u]) continue;
      visited[u] = true;
      visitedCount++;
      total += cost;
      for (int v = 0; v < size; v++) {
        if (visited[v]) continue;
        final a = distLandmarks[remainingList[u]][remainingList[v]];
        final b = distLandmarks[remainingList[v]][remainingList[u]];
        final w = minOfTwo(a, b);
        if (w == null) return null; // 图不连通，这种情况极为罕见，所以不缓存
        pq.add((v, w));
      }
    }
    assert(!flagConnected || visitedCount == size);
    // 添加出口
    int? minExit;
    if (exitNodeIndexes.isEmpty) {
      minExit = 0;
    } else {
      for (final u in remainingList) {
        final dist = distLandmarkExit[u];
        minExit = minOfTwo(minExit, dist);
      }
    }
    final result = total + minExit!;
    mstCache[remaining] = result;
    return result;
  }
  /// 启发式函数，`g + lbCheap >= bestCost` 时短路
  /// 启发式函数。
  ///
  /// [bestCost] 传入当前最优可行解（贪心上界或已找到的更优解），
  /// [g] 为到达 [state] 的实际代价。
  /// 当 `g + lbCheap >= bestCost` 时，不再计算 MST，直接返回 lbCheap 以短路。
  /// 返回 null 表示状态不可达。
  int? heuristic(_AStarState state, int? bestCost, int g) {
    final current = state.current;
    final arrived = state.arrived;
    final transported = state.transported;
    int lbCity;
    if (keyResource == null || transported) {
      // 无关键资源或已传送
      lbCity = distLandmarkExit[current] * normalWeight;
      for (int r = 0; r < k; r++) {
        if (arrived.contains(r)) continue;
        final distCurrentR = distLandmarks[current][r];
        if (distCurrentR == null) return null;
        final cost = (distCurrentR + distLandmarkExit[r]) * normalWeight;
        if (cost > lbCity) lbCity = cost;
      }
    } else {
      // 有关键资源，且尚未传送
      final keyLandmark = keyPositionLandmark!;
      final distCurrentKey = distLandmarks[current][keyLandmark];
      if (distCurrentKey == null) return null;
      final distKeyExit = distLandmarkExit[keyLandmark];
      lbCity = distCurrentKey * keyResourceWeight + distKeyExit * normalWeight;
      for (int r = 0; r < k; r++) {
        if (r == keyLandmark || arrived.contains(r)) continue;
        final distCurrentR = distLandmarks[current][r];
        final distRKey = distLandmarks[r][keyLandmark];
        final distKeyR = distLandmarks[keyLandmark][r];
        final distRExit = distLandmarkExit[r];
        final collectBefore = (distCurrentR == null || distRKey == null) ? null : (distCurrentR + distRKey) * keyResourceWeight + distKeyExit * normalWeight;
        final collectAfter = distKeyR == null ? null : distCurrentKey * keyResourceWeight + (distKeyR + distRExit) * normalWeight;
        final cost = minOfTwo(collectBefore, collectAfter);
        if (cost == null) return null;
        if (cost > lbCity) lbCity = cost;
      }
    }
    if (bestCost != null && g + lbCity >= bestCost) return lbCity;
    final distMst = mst(current, arrived);
    if (distMst == null) return null;
    final lbMst = distMst * weights.minimumWeight;
    return max(lbCity, lbMst);
  }

  // 6. A* / 分支定界搜索

  int? bestCost = greedyCost;
  _AStarState? bestFinalState;
  final startState = _AStarState(
    current: startLandmark,
    arrived: ResourceSet.singleton(startLandmark),
    transported: keyResource != null && startLandmark == keyPositionLandmark!,
  );
  final startH = heuristic(startState, bestCost, 0);
  if (startH == null) return []; // 起点状态无解
  final cost = <_AStarState, int>{};
  final prev = <_AStarState, _AStarState>{};
  final pq = HeapPriorityQueue<(int, int, _AStarState)>(
    compareSequentially([
      compare<(int, int, _AStarState)>((item) => item.$1),
      compare<(int, int, _AStarState)>((item) => item.$2),
    ]),
  ); // 元素为 (f, g, state)
  cost[startState] = 0;
  pq.add((startH, 0, startState));
  void addState(_AStarState newState, _AStarState state, int newG) {
    if (cost[newState] == null || newG < cost[newState]!) {
      final newH = heuristic(newState, bestCost, newG);
      if (newH == null) return;
      final newF = newG + newH;
      if (bestCost == null || newF < bestCost) {
        cost[newState] = newG;
        prev[newState] = state;
        pq.add((newF, newG, newState));
      }
    }
  }
  while (pq.isNotEmpty) {
    final (f, g, state) = pq.removeFirst();
    if (cost[state] != null && g > cost[state]!) continue; // 如果该状态已经有更优代价，跳过
    if (bestCost != null && f >= bestCost) break; // 当前下界已不优于当前上界，结束
    final current = state.current;
    final arrived = state.arrived;
    final transported = state.transported;
    final weight = (keyResource == null || transported) ? normalWeight : keyResourceWeight;
    // 资源全收集，到出口，更新上界
    if (arrived.length == k) {
      final dist = distLandmarkExit[current];
      final total = g + dist * weight;
      if (bestCost == null || total < bestCost) {
        bestCost = total;
        bestFinalState = state;
      }
      continue;
    }
    // 移动到尚未收集的资源点/传送
    for (int r = 0; r < k; r++) {
      if (arrived.contains(r)) continue;
      final dist = distLandmarks[current][r];
      if (dist == null) continue;
      final newState = _AStarState(
        current: r,
        arrived: arrived.add(r),
        transported: transported || (keyResource != null && r == keyPositionLandmark!),
      );
      final newG = g + dist * weight;
      addState(newState, state, newG);
    }
  }

  // 7. 回溯路径

  // 回溯地标路径
  final List<int> path;
  if (bestFinalState == null) {
    // 贪心解法已是最优，未找到更优解
    path = greedyPath ?? <int>[];
  } else {
    // 回溯地标路径
    final rPath = <int>[];
    var curState = bestFinalState;
    while (true) {
      rPath.add(curState.current);
      if (curState == startState) break;
      curState = prev[curState]!;
    }
    path = rPath.reversed.toList();
  }
  if (path.isEmpty) return [];
  // 展开到节点路径
  final pathIndexes = <int>[];
  /// 还原路径，在 [parents] 中，从 [target] 回溯到 [start]，不含起点start，含终点target
  void addSegment(List<int?> parents, int target, int start) {
    final segment = <int>[];
    var cur = target;
    while (cur != start) {
      segment.add(cur);
      cur = parents[cur]!;
    }
    pathIndexes.addAll(segment.reversed);
  }
  for (int i = 0; i < path.length; i++) {
    final currentLandmark = path[i];
    final currentNode = getLandmarkNode(currentLandmark);
    if (i == 0) {
      pathIndexes.add(currentNode);
      continue;
    }
    final prevLandmark = path[i - 1];
    final prevNode = getLandmarkNode(prevLandmark);
    if (keyResource != null && prevLandmark == keyPositionLandmark!) {
      // 传送后移动，补上传送目标节点，再回溯路径
      pathIndexes.add(keyTransportNodeIndex!);
      final parents = distParentLandmarks[prevLandmark].parent;
      addSegment(parents, currentNode, keyTransportNodeIndex);
    } else {
      // 移动，回溯路径
      final parents = distParentLandmarks[prevLandmark].parent;
      addSegment(parents, currentNode, prevNode);
    }
  }
  // 末尾，从最后一个地标走到最近的出口
  if (exitNodeIndexes.isNotEmpty) {
    final lastLandmark = path.last;
    final exit = distParentLandmarkExits[lastLandmark].exit!;
    final parents = distParentLandmarks[lastLandmark].parent;
    if (keyResource != null && lastLandmark == keyPositionLandmark!) {
      // 传送后移动
      pathIndexes.add(keyTransportNodeIndex!);
      addSegment(parents, exit, keyTransportNodeIndex);
    } else {
      addSegment(parents, exit, getLandmarkNode(lastLandmark));
    }
  }
  // 返回原始节点路线
  return pathIndexes.map(graph.nodeAt).toList();
}

@SquadronService(baseUrl: '~/workers')
base class NavigateSquadron {
  @SquadronMethod()
  Future<Uint8List> doCompute(
    Uint8List codecData,
    Uint8List structuresFile,
    Uint8List worldFile,
    Uint8List arguments,
  ) async {
    try {
      final codec = deserializeWorldCodec(codecData);
      final structures = deserializeStructures(structuresFile);
      final world = deserializeWorld(worldFile, codec);
      final worldInstance = constructWorld(structures, world);
      final navigateArguments = deserializeNavigateArguments(arguments, codec);
      final path = navigate(worldInstance, navigateArguments);
      return serializeNavigatePath(path, codec);
    } catch (e, st) {
      // ignore: avoid_print
      assert(() { print(e); print(st); return true; }());
      rethrow;
    }
  }
}

Future<List<Node>> navigateAsync(
  WorldCodec codec,
  Uint8List structuresFile,
  Uint8List worldFile,
  NavigateArguments navigateArguments,
) async {
  final worker = NavigateSquadronWorker();
  try {
    final arguments = serializeNavigateArguments(navigateArguments, codec);
    final codecData = serializeWorldCodec(codec);
    final path = await worker.doCompute(codecData, structuresFile, worldFile, arguments);
    return deserializeNavigatePath(path, codec);
  } finally {
    worker.stop();
  }
}
