import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/layer.dart';

enum PhosphorescenceDiseaseEntranceType implements EntranceType {
  main,
  entranceLeft,
  entranceRight,
  entranceRailway,
  minecartB2A,
  minecartB2B,
  minecartB3A,
  minecartB3B,
  minecartTransported,
  lectureB4,
  starTransport,
  minecartB4;

  @override
  int get code => switch (this) {
    PhosphorescenceDiseaseEntranceType.main => 0,
    PhosphorescenceDiseaseEntranceType.entranceLeft => 1,
    PhosphorescenceDiseaseEntranceType.entranceRight => 2,
    PhosphorescenceDiseaseEntranceType.entranceRailway => 3,
    PhosphorescenceDiseaseEntranceType.minecartB2A => 4,
    PhosphorescenceDiseaseEntranceType.minecartB2B => 5,
    PhosphorescenceDiseaseEntranceType.minecartB3A => 6,
    PhosphorescenceDiseaseEntranceType.minecartB3B => 7,
    PhosphorescenceDiseaseEntranceType.minecartTransported => 8,
    PhosphorescenceDiseaseEntranceType.lectureB4 => 9,
    PhosphorescenceDiseaseEntranceType.starTransport => 10,
    PhosphorescenceDiseaseEntranceType.minecartB4 => 11,
  };

  @override
  bool get displayable => switch (this) {
    PhosphorescenceDiseaseEntranceType.main => true,
    PhosphorescenceDiseaseEntranceType.entranceLeft => false,
    PhosphorescenceDiseaseEntranceType.entranceRight => false,
    PhosphorescenceDiseaseEntranceType.entranceRailway => false,
    PhosphorescenceDiseaseEntranceType.minecartB2A => false,
    PhosphorescenceDiseaseEntranceType.minecartB2B => false,
    PhosphorescenceDiseaseEntranceType.minecartB3A => false,
    PhosphorescenceDiseaseEntranceType.minecartB3B => false,
    PhosphorescenceDiseaseEntranceType.minecartTransported => false,
    PhosphorescenceDiseaseEntranceType.lectureB4 => false,
    PhosphorescenceDiseaseEntranceType.starTransport => false,
    PhosphorescenceDiseaseEntranceType.minecartB4 => false,
  };

  @override
  GroundLayer get layer => switch (this) {
    PhosphorescenceDiseaseEntranceType.main => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.entranceLeft => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.entranceRight => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.entranceRailway => PhosphorescenceDiseaseLayer.level2,
    PhosphorescenceDiseaseEntranceType.minecartB2A => PhosphorescenceDiseaseLayer.level2,
    PhosphorescenceDiseaseEntranceType.minecartB2B => PhosphorescenceDiseaseLayer.level2,
    PhosphorescenceDiseaseEntranceType.minecartB3A => PhosphorescenceDiseaseLayer.level3,
    PhosphorescenceDiseaseEntranceType.minecartB3B => PhosphorescenceDiseaseLayer.level3,
    PhosphorescenceDiseaseEntranceType.minecartTransported => PhosphorescenceDiseaseLayer.level1,
    PhosphorescenceDiseaseEntranceType.lectureB4 => PhosphorescenceDiseaseLayer.level4,
    PhosphorescenceDiseaseEntranceType.starTransport => PhosphorescenceDiseaseLayer.level4,
    PhosphorescenceDiseaseEntranceType.minecartB4 => PhosphorescenceDiseaseLayer.level4,
  };
}
