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
  int get code => switch (this) {
    PhosphorescenceDiseaseEntranceType.main => 0,
    PhosphorescenceDiseaseEntranceType.entranceLeft => 1,
    PhosphorescenceDiseaseEntranceType.entranceRight => 2,
    PhosphorescenceDiseaseEntranceType.churchB4 => 3,
    PhosphorescenceDiseaseEntranceType.starTransport => 4,
  };

  @override
  bool get displayable => switch (this) {
    PhosphorescenceDiseaseEntranceType.main => true,
    PhosphorescenceDiseaseEntranceType.entranceLeft => false,
    PhosphorescenceDiseaseEntranceType.entranceRight => false,
    PhosphorescenceDiseaseEntranceType.churchB4 => false,
    PhosphorescenceDiseaseEntranceType.starTransport => false,
  };

  @override
  GroundLayer get layer => switch (this) {
    PhosphorescenceDiseaseEntranceType.main => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.entranceLeft => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.entranceRight => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.churchB4 => PhosphorescenceDiseaseLayer.level4,
    PhosphorescenceDiseaseEntranceType.starTransport => PhosphorescenceDiseaseLayer.level4,
  };
}
