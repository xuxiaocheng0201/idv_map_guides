import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/classification.dart';
import 'package:idv_map_guides/core_data/structure_labels.dart';
import 'package:idv_map_guides/core_data/worlds_base.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';
import 'package:idv_map_guides/maps/the_bringer_of_doom/entrance.dart';
import 'package:idv_map_guides/maps/the_bringer_of_doom/feature.dart';
import 'package:idv_map_guides/maps/the_bringer_of_doom/layer.dart';
import 'package:idv_map_guides/maps/the_bringer_of_doom/serde.dart';

final Map<String, StructureLabelGetter> theBringerOfDoomStructureLabels = <String, StructureLabelGetter>{
  'restaurant': (s) => s.structureTheBringerOfDoomRestaurant,
  'theater': (s) => s.structureTheBringerOfDoomTheater,
  'partition_room': (s) => s.structureTheBringerOfDoomPartitionRoom,
  'book_gallery': (s) => s.structureTheBringerOfDoomBookGallery,
  'library': (s) => s.structureTheBringerOfDoomLibrary,
  'muse_room': (s) => s.structureTheBringerOfDoomMuseRoom,
  'barrel_room': (s) => s.structureTheBringerOfDoomBarrelRoom,
  'altar': (s) => s.structureTheBringerOfDoomAltar,
  'white_ladder_room': (s) => s.structureTheBringerOfDoomWhiteLadderRoom,
  'main_bedroom': (s) => s.structureTheBringerOfDoomMainBedroom,
  'five_bed_room': (s) => s.structureTheBringerOfDoomFiveBedRoom,
  'meeting_room': (s) => s.structureTheBringerOfDoomMeetingRoom,
  'floating_table': (s) => s.structureTheBringerOfDoomFloatingTable,
  'pots_room': (s) => s.structureTheBringerOfDoomPotsRoom,
  'prison': (s) => s.structureTheBringerOfDoomPrison,
  'break_stair_room': (s) => s.structureTheBringerOfDoomBreakStairRoom,
};

MainEntranceFeature _inferMainFeature(World world, TheBringerOfDoomEntranceType entrance) {
  assert (switch (entrance) {
    TheBringerOfDoomEntranceType.main => true,
    _ => false,
  });
  final position = world.entrances[entrance]!.position;
  final mainEntranceId = world.cell(entrance.layer, position.x, position.y)!.structureId!;
  final upDoor = position.add(0, 4);
  final leftDoor = position.add(-1, 1);
  final rightDoor = position.add(1, 1);
  final upDoorCell = world.cell(entrance.layer, upDoor.x, upDoor.y)!;
  final leftDoorCell = world.cell(entrance.layer, leftDoor.x, leftDoor.y)!;
  final rightDoorCell = world.cell(entrance.layer, rightDoor.x, rightDoor.y)!;
  return MainEntranceFeature(
    hasUpDoor: upDoorCell.structureId == mainEntranceId && upDoorCell.info.edgeNorth == EdgeType.door,
    hasLeftDoor: leftDoorCell.structureId == mainEntranceId && leftDoorCell.info.edgeWest == EdgeType.door,
    hasRightDoor: rightDoorCell.structureId == mainEntranceId && rightDoorCell.info.edgeEast == EdgeType.door,
  );
}

SideEntranceFeature _inferSideFeature(World world, TheBringerOfDoomEntranceType entrance) {
  assert (switch (entrance) {
    TheBringerOfDoomEntranceType.sideGround || TheBringerOfDoomEntranceType.sideSecond => true,
    _ => false,
  });
  final position = world.entrances[entrance]!.position;
  final sideEntranceId = world.cell(entrance.layer, position.x, position.y)!.structureId!;
  Direction? facing;
  for (final direction in Direction.values) {
    final (dx, dy) = direction.dxy;
    final facingPosition = position.add(dx, dy);
    final facingCell = world.cell(entrance.layer, facingPosition.x, facingPosition.y);
    if (facingCell?.structureId == sideEntranceId) {
      if (facing == null) {
        facing = direction;
      } else {
        return SideEntranceFeature.other;
      }
    }
  }
  if (facing == null) {
    for (final direction in Direction.values) {
      final (dx, dy) = direction.dxy;
      final facingPosition = position.add(dx, dy);
      final facingCell = world.cell(entrance.layer, facingPosition.x, facingPosition.y);
      if (facingCell != null) {
        if (facing == null) {
          facing = direction;
        } else {
          return SideEntranceFeature.other;
        }
      }
    }
    if (facing == null) {
      return SideEntranceFeature.other;
    }
  }
  return switch (facing) {
    Direction.north => SideEntranceFeature.south,
    Direction.east => SideEntranceFeature.west,
    Direction.south => SideEntranceFeature.north,
    Direction.west => SideEntranceFeature.east,
  };
}

EntranceFeature _inferEntranceFeature(World world, TheBringerOfDoomEntranceType entrance) {
  return switch (entrance) {
    TheBringerOfDoomEntranceType.main => TheBringerOfDoomEntranceFeature.main(_inferMainFeature(world, entrance)),
    TheBringerOfDoomEntranceType.sideGround || TheBringerOfDoomEntranceType.sideSecond => TheBringerOfDoomEntranceFeature.side(_inferSideFeature(world, entrance)),
    TheBringerOfDoomEntranceType.alterBasement || TheBringerOfDoomEntranceType.museTransport => throw StateError('invalid entrance type'),
  };
}

int _entranceLinks(TheBringerOfDoomEntranceType from, TheBringerOfDoomEntranceType to) {
  return switch (from) {
    TheBringerOfDoomEntranceType.main => switch (to) {
      TheBringerOfDoomEntranceType.main => 0,
      TheBringerOfDoomEntranceType.sideGround => 15,
      TheBringerOfDoomEntranceType.sideSecond => 15,
      TheBringerOfDoomEntranceType.alterBasement || TheBringerOfDoomEntranceType.museTransport => throw StateError('invalid dest'),
    },
    TheBringerOfDoomEntranceType.sideGround => switch (to) {
      TheBringerOfDoomEntranceType.main => 15,
      TheBringerOfDoomEntranceType.sideGround => 0,
      TheBringerOfDoomEntranceType.sideSecond => 20,
      TheBringerOfDoomEntranceType.alterBasement || TheBringerOfDoomEntranceType.museTransport => throw StateError('invalid dest'),
    },
    TheBringerOfDoomEntranceType.sideSecond => switch (to) {
      TheBringerOfDoomEntranceType.main => 8,
      TheBringerOfDoomEntranceType.sideGround => 20,
      TheBringerOfDoomEntranceType.sideSecond => 0,
      TheBringerOfDoomEntranceType.alterBasement || TheBringerOfDoomEntranceType.museTransport => throw StateError('invalid dest'),
    },
    TheBringerOfDoomEntranceType.alterBasement || TheBringerOfDoomEntranceType.museTransport => throw StateError('invalid dest'),
  };
}

NavigateInfos _navigateInfos(World world) {
  final extrances = world.entrances.keys.where((e) => e.displayable).toSet();
  final exitNodes = extrances.map((e) => world.entranceNode(e)!).toSet();
  final entranceLinks = <(EntranceType, EntranceType), int>{};
  for (final from in extrances) {
    for (final to in extrances) {
      if (from == to) continue;
      entranceLinks[(from, to)] = _entranceLinks(from as TheBringerOfDoomEntranceType, to as TheBringerOfDoomEntranceType);
    }
  }

  final alterNode = world.entranceNode(TheBringerOfDoomEntranceType.alterBasement);
  final museRoomNode = world.entranceNode(TheBringerOfDoomEntranceType.museTransport);
  if (alterNode != null && museRoomNode != null) {
    final keyResource = KeyResource(position: museRoomNode, transport: alterNode);
    return NavigateInfos(
      resources: Set.of(world.resources),
      possibleResources: Set.of(world.possibleResources),
      exits: exitNodes,
      entranceLinks: entranceLinks,
      keyResource: keyResource,
      navigateWeights: const NavigateWeights(
        normalWeight: 2,
        keyResourceWeight: 3,
        waitingWeight: 3,
      ),
    );
  }

  return NavigateInfos(
    resources: Set.of(world.resources),
    possibleResources: Set.of(world.possibleResources),
    exits: exitNodes,
    entranceLinks: entranceLinks,
  );
}

enum TheBringerOfDoomNoviceWorlds implements BaseWorldsEnums {
  onlyOne,
}

class TheBringerOfDoomNoviceWorldsProvider extends WorldsProvider<TheBringerOfDoomNoviceWorlds> {
  const TheBringerOfDoomNoviceWorldsProvider();
  @override WorldType get type => WorldType.theBringerOfDoom;
  @override WorldDifficulty get difficulty => WorldDifficulty.novice;
  @override Map<String, StructureLabelGetter> get structureLabels => theBringerOfDoomStructureLabels;
  @override WorldCodec get codec => theBringerOfDoomCodec;
  @override List<TheBringerOfDoomNoviceWorlds> get allWorlds => TheBringerOfDoomNoviceWorlds.values;
  @override List<GroundLayer> get allLayers => const <GroundLayer>[TheBringerOfDoomLayer.ground];
  @override List<EntranceType> get validEntrances => const <EntranceType>[TheBringerOfDoomEntranceType.main];
  @override String worldAssets(TheBringerOfDoomNoviceWorlds world) => 'world.data';
  @override EntranceFeature inferEntranceFeature(World world, EntranceType entrance) => _inferEntranceFeature(world, entrance as TheBringerOfDoomEntranceType);
  @override NavigateInfos navigateInfos(World world) => _navigateInfos(world);
}

enum TheBringerOfDoomEasyWorlds implements BaseWorldsEnums {
  northL,
  northFiveBed,
  northConcave,
  northRed,
  northRedDiagonal,
  eastH,
  eastT,
  eastTwoL,
  eastFlatHammer,
  eastHammer,
  eastFork,
  westL,
  westY,
  westZ,
  westCross,
  westReverseC,
  westLong1,
  westFork;

  String get _assets => switch (this) {
    northL => 'north_l',
    northFiveBed => 'north_five_bed',
    northConcave => 'north_concave',
    northRed => 'north_red',
    northRedDiagonal => 'north_red_diagonal',
    eastH => 'east_h',
    eastT => 'east_t',
    eastTwoL => 'east_two_l',
    eastFlatHammer => 'east_flat_hammer',
    eastHammer => 'east_hammer',
    eastFork => 'east_fork',
    westL => 'west_l',
    westY => 'west_y',
    westZ => 'west_z',
    westCross => 'west_cross',
    westReverseC => 'west_reverse_c',
    westLong1 => 'west_long_1',
    westFork => 'west_fork',
  };
}

class TheBringerOfDoomEasyWorldsProvider extends WorldsProvider<TheBringerOfDoomEasyWorlds> {
  const TheBringerOfDoomEasyWorldsProvider();
  @override WorldType get type => WorldType.theBringerOfDoom;
  @override WorldDifficulty get difficulty => WorldDifficulty.easy;
  @override Map<String, StructureLabelGetter> get structureLabels => theBringerOfDoomStructureLabels;
  @override WorldCodec get codec => theBringerOfDoomCodec;
  @override List<TheBringerOfDoomEasyWorlds> get allWorlds => TheBringerOfDoomEasyWorlds.values;
  @override List<GroundLayer> get allLayers => const <GroundLayer>[TheBringerOfDoomLayer.ground];
  @override List<EntranceType> get validEntrances => const <EntranceType>[TheBringerOfDoomEntranceType.main, TheBringerOfDoomEntranceType.sideGround];
  @override String worldAssets(TheBringerOfDoomEasyWorlds world) => 'world_${world._assets}.data';
  @override EntranceFeature inferEntranceFeature(World world, EntranceType entrance) => _inferEntranceFeature(world, entrance as TheBringerOfDoomEntranceType);
  @override NavigateInfos navigateInfos(World world) => _navigateInfos(world);
}

enum TheBringerOfDoomNormalWorlds implements BaseWorldsEnums {
  northT,
  northConcave,
  northRed,
  northRedDiagonal,
  southL,
  southBarb,
  eastL,
  eastFlatHammer,
  eastHammer,
  westC,
  westT,
  westY,
  westZ,
  westCactus,
  westCross,
  westCornor,
  westPots,
  westFork;

  String get _assets => switch (this) {
    northT => 'north_t',
    northConcave => 'north_concave',
    northRed => 'north_red',
    northRedDiagonal => 'north_red_diagonal',
    southL => 'south_l',
    southBarb => 'south_barb',
    eastL => 'east_l',
    eastFlatHammer => 'east_flat_hammer',
    eastHammer => 'east_hammer',
    westC => 'west_c',
    westT => 'west_t',
    westY => 'west_y',
    westZ => 'west_z',
    westCactus => 'west_cactus',
    westCross => 'west_cross',
    westCornor => 'west_cornor',
    westPots => 'west_pots',
    westFork => 'west_fork',
  };
}

class TheBringerOfDoomNormalWorldsProvider extends WorldsProvider<TheBringerOfDoomNormalWorlds> {
  const TheBringerOfDoomNormalWorldsProvider();
  @override WorldType get type => WorldType.theBringerOfDoom;
  @override WorldDifficulty get difficulty => WorldDifficulty.normal;
  @override Map<String, StructureLabelGetter> get structureLabels => theBringerOfDoomStructureLabels;
  @override WorldCodec get codec => theBringerOfDoomCodec;
  @override List<TheBringerOfDoomNormalWorlds> get allWorlds => TheBringerOfDoomNormalWorlds.values;
  @override List<GroundLayer> get allLayers => const <GroundLayer>[TheBringerOfDoomLayer.ground, TheBringerOfDoomLayer.second];
  @override List<EntranceType> get validEntrances => const <EntranceType>[TheBringerOfDoomEntranceType.main, TheBringerOfDoomEntranceType.sideGround, TheBringerOfDoomEntranceType.sideSecond];
  @override String worldAssets(TheBringerOfDoomNormalWorlds world) => 'world_${world._assets}.data';
  @override EntranceFeature inferEntranceFeature(World world, EntranceType entrance) => _inferEntranceFeature(world, entrance as TheBringerOfDoomEntranceType);
  @override NavigateInfos navigateInfos(World world) => _navigateInfos(world);
}

enum TheBringerOfDoomHardWorlds implements BaseWorldsEnums {
  north1,
  north1Sofa,
  north4,
  north4Safe,
  northT,
  northConcave,
  northRed,
  northRedDiagonal,
  southL,
  southOrz,
  southThreeMissingOne,
  southCross,
  southRed,
  eastL,
  eastThreeL,
  eastTwoL,
  eastForfeit,
  eastHammer,
  eastStair,
  westY,
  westYFrog,
  westFlipT,
  westOppositeT,
  westDiagonal,
  westPots,
  westHammer1,
  westHammer2,
  westHammerLantern,
  westFork;

  String get _assets => switch (this) {
    north1 => 'north_1',
    north1Sofa => 'north_1_sofa',
    north4 => 'north_4',
    north4Safe => 'north_4_safe',
    northT => 'north_t',
    northConcave => 'north_concave',
    northRed => 'north_red',
    northRedDiagonal => 'north_red_diagonal',
    southL => 'south_l',
    southOrz => 'south_orz',
    southThreeMissingOne => 'south_three_missing_one',
    southCross => 'south_cross',
    southRed => 'south_red',
    eastL => 'east_l',
    eastThreeL => 'east_three_l',
    eastTwoL => 'east_two_l',
    eastForfeit => 'east_forfeit',
    eastHammer => 'east_hammer',
    eastStair => 'east_stair',
    westY => 'west_y',
    westYFrog => 'west_y_frog',
    westFlipT => 'west_flip_t',
    westOppositeT => 'west_opposite_t',
    westDiagonal => 'west_diagonal',
    westPots => 'west_pots',
    westHammer1 => 'west_hammer_1',
    westHammer2 => 'west_hammer_2',
    westHammerLantern => 'west_hammer_lantern',
    westFork => 'west_fork',
  };
}

class TheBringerOfDoomHardWorldsProvider extends WorldsProvider<TheBringerOfDoomHardWorlds> {
  const TheBringerOfDoomHardWorldsProvider();
  @override WorldType get type => WorldType.theBringerOfDoom;
  @override WorldDifficulty get difficulty => WorldDifficulty.hard;
  @override Map<String, StructureLabelGetter> get structureLabels => theBringerOfDoomStructureLabels;
  @override WorldCodec get codec => theBringerOfDoomCodec;
  @override List<TheBringerOfDoomHardWorlds> get allWorlds => TheBringerOfDoomHardWorlds.values;
  @override List<GroundLayer> get allLayers => const <GroundLayer>[TheBringerOfDoomLayer.ground, TheBringerOfDoomLayer.second];
  @override List<EntranceType> get validEntrances => const <EntranceType>[TheBringerOfDoomEntranceType.main, TheBringerOfDoomEntranceType.sideGround, TheBringerOfDoomEntranceType.sideSecond];
  @override String worldAssets(TheBringerOfDoomHardWorlds world) => 'world_${world._assets}.data';
  @override EntranceFeature inferEntranceFeature(World world, EntranceType entrance) => _inferEntranceFeature(world, entrance as TheBringerOfDoomEntranceType);
  @override NavigateInfos navigateInfos(World world) => _navigateInfos(world);
}

enum TheBringerOfDoomNightmareWorlds implements BaseWorldsEnums {
  northB,
  northZ1,
  northCactus,
  northLoop,
  northStair,
  southThreeRed,
  southH,
  southFloating,
  southWhiteRoom,
  eastC,
  east1Lightning,
  eastCactus,
  eastBreakC,
  eastShortT,
  eastLongZ,
  west11,
  westZ,
  westMeetingRoom,
  westFlipT,
  westCross,
  westVertical1BookGallery,
  westVertical1Corner,
  westVertical5Bed,
  westVerticalL,
  westVerticalCornerStair,
  westStair1;

  String get _assets => switch (this) {
    northB => 'north_b',
    northZ1 => 'north_z_1',
    northCactus => 'north_cactus',
    northLoop => 'north_loop',
    northStair => 'north_stair',
    southThreeRed => 'south_three_red',
    southH => 'south_h',
    southFloating => 'south_floating',
    southWhiteRoom => 'south_white_room',
    eastC => 'east_c',
    east1Lightning => 'east_1_lightning',
    eastCactus => 'east_cactus',
    eastBreakC => 'east_break_c',
    eastShortT => 'east_short_t',
    eastLongZ => 'east_long_z',
    west11 => 'west_11',
    westZ => 'west_z',
    westMeetingRoom => 'west_meeting_room',
    westFlipT => 'west_flip_t',
    westCross => 'west_cross',
    westVertical1BookGallery => 'west_vertical_1_book_gallery',
    westVertical1Corner => 'west_vertical_1_corner',
    westVertical5Bed => 'west_vertical_5_bed',
    westVerticalL => 'west_vertical_l',
    westVerticalCornerStair => 'west_vertical_corner_stair',
    westStair1 => 'west_stair_1',
  };
}

class TheBringerOfDoomNightmareWorldsProvider extends WorldsProvider<TheBringerOfDoomNightmareWorlds> {
  const TheBringerOfDoomNightmareWorldsProvider();
  @override WorldType get type => WorldType.theBringerOfDoom;
  @override WorldDifficulty get difficulty => WorldDifficulty.nightmare;
  @override Map<String, StructureLabelGetter> get structureLabels => theBringerOfDoomStructureLabels;
  @override WorldCodec get codec => theBringerOfDoomCodec;
  @override List<TheBringerOfDoomNightmareWorlds> get allWorlds => TheBringerOfDoomNightmareWorlds.values;
  @override List<GroundLayer> get allLayers => const <GroundLayer>[TheBringerOfDoomLayer.ground, TheBringerOfDoomLayer.second, TheBringerOfDoomLayer.basement];
  @override List<EntranceType> get validEntrances => const <EntranceType>[TheBringerOfDoomEntranceType.main, TheBringerOfDoomEntranceType.sideSecond];
  @override String worldAssets(TheBringerOfDoomNightmareWorlds world) => 'world_${world._assets}.data';
  @override EntranceFeature inferEntranceFeature(World world, EntranceType entrance) => _inferEntranceFeature(world, entrance as TheBringerOfDoomEntranceType);
  @override NavigateInfos navigateInfos(World world) => _navigateInfos(world);
}
