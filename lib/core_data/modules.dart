import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core_data/classification.dart';
import 'package:idv_map_guides/core_data/worlds_base.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/provider.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/serde.dart';
import 'package:idv_map_guides/maps/the_bringer_of_doom/provider.dart';
import 'package:idv_map_guides/maps/the_bringer_of_doom/serde.dart';

WorldCodec worldCodecFor(WorldType type) => switch (type) {
  WorldType.theBringerOfDoom => theBringerOfDoomCodec,
  WorldType.phosphorescenceDisease => phosphorescenceDiseaseCodec,
};

WorldsProvider<BaseWorldsEnums>? worldsProviderFor(WorldType type, WorldDifficulty difficulty) {
  return switch (type) {
    WorldType.theBringerOfDoom => switch (difficulty) {
      WorldDifficulty.novice => const TheBringerOfDoomNoviceWorldsProvider(),
      WorldDifficulty.easy => const TheBringerOfDoomEasyWorldsProvider(),
      WorldDifficulty.normal => const TheBringerOfDoomNormalWorldsProvider(),
      WorldDifficulty.hard => const TheBringerOfDoomHardWorldsProvider(),
      WorldDifficulty.nightmare => const TheBringerOfDoomNightmareWorldsProvider(),
    },
    WorldType.phosphorescenceDisease => switch (difficulty) {
      WorldDifficulty.novice => null,
      WorldDifficulty.easy => null,
      WorldDifficulty.normal => null, // TODO
      WorldDifficulty.hard => const PhosphorescenceDiseaseWorldsHardProvider(),
      WorldDifficulty.nightmare => const PhosphorescenceDiseaseWorldsNightmareProvider(),
    },
  };
}
