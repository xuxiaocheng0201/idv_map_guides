import 'package:collection/collection.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';

class NavigationGraph {
  final List<Node> nodes;
  final Map<Node, int> _nodeToIndex;
  final List<List<(int, int)>> adjacency;

  NavigationGraph._(this.nodes, this._nodeToIndex, this.adjacency);

  factory NavigationGraph.build(
    World world, {
    Map<(Node, Node), int> entranceLinks = const <(Node, Node), int>{},
  }) {
    final nodes = <Node>[];
    final nodeToIndex = <Node, int>{};
    for (final layer in world.map.keys) {
      for (int x = world.minX; x <= world.maxX; x++) {
        for (int y = world.minY; y <= world.maxY; y++) {
          final cell = world.cell(layer, x, y);
          if (cell != null && cell.structureId != null) {
            final node = Node(layer, x, y);
            nodeToIndex[node] = nodes.length;
            nodes.add(node);
          }
        }
      }
    }

    final adjacency = List.generate(nodes.length, (_) => <(int, int)>[], growable: false);
    for (int i = 0; i < nodes.length; i++) {
      final u = nodes[i];
      void add(Node v) {
        final vi = nodeToIndex[v];
        if (vi != null) adjacency[i].add((vi, 1));
      }
      final cell = world.cell(u.layer, u.x, u.y)!;
      // 楼梯
      switch (cell.info.isStair) {
        case null:
        case StairTransport.nothing:
          break;
        case StairTransport.goUp:
          add(Node(u.layer.up()!, u.x, u.y));
          break;
        case StairTransport.goDown:
          add(Node(u.layer.down()!, u.x, u.y));
          break;
      }
      // 平面移动
      for (final direction in Direction.values) {
        final (dx, dy) = direction.dxy;
        final nx = u.x + dx;
        final ny = u.y + dy;
        final neighbor = world.cell(u.layer, nx, ny);
        if (neighbor == null) continue;
        switch (cell.info.getEdgeType(direction)) {
          case EdgeType.nothing:
            if (neighbor.structureId == cell.structureId) {
              add(Node(u.layer, nx, ny));
            }
            break;
          case EdgeType.door:
            if (neighbor.structureId != null && neighbor.info.getEdgeType(direction.rotate(Rotation.cw180)) == EdgeType.door) {
              add(Node(u.layer, nx, ny));
            }
            break;
          case EdgeType.innerWall:
            break;
          case EdgeType.hole:
            add(Node(u.layer.down()!, nx, ny));
            break;
        }
      }
    }
    // 出入口间移动
    for (final entry in entranceLinks.entries) {
      final from = nodeToIndex[entry.key.$1]!;
      final to = nodeToIndex[entry.key.$2]!;
      adjacency[from].add((to, entry.value));
    }

    return NavigationGraph._(nodes, nodeToIndex, adjacency);
  }

  bool get isEmpty => nodes.isEmpty;
  int get length => nodes.length;

  int indexOf(Node node) => _nodeToIndex[node]!;
  Node nodeAt(int index) => nodes[index];

  /// 清空 [from] 的所有出边，使其不能作为途经点（到达后只能终止于该点）。
  void blockOutgoing(Node from) {
    final fromIndex = _nodeToIndex[from];
    if (fromIndex == null) return;
    adjacency[fromIndex].clear();
  }

  /// 计算从 [start] 出发到所有节点的最短距离与父节点。
  ({List<int?> dist, List<int?> parent}) distancesFrom(int start) {
    final dist = List<int?>.filled(nodes.length, null);
    final parent = List<int?>.filled(nodes.length, null);
    final queue = PriorityQueue<(int, int)>((a, b) => a.$2.compareTo(b.$2));
    dist[start] = 0;
    queue.add((start, 0));
    while (queue.isNotEmpty) {
      final (u, du) = queue.removeFirst();
      final known = dist[u];
      if (known != null && du > known) continue;
      for (final (v, w) in adjacency[u]) {
        final nd = du + w;
        final current = dist[v];
        if (current == null || nd < current) {
          dist[v] = nd;
          parent[v] = u;
          queue.add((v, nd));
        }
      }
    }
    return (dist: dist, parent: parent);
  }
}
