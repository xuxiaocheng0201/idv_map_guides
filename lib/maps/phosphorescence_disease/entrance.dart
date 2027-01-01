import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/layer.dart';

enum PhosphorescenceDiseaseEntranceType implements EntranceType {
  main,
  entranceLeft,
  entranceRight,
  churchB4,
  starTransport;

  @override
  int get code => index;

  @override
  bool get displayable => this == PhosphorescenceDiseaseEntranceType.main;

  @override
  GroundLayer get layer => switch (this) {
    PhosphorescenceDiseaseEntranceType.main ||
    PhosphorescenceDiseaseEntranceType.entranceLeft ||
    PhosphorescenceDiseaseEntranceType.entranceRight => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.churchB4 => PhosphorescenceDiseaseLayer.level4,
    PhosphorescenceDiseaseEntranceType.starTransport => PhosphorescenceDiseaseLayer.level3,
  };
}
