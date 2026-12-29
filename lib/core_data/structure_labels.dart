import 'package:flutter/widgets.dart';
import 'package:idv_map_guides/generated/l10n.dart';

final Map<String, String Function(S)> _structureLabels = {
  // 厄运之女
  'restaurant': (s) => s.structureDiningRoom,
  'room_restaurant': (s) => s.structureDiningRoom,
  'theater': (s) => s.structureTheater,
  'partition_room': (s) => s.structurePartitionRoom,
  'book_gallery': (s) => s.structureBookGallery,
  'library': (s) => s.structureLibrary,
  'muse_room': (s) => s.structureMuseRoom,
  'barrel_room': (s) => s.structureBarrelRoom,
  'altar': (s) => s.structureAltar,
  'room_alter': (s) => s.structureAltar,
  'white_ladder_room': (s) => s.structureWhiteLadderRoom,
  'main_bedroom': (s) => s.structureMainBedroom,
  'five_bed_room': (s) => s.structureFiveBedRoom,
  'meeting_room': (s) => s.structureMeetingRoom,
  'floating_table': (s) => s.structureFloatingTable,
  'pots_room': (s) => s.structurePotsRoom,
  'prison': (s) => s.structurePrison,
  'break_stair_room': (s) => s.structureBreakStairRoom,

  // 磷光症
  'star_room': (s) => s.structureStarRoom,
  'crystal_room': (s) => s.structureCrystalRoom,
  'puppet_room': (s) => s.structurePuppetRoom,
  'repair_room': (s) => s.structureRepairRoom,
  'punch_press_room': (s) => s.structurePunchPressRoom,
  'smelt_room': (s) => s.structureSmeltRoom,
  'room_old_smelt': (s) => s.structureOldSmeltRoom,
  'boiler': (s) => s.structureBoilerRoom,
  'racing_room': (s) => s.structureParkourRoom,
  'bottle_room': (s) => s.structureBottleRoom,
  'church': (s) => s.structureChurch,
};

String _baseStructureTypeName(String typeName) {
  for (final suffix in const ['_lower', '_upper']) {
    if (typeName.endsWith(suffix)) {
      return typeName.substring(0, typeName.length - suffix.length);
    }
  }
  return typeName;
}

String? structureLabel(BuildContext context, String typeName) {
  final baseName = _baseStructureTypeName(typeName);
  final getter = _structureLabels[baseName];
  if (getter == null) return null;
  return getter(S.of(context));
}
