import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:comparators/comparators.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/navigator_double.dart';
import 'package:messagepack/messagepack.dart';

extension KeyResourceSerde on KeyResource {
  static KeyResource? unpackNullable(Unpacker unpacker, WorldCodec codec) {
    final len = unpacker.unpackListLength();
    if (len == 0) return null;
    if (len != 2) throw FormatException();
    final position = NodeSerde.unpack(unpacker, codec);
    final transport = NodeSerde.unpack(unpacker, codec);
    return KeyResource(position: position, transport: transport);
  }

  void pack(Packer packer, WorldCodec codec) {
    packer.packListLength(2);
    position.pack(packer, codec);
    transport.pack(packer, codec);
  }
}

extension NavigateWeightsSerde on NavigateWeights {
  static NavigateWeights unpack(Unpacker unpacker) {
    final len = unpacker.unpackListLength();
    if (len != 3) throw FormatException();
    final normalWeight = unpacker.unpackInt();
    final keyResourceWeight = unpacker.unpackInt();
    final waitingWeight = unpacker.unpackInt();
    if (normalWeight == null || keyResourceWeight == null || waitingWeight == null) throw FormatException();
    return NavigateWeights(
      normalWeight: normalWeight,
      keyResourceWeight: keyResourceWeight,
      waitingWeight: waitingWeight,
    );
  }

  void pack(Packer packer) {
    packer.packListLength(3);
    packer.packInt(normalWeight);
    packer.packInt(keyResourceWeight);
    packer.packInt(waitingWeight);
  }
}

extension NavigateArgumentsSerde on NavigateArguments {
  static NavigateArguments unpack(Unpacker unpacker, WorldCodec codec) {
    final len = unpacker.unpackListLength();
    if (len != 6) throw FormatException();
    final start = NodeSerde.unpack(unpacker, codec);
    final resourcesLen = unpacker.unpackListLength();
    final resources = <Node>{};
    for (int i = 0; i < resourcesLen; i++) {
      final resource = NodeSerde.unpack(unpacker, codec);
      resources.add(resource);
    }
    final exitsLen = unpacker.unpackListLength();
    final exits = <Node>{};
    for (int i = 0; i < exitsLen; i++) {
      final exit = NodeSerde.unpack(unpacker, codec);
      exits.add(exit);
    }
    final keyResource = KeyResourceSerde.unpackNullable(unpacker, codec);
    final entranceLinks = unpacker.unpackMapLength();
    final entrances = <(Node, Node), int>{};
    for (int i = 0; i < entranceLinks; i++) {
      final len = unpacker.unpackListLength();
      if (len != 2) throw FormatException();
      final u = NodeSerde.unpack(unpacker, codec);
      final v = NodeSerde.unpack(unpacker, codec);
      final w = unpacker.unpackInt();
      if (w == null) throw FormatException();
      entrances[(u, v)] = w;
    }
    final weights = NavigateWeightsSerde.unpack(unpacker);
    return NavigateArguments(
      start: start,
      resources: resources,
      exits: exits,
      keyResource: keyResource,
      entranceLinks: entrances,
      weights: weights,
    );
  }

  void pack(Packer packer, WorldCodec codec) {
    packer.packListLength(6);
    start.pack(packer, codec);
    final resources = this.resources.sorted();
    packer.packListLength(resources.length);
    for (final resource in resources) {
      resource.pack(packer, codec);
    }
    final exits = this.exits.sorted();
    packer.packListLength(exits.length);
    for (final exit in exits) {
      exit.pack(packer, codec);
    }
    if (keyResource == null) {
      packer.packListLength(0);
    } else {
      keyResource!.pack(packer, codec);
    }
    final entrances = entranceLinks.entries.sorted(compareSequentially([
      compare<MapEntry<(Node, Node), int>>((e) => e.key.$1),
      compare<MapEntry<(Node, Node), int>>((e) => e.key.$2),
    ]));
    packer.packMapLength(entrances.length);
    for (final entry in entrances) {
      packer.packListLength(2);
      entry.key.$1.pack(packer, codec);
      entry.key.$2.pack(packer, codec);
      packer.packInt(entry.value);
    }
    weights.pack(packer);
  }
}

Uint8List serializeNavigateArguments(NavigateArguments arguments, WorldCodec codec) {
  final packer = Packer();
  arguments.pack(packer, codec);
  return packer.takeBytes();
}

NavigateArguments deserializeNavigateArguments(Uint8List content, WorldCodec codec) {
  final unpacker = Unpacker(content);
  return NavigateArgumentsSerde.unpack(unpacker, codec);
}

Uint8List serializeNavigatePath(List<Node> path, WorldCodec codec) {
  final packer = Packer();
  packer.packListLength(path.length);
  for (final node in path) {
    node.pack(packer, codec);
  }
  return packer.takeBytes();
}

List<Node> deserializeNavigatePath(Uint8List content, WorldCodec codec) {
  final unpacker = Unpacker(content);
  final pathLen = unpacker.unpackListLength();
  final path = <Node>[];
  for (int i = 0; i < pathLen; i++) {
    final node = NodeSerde.unpack(unpacker, codec);
    path.add(node);
  }
  return path;
}

Uint8List serializePrecomputedNavigatePath(String worldHash, Map<NavigateArguments, List<Node>> paths, WorldCodec codec) {
  final packer = Packer();
  packer.packString(worldHash);
  final pathList = paths.entries.sortedBy((entry) => entry.key.identify);
  packer.packMapLength(pathList.length);
  for (final entry in pathList) {
    entry.key.pack(packer, codec);
    packer.packListLength(entry.value.length);
    for (final node in entry.value) {
      node.pack(packer, codec);
    }
  }
  return packer.takeBytes();
}

(String, Map<NavigateArguments, List<Node>>) deserializePrecomputedNavigatePath(Uint8List content, WorldCodec codec) {
  final unpacker = Unpacker(content);
  final worldHash = unpacker.unpackString();
  if (worldHash == null) throw FormatException();
  final pathsLen = unpacker.unpackMapLength();
  final paths = <NavigateArguments, List<Node>>{};
  for (int i = 0; i < pathsLen; i++) {
    final key = NavigateArgumentsSerde.unpack(unpacker, codec);
    final pathLen = unpacker.unpackListLength();
    final path = <Node>[];
    for (int i = 0; i < pathLen; i++) {
      final node = NodeSerde.unpack(unpacker, codec);
      path.add(node);
    }
    paths[key] = path;
  }
  return (worldHash, paths);
}

extension NavigateDoubleArgumentsSerde on NavigateDoubleArguments {
  static NavigateDoubleArguments unpack(Unpacker unpacker, WorldCodec codec) {
    final len = unpacker.unpackListLength();
    if (len != 7) throw FormatException();
    final start1 = NodeSerde.unpack(unpacker, codec);
    final start2 = NodeSerde.unpack(unpacker, codec);
    final resourcesLen = unpacker.unpackListLength();
    final resources = <Node>{};
    for (int i = 0; i < resourcesLen; i++) {
      final resource = NodeSerde.unpack(unpacker, codec);
      resources.add(resource);
    }
    final exitsLen = unpacker.unpackListLength();
    final exits = <Node>{};
    for (int i = 0; i < exitsLen; i++) {
      final exit = NodeSerde.unpack(unpacker, codec);
      exits.add(exit);
    }
    final keyResource = KeyResourceSerde.unpackNullable(unpacker, codec);
    final entranceLinks = unpacker.unpackMapLength();
    final entrances = <(Node, Node), int>{};
    for (int i = 0; i < entranceLinks; i++) {
      final len = unpacker.unpackListLength();
      if (len != 2) throw FormatException();
      final u = NodeSerde.unpack(unpacker, codec);
      final v = NodeSerde.unpack(unpacker, codec);
      final w = unpacker.unpackInt();
      if (w == null) throw FormatException();
      entrances[(u, v)] = w;
    }
    final weights = NavigateWeightsSerde.unpack(unpacker);
    return NavigateDoubleArguments(
      start1: start1,
      start2: start2,
      resources: resources,
      exits: exits,
      keyResource: keyResource,
      entranceLinks: entrances,
      weights: weights,
    );
  }

  void pack(Packer packer, WorldCodec codec) {
    packer.packListLength(7);
    start1.pack(packer, codec);
    start2.pack(packer, codec);
    final resources = this.resources.sorted();
    packer.packListLength(resources.length);
    for (final resource in resources) {
      resource.pack(packer, codec);
    }
    final exits = this.exits.sorted();
    packer.packListLength(exits.length);
    for (final exit in exits) {
      exit.pack(packer, codec);
    }
    if (keyResource == null) {
      packer.packListLength(0);
    } else {
      keyResource!.pack(packer, codec);
    }
    final entrances = entranceLinks.entries.sorted(compareSequentially([
      compare<MapEntry<(Node, Node), int>>((e) => e.key.$1),
      compare<MapEntry<(Node, Node), int>>((e) => e.key.$2),
    ]));
    packer.packMapLength(entrances.length);
    for (final entry in entrances) {
      packer.packListLength(2);
      entry.key.$1.pack(packer, codec);
      entry.key.$2.pack(packer, codec);
      packer.packInt(entry.value);
    }
    weights.pack(packer);
  }
}

Uint8List serializeNavigateDoubleArguments(NavigateDoubleArguments arguments, WorldCodec codec) {
  final packer = Packer();
  arguments.pack(packer, codec);
  return packer.takeBytes();
}

NavigateDoubleArguments deserializeNavigateDoubleArguments(Uint8List content, WorldCodec codec) {
  final unpacker = Unpacker(content);
  return NavigateDoubleArgumentsSerde.unpack(unpacker, codec);
}

/// 双人导航结果。
///
/// [resourceOwners] 记录每个资源点由谁顺路取得
/// 1 = 玩家一，2 = 玩家二，0 = 两人都会经过（共用，不标归属）
typedef DoubleRoutePath = ({
  List<Node> path1,
  List<Node> path2,
  Map<Node, int> resourceOwners,
});

extension DoubleRoutePathSerde on DoubleRoutePath {
  void pack(Packer packer, WorldCodec codec) {
    packer.packListLength(3);
    packer.packListLength(path1.length);
    for (final node in path1) {
      node.pack(packer, codec);
    }
    packer.packListLength(path2.length);
    for (final node in path2) {
      node.pack(packer, codec);
    }
    final owners = resourceOwners.entries.sortedBy((entry) => entry.key);
    packer.packMapLength(owners.length);
    for (final entry in owners) {
      entry.key.pack(packer, codec);
      packer.packInt(entry.value);
    }
  }

  static DoubleRoutePath unpack(Unpacker unpacker, WorldCodec codec) {
    final len = unpacker.unpackListLength();
    if (len != 3) throw FormatException();
    final path1Len = unpacker.unpackListLength();
    final path1 = <Node>[];
    for (int i = 0; i < path1Len; i++) {
      path1.add(NodeSerde.unpack(unpacker, codec));
    }
    final path2Len = unpacker.unpackListLength();
    final path2 = <Node>[];
    for (int i = 0; i < path2Len; i++) {
      path2.add(NodeSerde.unpack(unpacker, codec));
    }
    final ownersLen = unpacker.unpackMapLength();
    final owners = <Node, int>{};
    for (int i = 0; i < ownersLen; i++) {
      final node = NodeSerde.unpack(unpacker, codec);
      final owner = unpacker.unpackInt();
      if (owner == null) throw FormatException();
      owners[node] = owner;
    }
    return (path1: path1, path2: path2, resourceOwners: owners);
  }
}

Uint8List serializeNavigateDoubleResult(DoubleRoutePath result, WorldCodec codec) {
  final packer = Packer();
  result.pack(packer, codec);
  return packer.takeBytes();
}

DoubleRoutePath deserializeNavigateDoubleResult(Uint8List content, WorldCodec codec) {
  final unpacker = Unpacker(content);
  return DoubleRoutePathSerde.unpack(unpacker, codec);
}

Uint8List serializePrecomputedNavigateDoublePath(String worldHash, Map<NavigateDoubleArguments, DoubleRoutePath> paths, WorldCodec codec) {
  final packer = Packer();
  packer.packString(worldHash);
  final pathList = paths.entries.sortedBy((entry) => entry.key.identify);
  packer.packMapLength(pathList.length);
  for (final entry in pathList) {
    entry.key.pack(packer, codec);
    entry.value.pack(packer, codec);
  }
  return packer.takeBytes();
}

(String, Map<NavigateDoubleArguments, DoubleRoutePath>) deserializePrecomputedNavigateDoublePath(Uint8List content, WorldCodec codec) {
  final unpacker = Unpacker(content);
  final worldHash = unpacker.unpackString();
  if (worldHash == null) throw FormatException();
  final pathsLen = unpacker.unpackMapLength();
  final paths = <NavigateDoubleArguments, DoubleRoutePath>{};
  for (int i = 0; i < pathsLen; i++) {
    final key = NavigateDoubleArgumentsSerde.unpack(unpacker, codec);
    paths[key] = DoubleRoutePathSerde.unpack(unpacker, codec);
  }
  return (worldHash, paths);
}
