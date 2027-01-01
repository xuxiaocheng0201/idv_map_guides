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
  'table_root': (s) => s.structurePhosphorescenceDiseaseTableRoot,
  'table_underground': (s) => s.structurePhosphorescenceDiseaseTableUnderground,
};

final Map<String, LayerStructureLabelGetter> phosphorescenceDiseaseLayerStructureLabels = <String, LayerStructureLabelGetter>{
  'room_working': (s, layer) => layer == PhosphorescenceDiseaseLayer.level2 ? s.structurePhosphorescenceDiseaseRoomWorking : null,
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
      PhosphorescenceDiseaseEntranceType.churchB4 => 'B4赐福地',
      PhosphorescenceDiseaseEntranceType.starTransport => '寰星房传送',
    };
  }
}

extension B1EntranceFeatureL10n on B1EntranceFeature {
  String label(BuildContext context) => S.of(context).entranceFeaturePhosphorescenceDiseaseB1(cells);
}

extension PhosphorescenceDiseaseHardWorldsL10n on PhosphorescenceDiseaseHardWorlds {
  String label(BuildContext context) {
    return S.of(context).worldPhosphorescenceDiseaseHard(worldIndex);
  }
}

extension PhosphorescenceDiseaseNightmareWorldsL10n on PhosphorescenceDiseaseNightmareWorlds {
  String label(BuildContext context) {
    return S.of(context).worldPhosphorescenceDiseaseNightmare(worldIndex);
  }
}
