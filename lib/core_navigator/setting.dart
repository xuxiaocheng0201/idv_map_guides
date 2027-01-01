import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/worlds_base.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/navigator_double.dart';

part 'setting.freezed.dart';

@freezed
abstract class NavigateInfos with _$NavigateInfos {
  NavigateInfos._();
  factory NavigateInfos({
    required Set<Node> resources,
    required Set<Node> possibleResources,
    required Set<Node> exits,
    KeyResource? keyResource,
    @Default(<(EntranceType, EntranceType), int>{}) Map<(EntranceType, EntranceType), int> entranceLinks,
    @Default(NavigateWeights()) NavigateWeights navigateWeights,
  }) = _NavigateInfos;
}

enum ResourceScope {
  none,
  guaranteed,
  all,
}

@freezed
abstract class NavigateSettings with _$NavigateSettings {
  NavigateSettings._();
  factory NavigateSettings({
    // 单人模式
    EntranceType? startEntrance,
    @Default(ResourceScope.guaranteed) ResourceScope resourceScope,
    @Default(<GroundLayer>{}) Set<GroundLayer> resourceLayers, // 置空表示全部层级
    @Default(true) bool useKeyResource,
    @Default(true) bool useExits,
    @Default(false) bool allowEntranceTravel,
    // 双人模式
    @Default(false) bool useDouble,
    EntranceType? startEntrance2,
    // 覆盖值
    Node? overrideStart,
    Node? overrideStart2,
    Set<Node>? overrideResources,
    NavigateWeights? overrideWeights,
  }) = _NavigateSettings;

  Set<GroundLayer> resolveResourceLayers(List<GroundLayer> allLayers) {
    final selected = resourceLayers.where(allLayers.contains).toSet();
    return selected.isEmpty ? allLayers.toSet() : selected;
  }

  NavigateSettings selectResourceLayers(Set<GroundLayer> layers, List<GroundLayer> allLayers) =>
      copyWith(resourceLayers: layers.containsAll(allLayers) ? <GroundLayer>{} : layers);

  Set<Node> resolveResources(Set<Node> resources, Set<Node> possibleResources, {List<GroundLayer>? allLayers}) {
    final scope = overrideResources ?? switch (resourceScope) {
      ResourceScope.none => <Node>{},
      ResourceScope.guaranteed => resources,
      ResourceScope.all => <Node>{...resources, ...possibleResources},
    };
    final layers = allLayers == null ? resourceLayers : resolveResourceLayers(allLayers);
    return layers.isEmpty ? scope : scope.where((node) => layers.contains(node.layer)).toSet();
  }
}

@freezed
abstract class UnionNavigateArguments with _$UnionNavigateArguments {
  UnionNavigateArguments._();

  factory UnionNavigateArguments({
    required WorldsProvider<dynamic> provider,
    required World world,
    required EntranceType defaultEntrance,
  }) = _UnionNavigateArguments;

  NavigateArguments oneArgument(NavigateSettings setting) {
    final info = provider.navigateInfos(world);
    final keyResource = info.keyResource;
    var weights = setting.overrideWeights ?? info.navigateWeights;
    if (keyResource != null && !setting.useKeyResource) {
      weights = weights.copyWith(keyResourceWeight: weights.normalWeight);
    }
    return NavigateArguments(
      start: setting.overrideStart ?? world.entranceNode(setting.startEntrance ?? defaultEntrance)!,
      resources: setting.resolveResources(info.resources, info.possibleResources, allLayers: provider.allLayers),
      exits: setting.useExits ? info.exits : <Node>{},
      keyResource: keyResource,
      entranceLinks: setting.allowEntranceTravel
        ? info.entranceLinks.map((e, v) => MapEntry((world.entranceNode(e.$1)!, world.entranceNode(e.$2)!), v))
        : <(Node, Node), int>{},
      weights: weights,
    );
  }

  NavigateDoubleArguments twoArgument(NavigateSettings setting) {
    final info = provider.navigateInfos(world);
    final keyResource = info.keyResource;
    var weights = setting.overrideWeights ?? info.navigateWeights;
    if (keyResource != null && !setting.useKeyResource) {
      weights = weights.copyWith(
        keyResourceWeight: weights.normalWeight,
        waitingWeight: weights.normalWeight,
      );
    }
    return NavigateDoubleArguments(
      start1: setting.overrideStart ?? world.entranceNode(setting.startEntrance ?? defaultEntrance)!,
      start2: setting.overrideStart2 ?? world.entranceNode(setting.startEntrance2 ?? setting.startEntrance ?? defaultEntrance)!,
      resources: setting.resolveResources(info.resources, info.possibleResources, allLayers: provider.allLayers),
      exits: setting.useExits ? info.exits : <Node>{},
      keyResource: keyResource,
      entranceLinks: setting.allowEntranceTravel
        ? info.entranceLinks.map((e, v) => MapEntry((world.entranceNode(e.$1)!, world.entranceNode(e.$2)!), v))
        : <(Node, Node), int>{},
      weights: weights,
    );
  }
}
