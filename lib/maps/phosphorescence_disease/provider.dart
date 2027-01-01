import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/classification.dart';
import 'package:idv_map_guides/core_data/worlds_base.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/entrance.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/feature.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/layer.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/serde.dart';

B1EntranceFeature _inferB1Feature(World world, PhosphorescenceDiseaseEntranceType entrance) {
  assert (switch (entrance) {
    PhosphorescenceDiseaseEntranceType.entranceLeft || PhosphorescenceDiseaseEntranceType.entranceRight => true,
    _ => false,
  });
  final position = world.entrances[entrance]!.position;
  final direction = switch (entrance) {
    PhosphorescenceDiseaseEntranceType.entranceLeft => Direction.east,
    PhosphorescenceDiseaseEntranceType.entranceRight => Direction.west,
    _ => throw StateError('invalid entrance type'),
  };
  var cells = 0;
  var pos = position;
  while (true) {
    final (dx, dy) = direction.dxy;
    final next = pos.add(dx, dy);
    final cell = world.cell(entrance.layer, next.x, next.y);
    if (cell == null || cell.structureId == null) break;
    if (cell.structureTypeName != corridorTypeName) break;
    cells += 1;
    pos = next;
  }
  return B1EntranceFeature(cells: cells);
}

EntranceFeature _inferEntranceFeature(World world, PhosphorescenceDiseaseEntranceType entrance) {
  return switch (entrance) {
    PhosphorescenceDiseaseEntranceType.entranceLeft ||
    PhosphorescenceDiseaseEntranceType.entranceRight => _inferB1Feature(world, entrance),
    PhosphorescenceDiseaseEntranceType.main ||
    PhosphorescenceDiseaseEntranceType.churchB4 ||
    PhosphorescenceDiseaseEntranceType.starTransport => throw StateError('invalid entrance type'),
  };
}

({int maxX, int maxY, int minX, int minY})? _entranceThumbnail(BaseWorldsEnums world, PhosphorescenceDiseaseEntranceType entrance) {
  const entranceLeft = (minX: -1, maxX: 5, minY: -1, maxY: 5);
  const entranceRight = (minX: -5, maxX: 1, minY: -1, maxY: 5);
  return switch (entrance) {
    PhosphorescenceDiseaseEntranceType.entranceLeft => entranceLeft,
    PhosphorescenceDiseaseEntranceType.entranceRight => entranceRight,
    PhosphorescenceDiseaseEntranceType.main ||
    PhosphorescenceDiseaseEntranceType.churchB4 ||
    PhosphorescenceDiseaseEntranceType.starTransport => throw StateError('invalid entrance type'),
  };
}

const String _minecartTypeName = 'minecart';
const String _workingRoomTypeName = 'room_working';

Set<Node> _workingRoomResources(World world) {
  final ids = world.rooms[_workingRoomTypeName];
  if (ids == null) return <Node>{};
  final result = <Node>{};
  for (final id in ids) {
    final placed = world.structures[id];
    if (placed == null) continue;
    if (placed.layer != PhosphorescenceDiseaseLayer.level2) continue;
    for (final node in world.structureResources(id)) {
      if (world.possibleResources.contains(node)) result.add(node);
    }
  }
  return result;
}

Set<Node> _minecartExitNodes(World world) {
  return world.structures.values
      .where((placed) => placed.structure.name == _minecartTypeName)
      .map((placed) => Node(placed.layer, placed.originX, placed.originY))
      .toSet();
}

NavigateInfos _navigateInfos(World world) {
  final churchNode = world.entranceNode(PhosphorescenceDiseaseEntranceType.churchB4);
  final starRoomNode = world.entranceNode(PhosphorescenceDiseaseEntranceType.starTransport);
  KeyResource? keyResource;
  if (churchNode != null && starRoomNode != null) {
    keyResource = KeyResource(position: starRoomNode, transport: churchNode);
  }
  final workingResources = _workingRoomResources(world);
  return NavigateInfos(
    resources: <Node>{...world.resources, ...workingResources},
    possibleResources: world.possibleResources.difference(workingResources),
    exits: _minecartExitNodes(world),
    keyResource: keyResource,
  );
}

enum PhosphorescenceDiseaseHardWorlds implements BaseWorldsEnums {
  map1,
  map2,
  map3,
  map4,
  map5,
  map7,
  map8,
  map10,
  map11,
  map12,
  map13,
  map15,
  map16,
  map17,
  map18,
  map19,
  map21,
  map22,
  map23,
  map24,
  map25;

  int get _assertIndex => switch (this) {
    PhosphorescenceDiseaseHardWorlds.map1 => 1,
    PhosphorescenceDiseaseHardWorlds.map2 => 2,
    PhosphorescenceDiseaseHardWorlds.map3 => 3,
    PhosphorescenceDiseaseHardWorlds.map4 => 4,
    PhosphorescenceDiseaseHardWorlds.map5 => 5,
    PhosphorescenceDiseaseHardWorlds.map7 => 7,
    PhosphorescenceDiseaseHardWorlds.map8 => 8,
    PhosphorescenceDiseaseHardWorlds.map10 => 10,
    PhosphorescenceDiseaseHardWorlds.map11 => 11,
    PhosphorescenceDiseaseHardWorlds.map12 => 12,
    PhosphorescenceDiseaseHardWorlds.map13 => 13,
    PhosphorescenceDiseaseHardWorlds.map15 => 15,
    PhosphorescenceDiseaseHardWorlds.map16 => 16,
    PhosphorescenceDiseaseHardWorlds.map17 => 17,
    PhosphorescenceDiseaseHardWorlds.map18 => 18,
    PhosphorescenceDiseaseHardWorlds.map19 => 19,
    PhosphorescenceDiseaseHardWorlds.map21 => 21,
    PhosphorescenceDiseaseHardWorlds.map22 => 22,
    PhosphorescenceDiseaseHardWorlds.map23 => 23,
    PhosphorescenceDiseaseHardWorlds.map24 => 24,
    PhosphorescenceDiseaseHardWorlds.map25 => 25,
  };

  int get worldIndex => _assertIndex;
}

class PhosphorescenceDiseaseWorldsHardProvider extends WorldsProvider<PhosphorescenceDiseaseHardWorlds> {
  const PhosphorescenceDiseaseWorldsHardProvider();
  @override WorldType get type => WorldType.phosphorescenceDisease;
  @override WorldDifficulty get difficulty => WorldDifficulty.hard;
  @override WorldCodec get codec => phosphorescenceDiseaseCodec;
  @override List<PhosphorescenceDiseaseHardWorlds> get allWorlds => PhosphorescenceDiseaseHardWorlds.values;
  @override List<GroundLayer> get allLayers => const <GroundLayer>[
    PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseLayer.level2,
    PhosphorescenceDiseaseLayer.level3,
  ];
  @override List<EntranceType> get validEntrances => const <EntranceType>[
    PhosphorescenceDiseaseEntranceType.entranceLeft,
    PhosphorescenceDiseaseEntranceType.entranceRight,
  ];
  @override String worldAssets(PhosphorescenceDiseaseHardWorlds world) => 'world_${world._assertIndex}.data';
  @override EntranceFeature inferEntranceFeature(World world, EntranceType entrance) => _inferEntranceFeature(world, entrance as PhosphorescenceDiseaseEntranceType);
  @override ({int maxX, int maxY, int minX, int minY})? entranceThumbnail(PhosphorescenceDiseaseHardWorlds world, EntranceType entrance) => _entranceThumbnail(world, entrance as PhosphorescenceDiseaseEntranceType);
  @override NavigateInfos navigateInfos(World world) => _navigateInfos(world);
}

enum PhosphorescenceDiseaseNightmareWorlds implements BaseWorldsEnums {
  map1,
  map2,
  map3,
  map4,
  map5,
  map6,
  map7,
  map8,
  map9,
  map10,
  map11,
  map12,
  map13,
  map14,
  map15,
  map16,
  map17,
  map19,
  map20,
  map21,
  map22,
  map23,
  map24,
  map25,
  map26,
  map27,
  map28,
  map29,
  map30,
  map31,
  map32,
  map33,
  map34,
  map35;

  int get _assertIndex => switch (this) {
    PhosphorescenceDiseaseNightmareWorlds.map1 => 1,
    PhosphorescenceDiseaseNightmareWorlds.map2 => 2,
    PhosphorescenceDiseaseNightmareWorlds.map3 => 3,
    PhosphorescenceDiseaseNightmareWorlds.map4 => 4,
    PhosphorescenceDiseaseNightmareWorlds.map5 => 5,
    PhosphorescenceDiseaseNightmareWorlds.map6 => 6,
    PhosphorescenceDiseaseNightmareWorlds.map7 => 7,
    PhosphorescenceDiseaseNightmareWorlds.map8 => 8,
    PhosphorescenceDiseaseNightmareWorlds.map9 => 9,
    PhosphorescenceDiseaseNightmareWorlds.map10 => 10,
    PhosphorescenceDiseaseNightmareWorlds.map11 => 11,
    PhosphorescenceDiseaseNightmareWorlds.map12 => 12,
    PhosphorescenceDiseaseNightmareWorlds.map13 => 13,
    PhosphorescenceDiseaseNightmareWorlds.map14 => 14,
    PhosphorescenceDiseaseNightmareWorlds.map15 => 15,
    PhosphorescenceDiseaseNightmareWorlds.map16 => 16,
    PhosphorescenceDiseaseNightmareWorlds.map17 => 17,
    PhosphorescenceDiseaseNightmareWorlds.map19 => 19,
    PhosphorescenceDiseaseNightmareWorlds.map20 => 20,
    PhosphorescenceDiseaseNightmareWorlds.map21 => 21,
    PhosphorescenceDiseaseNightmareWorlds.map22 => 22,
    PhosphorescenceDiseaseNightmareWorlds.map23 => 23,
    PhosphorescenceDiseaseNightmareWorlds.map24 => 24,
    PhosphorescenceDiseaseNightmareWorlds.map25 => 25,
    PhosphorescenceDiseaseNightmareWorlds.map26 => 26,
    PhosphorescenceDiseaseNightmareWorlds.map27 => 27,
    PhosphorescenceDiseaseNightmareWorlds.map28 => 28,
    PhosphorescenceDiseaseNightmareWorlds.map29 => 29,
    PhosphorescenceDiseaseNightmareWorlds.map30 => 30,
    PhosphorescenceDiseaseNightmareWorlds.map31 => 31,
    PhosphorescenceDiseaseNightmareWorlds.map32 => 32,
    PhosphorescenceDiseaseNightmareWorlds.map33 => 33,
    PhosphorescenceDiseaseNightmareWorlds.map34 => 34,
    PhosphorescenceDiseaseNightmareWorlds.map35 => 35,
  };

  int get worldIndex => _assertIndex;
}

class PhosphorescenceDiseaseWorldsNightmareProvider extends WorldsProvider<PhosphorescenceDiseaseNightmareWorlds> {
  const PhosphorescenceDiseaseWorldsNightmareProvider();
  @override WorldType get type => WorldType.phosphorescenceDisease;
  @override WorldDifficulty get difficulty => WorldDifficulty.nightmare;
  @override WorldCodec get codec => phosphorescenceDiseaseCodec;
  @override List<PhosphorescenceDiseaseNightmareWorlds> get allWorlds => PhosphorescenceDiseaseNightmareWorlds.values;
  @override List<GroundLayer> get allLayers => const <GroundLayer>[
    PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseLayer.level2,
    PhosphorescenceDiseaseLayer.level3,
    PhosphorescenceDiseaseLayer.level4,
  ];
  @override List<EntranceType> get validEntrances => const <EntranceType>[
    PhosphorescenceDiseaseEntranceType.entranceLeft,
    PhosphorescenceDiseaseEntranceType.entranceRight,
  ];
  @override String worldAssets(PhosphorescenceDiseaseNightmareWorlds world) => 'world_${world._assertIndex}.data';
  @override EntranceFeature inferEntranceFeature(World world, EntranceType entrance) => _inferEntranceFeature(world, entrance as PhosphorescenceDiseaseEntranceType);
  @override ({int maxX, int maxY, int minX, int minY})? entranceThumbnail(PhosphorescenceDiseaseNightmareWorlds world, EntranceType entrance) => _entranceThumbnail(world, entrance as PhosphorescenceDiseaseEntranceType);
  @override NavigateInfos navigateInfos(World world) => _navigateInfos(world);
  @override NavigateSettings defaultNavigateSettings() => NavigateSettings(useKeyResource: false);
}
