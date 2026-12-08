import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/classification.dart';
import 'package:idv_map_guides/core_data/worlds_base.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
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

const _corridorCurveTypeName = 'corridor_curve';

typedef _B2Arm = ({
  int dx,
  int dy,
  Direction outward,
  List<(Direction, B2EntranceFeatureType)> bends,
});

const _b2StairOffset = Position(x: 0, y: 1);
const _B2Arm _b2LeftArm = (
  dx: -2,
  dy: 0,
  outward: Direction.west,
  bends: [
    (Direction.north, B2EntranceFeatureType.bentUpward),
    (Direction.south, B2EntranceFeatureType.bentDownward),
  ],
);
const _B2Arm _b2RightArm = (
  dx: 2,
  dy: 0,
  outward: Direction.east,
  bends: [
    (Direction.north, B2EntranceFeatureType.bentUpward),
    (Direction.south, B2EntranceFeatureType.bentDownward),
  ],
);
const _B2Arm _b2DownArm = (
  dx: 0,
  dy: -2,
  outward: Direction.south,
  bends: [
    (Direction.west, B2EntranceFeatureType.bentLeftward),
    (Direction.east, B2EntranceFeatureType.bentRightward),
  ],
);

Rotation _inferB2Rotation(World world, GroundLayer layer, Position position, int structureId) {
  final rotations = <Rotation>[];
  for (final rotation in Rotation.values) {
    final stair = _b2StairOffset.toWorld(rotation, position.x, position.y);
    final cell = world.cell(layer, stair.x, stair.y);
    if (cell?.structureId == structureId && cell?.info.isStair == StairTransport.goUp) {
      rotations.add(rotation);
    }
  }
  return rotations.single;
}

B2EntranceFeatureType _inferB2ArmFeature(World world, GroundLayer layer, Position position, Rotation rotation, _B2Arm arm) {
  Cell? cellAt(int dx, int dy) {
    final p = Position(x: dx, y: dy).toWorld(rotation, position.x, position.y);
    return world.cell(layer, p.x, p.y);
  }
  final armCell = cellAt(arm.dx, arm.dy);
  if (armCell == null || armCell.structureId == null) return B2EntranceFeatureType.none;
  final inward = arm.outward.rotate(Rotation.cw180).rotate(rotation);
  if (armCell.info.getEdgeType(inward) != EdgeType.door) {
    return B2EntranceFeatureType.none;
  }
  switch (armCell.structureTypeName) {
    case corridorTypeName:
      return B2EntranceFeatureType.straight;
    case _corridorCurveTypeName:
      final (outwardDx, outwardDy) = arm.outward.dxy;
      for (final (bend, type) in arm.bends) {
        final (bendDx, bendDy) = bend.dxy;
        final farCell = cellAt(arm.dx + outwardDx + bendDx, arm.dy + outwardDy + bendDy);
        if (farCell?.structureId == armCell.structureId) return type;
      }
      throw StateError('unexpected $_corridorCurveTypeName at b2 entrance arm (${arm.dx}, ${arm.dy})');
    default:
      throw UnimplementedError('unexpected structure ${armCell.structureTypeName} at b2 entrance arm (${arm.dx}, ${arm.dy})');
  }
}

B2EntranceFeature _inferB2Feature(World world, PhosphorescenceDiseaseEntranceType entrance) {
  assert(entrance == PhosphorescenceDiseaseEntranceType.entranceRailway);
  final position = world.entrances[entrance]!.position;
  final layer = entrance.layer;
  final structureId = world.cell(layer, position.x, position.y)!.structureId!;
  final rotation = _inferB2Rotation(world, layer, position, structureId);
  return B2EntranceFeature(
    leftType: _inferB2ArmFeature(world, layer, position, rotation, _b2LeftArm),
    downType: _inferB2ArmFeature(world, layer, position, rotation, _b2DownArm),
    rightType: _inferB2ArmFeature(world, layer, position, rotation, _b2RightArm),
  );
}

EntranceFeature _inferEntranceFeature(World world, PhosphorescenceDiseaseEntranceType entrance) {
  return switch (entrance) {
    PhosphorescenceDiseaseEntranceType.entranceLeft ||
    PhosphorescenceDiseaseEntranceType.entranceRight => PhosphorescenceDiseaseEntranceFeature.b1(_inferB1Feature(world, entrance)),
    PhosphorescenceDiseaseEntranceType.entranceRailway => PhosphorescenceDiseaseEntranceFeature.b2(_inferB2Feature(world, entrance)),
    PhosphorescenceDiseaseEntranceType.main ||
    PhosphorescenceDiseaseEntranceType.minecartB2A ||
    PhosphorescenceDiseaseEntranceType.minecartB2B ||
    PhosphorescenceDiseaseEntranceType.minecartB3A ||
    PhosphorescenceDiseaseEntranceType.minecartB3B ||
    PhosphorescenceDiseaseEntranceType.minecartTransported => throw StateError('invalid entrance type'),
  };
}

({int maxX, int maxY, int minX, int minY})? _entranceThumbnail(BaseWorldsEnums world, PhosphorescenceDiseaseEntranceType entrance) {
  const entranceLeft = (minX: -1, maxX: 5, minY: -1, maxY: 5);
  const entranceRight = (minX: -5, maxX: 1, minY: -1, maxY: 5);
  const entranceLeftRevert = (minX: -5, maxX: 1, minY: -5, maxY: 1);
  const entranceRightRevert = (minX: -1, maxX: 5, minY: -5, maxY: 1);
  final isRevert = world == PhosphorescenceDiseaseNightmareWorlds.map20;
  return switch (entrance) {
    PhosphorescenceDiseaseEntranceType.entranceLeft => !isRevert ? entranceLeft : entranceLeftRevert,
    PhosphorescenceDiseaseEntranceType.entranceRight => !isRevert ? entranceRight : entranceRightRevert,
    PhosphorescenceDiseaseEntranceType.entranceRailway => null,
    PhosphorescenceDiseaseEntranceType.main ||
    PhosphorescenceDiseaseEntranceType.minecartB2A ||
    PhosphorescenceDiseaseEntranceType.minecartB2B ||
    PhosphorescenceDiseaseEntranceType.minecartB3A ||
    PhosphorescenceDiseaseEntranceType.minecartB3B ||
    PhosphorescenceDiseaseEntranceType.minecartTransported => throw StateError('invalid entrance type'),
  };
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
  map18,
  map19,
  map20;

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
    PhosphorescenceDiseaseNightmareWorlds.map18 => 18,
    PhosphorescenceDiseaseNightmareWorlds.map19 => 19,
    PhosphorescenceDiseaseNightmareWorlds.map20 => 20,
  };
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
  ];
  @override List<EntranceType> get validEntrances => const <EntranceType>[
    PhosphorescenceDiseaseEntranceType.entranceLeft,
    PhosphorescenceDiseaseEntranceType.entranceRight,
    PhosphorescenceDiseaseEntranceType.entranceRailway,
  ];
  @override String worldAssets(PhosphorescenceDiseaseNightmareWorlds world) => 'world_${world._assertIndex}.data';
  @override EntranceFeature inferEntranceFeature(World world, EntranceType entrance) => _inferEntranceFeature(world, entrance as PhosphorescenceDiseaseEntranceType);
  @override ({int maxX, int maxY, int minX, int minY})? entranceThumbnail(PhosphorescenceDiseaseNightmareWorlds world, EntranceType entrance) => _entranceThumbnail(world, entrance as PhosphorescenceDiseaseEntranceType);

  @override
  NavigateArguments navigateArguments(World world, EntranceType entrance) {
    final entranceNode = world.entranceNode(entrance)!;
    final exits = <Node>{};
    for (final minecart in [
      PhosphorescenceDiseaseEntranceType.minecartB2A,
      PhosphorescenceDiseaseEntranceType.minecartB2B,
      PhosphorescenceDiseaseEntranceType.minecartB3A,
      PhosphorescenceDiseaseEntranceType.minecartB3B,
    ]) {
      exits.add(world.entranceNode(minecart)!);
    }
    return NavigateArguments(
      start: entranceNode,
      resources: Set.of(world.resources),
      exits: exits,
    );
  }
}
