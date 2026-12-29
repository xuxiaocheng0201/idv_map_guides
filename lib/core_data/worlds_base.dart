import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/classification.dart';
import 'package:idv_map_guides/core_data/structure_labels.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';

const String bundledVersion = '20261224';

abstract interface class BaseWorldsEnums implements Enum {
}

abstract class WorldsProvider<W extends BaseWorldsEnums> {
  const WorldsProvider();
  WorldType get type;
  WorldDifficulty get difficulty;
  WorldCodec get codec;
  List<W> get allWorlds;
  List<GroundLayer> get allLayers;
  List<EntranceType> get validEntrances;
  Map<String, StructureLabelGetter> get structureLabels => const <String, StructureLabelGetter>{};
  String worldAssets(W world);
  EntranceFeature inferEntranceFeature(World world, EntranceType entrance);
  ({int minX, int maxX, int minY, int maxY})? entranceThumbnail(W world, EntranceType entrance) => null;
  NavigateInfos navigateInfos(World world) => NavigateInfos(
    resources: Set.of(world.resources),
    possibleResources: Set.of(world.possibleResources),
    exits: validEntrances.map((e) => world.entranceNode(e)).nonNulls.toSet(),
  );
  String precomputedNavigateAssets(W world) => '${worldAssets(world)}.navigator';
  String precomputedNavigateDoubleAssets(W world) => '${worldAssets(world)}.navigator.double';
}
