import 'package:flutter/widgets.dart';
import 'package:idv_map_guides/core_data/structure_labels_ui.dart';
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/entrance.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/feature.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/layer.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/provider.dart';

final Map<String, StructureLabelGetter> phosphorescenceDiseaseStructureLabels = <String, StructureLabelGetter>{
  'room_alter': (s) => s.structurePhosphorescenceDiseaseRoomAlter,
  'star_room': (s) => s.structurePhosphorescenceDiseaseStarRoom,
  'crystal_room': (s) => s.structurePhosphorescenceDiseaseCrystalRoom,
  'puppet_room': (s) => s.structurePhosphorescenceDiseasePuppetRoom,
  'repair_room': (s) => s.structurePhosphorescenceDiseaseRepairRoom,
  'punch_press_room': (s) => s.structurePhosphorescenceDiseasePunchPressRoom,
  'smelt_room': (s) => s.structurePhosphorescenceDiseaseSmeltRoom,
  'room_old_smelt': (s) => s.structurePhosphorescenceDiseaseRoomOldSmelt,
  'boiler': (s) => s.structurePhosphorescenceDiseaseBoiler,
  'racing_room': (s) => s.structurePhosphorescenceDiseaseRacingRoom,
  'church': (s) => s.structurePhosphorescenceDiseaseChurch,
};

extension PhosphorescenceDiseaseLayerL10n on PhosphorescenceDiseaseLayer {
  String label(BuildContext context) {
    return switch (this) {
      PhosphorescenceDiseaseLayer.level1 => S.of(context).layerPhosphorescenceDisease1,
      PhosphorescenceDiseaseLayer.level2 => S.of(context).layerPhosphorescenceDisease2,
      PhosphorescenceDiseaseLayer.level3 => S.of(context).layerPhosphorescenceDisease3,
      PhosphorescenceDiseaseLayer.level4 => S.of(context).layerPhosphorescenceDisease4,
    };
  }
}

extension PhosphorescenceDiseaseEntranceTypeL10n on PhosphorescenceDiseaseEntranceType {
  String label(BuildContext context) {
    return switch (this) {
      PhosphorescenceDiseaseEntranceType.main => '矿井',
      PhosphorescenceDiseaseEntranceType.entranceLeft => S.of(context).entranceTypePhosphorescenceDiseaseTurnLeft,
      PhosphorescenceDiseaseEntranceType.entranceRight => S.of(context).entranceTypePhosphorescenceDiseaseTurnRight,
      PhosphorescenceDiseaseEntranceType.stonecutter => '切石机',
      PhosphorescenceDiseaseEntranceType.churchB4 => 'B4教堂',
      PhosphorescenceDiseaseEntranceType.starTransport => '寰星房传送',
    };
  }
}

extension B1EntranceFeatureL10n on B1EntranceFeature {
  String label(BuildContext context) => S.of(context).entranceFeaturePhosphorescenceDiseaseB1(cells);
}

extension B2EntranceFeatureL10n on B2EntranceFeature {
  String label(BuildContext context) {
    final s = S.of(context);
    final sb = StringBuffer();
    switch (leftType) {
      case B2EntranceFeatureType.none:
        return s.entranceFeaturePhosphorescenceDiseaseB2LeftNo;
      case B2EntranceFeatureType.straight:
        sb.write(s.entranceFeaturePhosphorescenceDiseaseB2LeftStraight);
        break;
      case B2EntranceFeatureType.bentUpward:
        sb.write(s.entranceFeaturePhosphorescenceDiseaseB2LeftUpwardBent);
        break;
      case B2EntranceFeatureType.bentDownward:
        sb.write(s.entranceFeaturePhosphorescenceDiseaseB2LeftDownwardBent);
        break;
      case B2EntranceFeatureType.bentLeftward:
      case B2EntranceFeatureType.bentRightward:
        throw StateError('unreachable');
    }
    sb.write('-');
    switch ((downType, rightType)) {
      case (B2EntranceFeatureType.none, B2EntranceFeatureType.none):
        return s.entranceFeaturePhosphorescenceDiseaseB2LeftOnly;

      case (B2EntranceFeatureType.none, B2EntranceFeatureType.straight):
        sb.write(s.entranceFeaturePhosphorescenceDiseaseB2RightStraight);
        break;
      case (B2EntranceFeatureType.none, B2EntranceFeatureType.bentUpward):
        sb.write(s.entranceFeaturePhosphorescenceDiseaseB2RightUpwardBent);
        break;
      case (B2EntranceFeatureType.none, B2EntranceFeatureType.bentDownward):
        sb.write(s.entranceFeaturePhosphorescenceDiseaseB2RightDownwardBent);
        break;
      case (B2EntranceFeatureType.none, B2EntranceFeatureType.bentLeftward):
      case (B2EntranceFeatureType.none, B2EntranceFeatureType.bentRightward):
        throw StateError('unreachable');

      case (B2EntranceFeatureType.straight, B2EntranceFeatureType.none):
        sb.write(s.entranceFeaturePhosphorescenceDiseaseB2DownStraight);
        break;
      case (B2EntranceFeatureType.bentLeftward, B2EntranceFeatureType.none):
        sb.write(s.entranceFeaturePhosphorescenceDiseaseB2DownLeftwardBent);
        break;
      case (B2EntranceFeatureType.bentRightward, B2EntranceFeatureType.none):
        sb.write(s.entranceFeaturePhosphorescenceDiseaseB2DownRightwardBent);
        break;
      case (B2EntranceFeatureType.bentUpward, B2EntranceFeatureType.none):
      case (B2EntranceFeatureType.bentDownward, B2EntranceFeatureType.none):
        throw StateError('unreachable');

      case (_, _):
        sb.write(s.entranceFeaturePhosphorescenceDiseaseB2Both);
        break;
    }
    return sb.toString();
  }
}

extension PhosphorescenceDiseaseEntranceFeatureL10n on PhosphorescenceDiseaseEntranceFeature {
  String label(BuildContext context) => switch (this) {
    final B1EntranceFeatureValue v => v.feature.label(context),
    final B2EntranceFeatureValue v => v.feature.label(context),
  };
}

extension PhosphorescenceDiseaseNightmareWorldsL10n on PhosphorescenceDiseaseNightmareWorlds {
  String label(BuildContext context) {
    return S.of(context).worldPhosphorescenceDiseaseNightmare(worldIndex);
  }
}
