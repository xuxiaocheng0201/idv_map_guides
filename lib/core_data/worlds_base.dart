import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/classification.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/navigator_double.dart';

const String bundledVersion = '20261126';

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
  String worldAssets(W world);
  EntranceFeature inferEntranceFeature(World world, EntranceType entrance);
  ({int minX, int maxX, int minY, int maxY})? entranceThumbnail(W world, EntranceType entrance) => null;
  bool get supportsEntranceTravel => false;
  NavigateArguments navigateArguments(World world, EntranceType entrance);
  NavigateDoubleArguments navigateDoubleArguments(World world, EntranceType entrance1, EntranceType entrance2) {
    final origin1 = navigateArguments(world, entrance1);
    final origin2 = navigateArguments(world, entrance2);
    return NavigateDoubleArguments(
      start1: origin1.start,
      start2: origin2.start,
      resources: origin1.resources,
      exits: origin1.exits,
      keyResource: origin1.keyResource,
      entranceLinks: origin1.entranceLinks,
      weights: origin1.weights.copyWith(waitingWeight: origin1.weights.normalWeight + 1),
    );
  }
  String precomputedNavigateAssets(W world) => '${worldAssets(world)}.navigator';
  List<NavigateArguments> preloadNavigateArguments(World world) => validEntrances.expand((e) {
    final origin = navigateArguments(world, e);
    final variants = [origin, origin.copyWith(exits: <Node>{})];
    if (origin.entranceLinks.isNotEmpty) {
      variants.addAll([
        for (final variant in List<NavigateArguments>.of(variants))
          variant.copyWith(entranceLinks: const <(Node, Node), int>{}),
      ]);
    }
    return variants;
  }).toList();
  String precomputedNavigateDoubleAssets(W world) => '${worldAssets(world)}.navigator.double';
  List<NavigateDoubleArguments> preloadNavigateDoubleArguments(World world) => validEntrances.expand((a) {
    return validEntrances.expand((b) {
      final origin = navigateDoubleArguments(world, a, b);
      final variants = [origin, origin.copyWith(exits: <Node>{})];
      if (origin.entranceLinks.isNotEmpty) {
        variants.addAll([
          for (final variant in List<NavigateDoubleArguments>.of(variants))
            variant.copyWith(entranceLinks: const <(Node, Node), int>{}),
        ]);
      }
      return variants;
    });
  }).toList();
}
