import 'dart:math';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:comparators/comparators.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_navigator/graph.dart';
import 'package:idv_map_guides/core_navigator/identify.dart';
import 'package:idv_map_guides/core_navigator/resource_set.dart';
import 'package:idv_map_guides/core_navigator/serde.dart';
import 'package:squadron/squadron.dart';

import 'navigator.activator.g.dart';

export 'identify.dart';
export 'resource_set.dart';

part 'navigator.freezed.dart';
part 'navigator.worker.g.dart';

const int navigateExactSearchResourceLimit = 20;

bool navigateExceedsExactSearchLimit(int resourceCount) =>
    resourceCount > navigateExactSearchResourceLimit;

@freezed
abstract class KeyResource with _$KeyResource {
  KeyResource._();
  factory KeyResource({
    required Node position,
    required Node transport,
  }) = _KeyResource;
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
  final weights = arguments.weights.normalized();
  final normalWeight = weights.normalWeight;

  // 1. 构建可通行节点图

  var graph = NavigationGraph.build(world, entranceLinks: arguments.entranceLinks);
  if (graph.isEmpty) return [];
  if (!graph.nodes.contains(arguments.start)) return [];
  final startNodeIndex = graph.indexOf(arguments.start);
  final exitNodeIndexes = <int>{
    for (final exit in arguments.exits)
      if (graph.nodes.contains(exit)) graph.indexOf(exit),
  };
  final candidateResources = <Node>{...arguments.resources};

  var keyResource = arguments.keyResource;
  if (keyResource != null &&
      (!candidateResources.contains(keyResource.position) ||
          !graph.nodes.contains(keyResource.position) ||
          !graph.nodes.contains(keyResource.transport))) {
    keyResource = null;
  }
  if (keyResource != null) {
    final keyReachable = graph.distancesFrom(startNodeIndex).dist[graph.indexOf(keyResource.position)] != null;
    if (!keyReachable) {
      // 从起点沿有向边无法到达关键资源点：忽略该资源
      candidateResources.remove(keyResource.position);
      keyResource = null;
    }
  }
  if (keyResource != null) {
    if (keyResource.position != keyResource.transport) {
      graph.blockOutgoing(keyResource.position);
    }
    if (exitNodeIndexes.isNotEmpty) {
      final transportDistances = graph.distancesFrom(graph.indexOf(keyResource.transport)).dist;
      if (!exitNodeIndexes.any((exit) => transportDistances[exit] != null)) {
        // 传送到 transport 后无法到达任何出口：该关键资源不可能出现在合法路线中，忽略它
        candidateResources.remove(keyResource.position);
        keyResource = null;
        graph = NavigationGraph.build(world, entranceLinks: arguments.entranceLinks);
      }
    }
  }

  // 有向图上的距离缓存（同时保存最短路与前驱，后续回溯路由复用）
  final distanceCache = <int, ({List<int?> dist, List<int?> parent})>{};
  ({List<int?> dist, List<int?> parent}) distancesOf(int nodeIndex) =>
      distanceCache.putIfAbsent(nodeIndex, () => graph.distancesFrom(nodeIndex));
  bool hasExitPath(int nodeIndex) {
    if (exitNodeIndexes.isEmpty) return true;
    final dist = distancesOf(nodeIndex).dist;
    return exitNodeIndexes.any((exit) => dist[exit] != null);
  }

  final startDistances = distancesOf(startNodeIndex).dist;
  final keyPositionNodeIndex = keyResource == null ? null : graph.indexOf(keyResource.position);
  final keyTransportDistances = keyResource == null ? null : distancesOf(graph.indexOf(keyResource.transport)).dist;
  final transportCanExit = exitNodeIndexes.isEmpty ||
      (keyTransportDistances != null && exitNodeIndexes.any((exit) => keyTransportDistances[exit] != null));

  // 过滤掉不可能出现在任何合法路线中的资源（有向可达性，不假设双向连通）：
  // - 节点不在可通行图中；
  // - 从起点出发不可达（含唯一一次传送前后的可达性）；
  // - 经过它之后无法再回到关键资源点，或无法到达出口。
  final resources = <Node>{};
  for (final r in candidateResources) {
    if (!graph.nodes.contains(r)) continue;
    final ri = graph.indexOf(r);
    bool usable;
    if (keyResource == null) {
      final reachable = startDistances[ri] != null;
      usable = reachable && (exitNodeIndexes.isEmpty || hasExitPath(ri));
    } else if (r == keyResource.position) {
      usable = startDistances[keyPositionNodeIndex!] != null && transportCanExit;
    } else {
      final distanceFromR = distancesOf(ri).dist;
      // 传送前收集：起点能到 r，之后还能回到关键资源点触发传送
      final canBeforeKey = startDistances[ri] != null &&
          distanceFromR[keyPositionNodeIndex!] != null &&
          transportCanExit;
      // 传送后收集：从 transport 出发能到 r，之后能到出口
      final canAfterKey = startDistances[keyPositionNodeIndex!] != null &&
          keyTransportDistances![ri] != null &&
          (exitNodeIndexes.isEmpty || hasExitPath(ri));
      usable = canBeforeKey || canAfterKey;
    }
    if (usable) resources.add(r);
  }
  if (keyResource == null && exitNodeIndexes.isNotEmpty && !hasExitPath(startNodeIndex)) return [];
  if (keyResource != null && !transportCanExit) return [];

  final keyResourceWeight = keyResource == null ? normalWeight : weights.keyResourceWeight;
  // 关键资源移动权重更高时，构造贪心上界才假定先取得关键资源
  final preferKeyResourceFirst = keyResource != null && keyResourceWeight > normalWeight;
  final keyTransportNodeIndex = keyResource == null ? null : graph.indexOf(keyResource.transport);

  List<Node> solve(Set<Node> activeResources) {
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
    // 可达的资源点（关键资源点在收集列表中时也在其中）
    for (final r in activeResources) {
      addLandmark(r);
    }
    /// 获取地标索引对应的节点索引
    int getLandmarkNode(int landmarkIndex) => graph.indexOf(landmarkNodes[landmarkIndex]);
    // 关键资源点
    final keyPositionLandmark = keyResource == null ? null : landmarkToIndex[keyResource.position]!;
    // 地标点总数
    final k = landmarkNodes.length;

    // 3. 计算地标图的邻接矩阵

    // 地标图有向邻接矩阵（从关键资源地标出发即从传送后资源点出发）
    final distParentLandmarks = List<({List<int?> dist, List<int?> parent})>.generate(
      k,
      (landmarkIndex) {
        final sourceIndex = landmarkIndex == keyPositionLandmark
            ? keyTransportNodeIndex!
            : getLandmarkNode(landmarkIndex);
        return distancesOf(sourceIndex);
      },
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
    // 地标 i 到出口的最短距离；有向/单向联通地图上某些地标可能无法到达出口
    final distLandmarkExit = List<int?>.generate(
      k, (landmarkIndex) => distParentLandmarkExits[landmarkIndex].dist,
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
      if (distExit == null) return null; // 最后一个地标无法到达出口，此顺序不可行
      return (dist: distTotal + distExit, path: path);
    }
    /// 2-opt 优化
    /// [path] 含起点不含出口
    /// [fixedPrefix] 为不允许参与反转的前缀长度（固定先取关键资源点）
    ({int dist, List<int> path}) twoOpt(List<int> path, int fixedPrefix) {
      int? costOf(List<int> p) {
        int total = 0;
        bool keyed = keyResource == null || p.first == keyPositionLandmark;
        for (int i = 0; i + 1 < p.length; i++) {
          final d = distLandmarks[p[i]][p[i + 1]];
          if (d == null) return null;
          total += d * (keyed ? normalWeight : keyResourceWeight);
          if (!keyed && p[i + 1] == keyPositionLandmark) keyed = true;
        }
        final exitDist = distLandmarkExit[p.last];
        if (exitDist == null) return null;
        total += exitDist * normalWeight;
        return total;
      }
      var bestPath = List<int>.from(path);
      var bestCost = costOf(bestPath)!;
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
            if (c != null && c < bestCost) {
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
    if (preferKeyResourceFirst && startLandmark != keyPositionLandmark!) {
      // 存在关键资源点：先获取并传送，再收集其他资源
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
      // 不存在关键资源点 / 关键资源不优先 / 起点就是关键资源点(直接传送)：从起点直接最近邻收集所有资源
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
          // 有向图：两个地标互不可达只是没有边（单向联通时很常见），继续用其他点连接
          final w = minOfTwo(a, b);
          if (w == null) continue;
          pq.add((v, w));
        }
      }
      if (visitedCount < size) return null; // 剩余地标无法全部连通经过
      // 添加出口
      int? minExit;
      if (exitNodeIndexes.isEmpty) {
        minExit = 0;
      } else {
        for (final u in remainingList) {
          minExit = minOfTwo(minExit, distLandmarkExit[u]);
        }
      }
      // 没有任何剩余点能直接到达出口时，出口项取下界 0（仍需满足其他约束）
      final result = total + (minExit ?? 0);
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
      if (arrived.length == k) {
        // 资源已全部收集，只剩最后走到出口
        final exitDist = distLandmarkExit[current];
        if (exitDist == null) return null;
        final weight = (keyResource == null || transported) ? normalWeight : keyResourceWeight;
        return exitDist * weight;
      }
      int lbCity;
      if (keyResource == null || transported) {
        // 无关键资源或已传送
        final exitHere = distLandmarkExit[current];
        int lbCityValue = exitHere == null ? 0 : exitHere * normalWeight;
        for (int r = 0; r < k; r++) {
          if (arrived.contains(r)) continue;
          final distCurrentR = distLandmarks[current][r];
          if (distCurrentR == null) return null;
          final distRExit = distLandmarkExit[r];
          if (distRExit == null) return null; // 无传送可用时，到达 r 后无法再到达出口
          final cost = (distCurrentR + distRExit) * normalWeight;
          if (cost > lbCityValue) lbCityValue = cost;
        }
        lbCity = lbCityValue;
      } else {
        // 有关键资源，且尚未传送
        final keyLandmark = keyPositionLandmark!;
        final distCurrentKey = distLandmarks[current][keyLandmark];
        if (distCurrentKey == null) return null;
        final distKeyExit = distLandmarkExit[keyLandmark];
        if (distKeyExit == null) return null;
        int lbCityValue = distCurrentKey * keyResourceWeight + distKeyExit * normalWeight;
        for (int r = 0; r < k; r++) {
          if (r == keyLandmark || arrived.contains(r)) continue;
          final distCurrentR = distLandmarks[current][r];
          final distRKey = distLandmarks[r][keyLandmark];
          final distKeyR = distLandmarks[keyLandmark][r];
          final distRExit = distLandmarkExit[r];
          final collectBefore = (distCurrentR == null || distRKey == null) ? null : (distCurrentR + distRKey) * keyResourceWeight + distKeyExit * normalWeight;
          final collectAfter = (distKeyR == null || distRExit == null) ? null : distCurrentKey * keyResourceWeight + (distKeyR + distRExit) * normalWeight;
          final cost = minOfTwo(collectBefore, collectAfter);
          if (cost == null) return null;
          if (cost > lbCityValue) lbCityValue = cost;
        }
        lbCity = lbCityValue;
      }
      if (bestCost != null && g + lbCity >= bestCost) return lbCity;
      final distMst = mst(current, arrived);
      if (distMst == null) return null;
      final lbMst = distMst * weights.minimumWeight;
      return max(lbCity, lbMst);
    }

    // 6. A* / 分支定界搜索
    //
    // 资源点过多时跳过精确搜索，直接使用第 4 步「贪心 + 2-opt」的近似解。

    int? bestCost = greedyCost;
    _AStarState? bestFinalState;
    final prev = <_AStarState, _AStarState>{}; // 搜索树：状态 -> 前驱，用于回溯
    final startState = _AStarState(
      current: startLandmark,
      arrived: ResourceSet.singleton(startLandmark),
      transported: keyResource != null && startLandmark == keyPositionLandmark!,
    );
    // 资源点超过上限，不再进行 A* 搜索
    final approximateOnly = navigateExceedsExactSearchLimit(arguments.resources.length);
    if (!approximateOnly) {
      final startH = heuristic(startState, bestCost, 0);
      if (startH == null) return []; // 起点状态无解
      final cost = <_AStarState, int>{};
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
          if (dist == null) continue; // 当前地标无法到达出口，不是可行终点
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
    }

    // 7. 回溯路径

    // 回溯地标路径
    final List<int> path;
    if (bestFinalState == null) {
      // 没有找到比上界更优的精确解：
      // 要么贪心 + 2-opt 已经最优，要么因资源点过多跳过了 A* 搜索，直接采用近似解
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
        if (keyTransportNodeIndex != prevNode) {
          pathIndexes.add(keyTransportNodeIndex!);
        }
        final parents = distParentLandmarks[prevLandmark].parent;
        addSegment(parents, currentNode, keyTransportNodeIndex!);
      } else {
        // 移动，回溯路径
        final parents = distParentLandmarks[prevLandmark].parent;
        addSegment(parents, currentNode, prevNode);
      }
    }
    // 末尾，从最后一个地标走到最近的出口
    if (exitNodeIndexes.isNotEmpty) {
      final lastLandmark = path.last;
      final exit = distParentLandmarkExits[lastLandmark].exit;
      final parents = distParentLandmarks[lastLandmark].parent;
      if (exit == null) {
        // 该终点无法到达出口，不生成出口段（正常可行解不会走到这里）
      } else if (keyResource != null && lastLandmark == keyPositionLandmark!) {
        // 传送后移动
        if (keyTransportNodeIndex != getLandmarkNode(lastLandmark)) {
          pathIndexes.add(keyTransportNodeIndex!);
        }
        addSegment(parents, exit, keyTransportNodeIndex!);
      } else {
        addSegment(parents, exit, getLandmarkNode(lastLandmark));
      }
    }
    // 若路线终止于关键资源点，补上传送目标节点
    if (keyResource != null && keyResource.position != keyResource.transport && pathIndexes.isNotEmpty) {
      final positionIndex = graph.nodes.indexOf(keyResource.position);
      if (positionIndex >= 0 && pathIndexes.last == positionIndex) {
        pathIndexes.add(graph.nodes.indexOf(keyResource.transport));
      }
    }
    // 返回原始节点路线
    return pathIndexes.map(graph.nodeAt).toList();
  }

  // 先尝试全部可达资源；有向图下可能存在「各自可达但无法在同一条路线中依次经过」的资源，
  // 此时逐步剔除冲突资源，忽略它们并规划其余资源的路线。
  final allPath = solve(resources);
  if (allPath.isNotEmpty || resources.isEmpty) return allPath;
  final droppable = resources.where((r) => keyResource == null || r != keyResource.position).toList()
    ..sort((a, b) => graph.indexOf(a).compareTo(graph.indexOf(b)));
  // 优先只剔除一个资源，尽可能多地保留可经过的资源
  for (final r in droppable) {
    final candidate = solve({...resources}..remove(r));
    if (candidate.isNotEmpty) return candidate;
  }
  // 仍有多个冲突资源时逐个剔除，直到得到可行路线
  final remaining = {...resources};
  for (final r in droppable.reversed) {
    if (remaining.length <= 1) break;
    remaining.remove(r);
    final candidate = solve(remaining);
    if (candidate.isNotEmpty) return candidate;
  }
  return <Node>[];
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
