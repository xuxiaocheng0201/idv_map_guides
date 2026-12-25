import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/layer.dart';

enum PhosphorescenceDiseaseEntranceType implements EntranceType {
  main,
  entranceLeft,
  entranceRight,
  stonecutter,
  lectureB4,
  starTransport;

  @override
  int get code => switch (this) {
    PhosphorescenceDiseaseEntranceType.main => 0,
    PhosphorescenceDiseaseEntranceType.entranceLeft => 1,
    PhosphorescenceDiseaseEntranceType.entranceRight => 2,
    PhosphorescenceDiseaseEntranceType.stonecutter => 3,
    PhosphorescenceDiseaseEntranceType.lectureB4 => 4,
    PhosphorescenceDiseaseEntranceType.starTransport => 5,
  };

  @override
  bool get displayable => switch (this) {
    PhosphorescenceDiseaseEntranceType.main => true,
    PhosphorescenceDiseaseEntranceType.entranceLeft => false,
    PhosphorescenceDiseaseEntranceType.entranceRight => false,
    PhosphorescenceDiseaseEntranceType.stonecutter => false,
    PhosphorescenceDiseaseEntranceType.lectureB4 => false,
    PhosphorescenceDiseaseEntranceType.starTransport => false,
  };

  @override
  GroundLayer get layer => switch (this) {
    PhosphorescenceDiseaseEntranceType.main => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.entranceLeft => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.entranceRight => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.stonecutter => PhosphorescenceDiseaseLayer.level2,
    PhosphorescenceDiseaseEntranceType.lectureB4 => PhosphorescenceDiseaseLayer.level4,
    PhosphorescenceDiseaseEntranceType.starTransport => PhosphorescenceDiseaseLayer.level4,
  };
}
