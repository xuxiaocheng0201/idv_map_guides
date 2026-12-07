import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/worlds_base.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/navigator_double.dart';

part 'setting.freezed.dart';

@freezed
abstract class NavigateSettings with _$NavigateSettings {
  NavigateSettings._();
  factory NavigateSettings({
    // 单人模式
    EntranceType? startEntrance,
    @Default(true) bool useResources,
    @Default(true) bool useKeyResource,
    @Default(true) bool useExits,
    @Default(true) bool allowEntranceTravel,
    // 双人模式
    @Default(false) bool useDouble,
    EntranceType? startEntrance2,
    // 覆盖值
    Node? overrideStart,
    Node? overrideStart2,
    Set<Node>? overrideResources,
  }) = _NavigateSettings;

  Set<Node> resolveResources(Set<Node> defaults) {
    if (!useResources) return <Node>{};
    return overrideResources ?? defaults;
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
    final startEntrance = setting.startEntrance ?? defaultEntrance;
    final origin = provider.navigateArguments(world, startEntrance);
    return NavigateArguments(
      start: setting.overrideStart ?? origin.start,
      resources: setting.resolveResources(origin.resources),
      exits: setting.useExits ? origin.exits : <Node>{},
      keyResource: setting.useKeyResource ? origin.keyResource : null,
      entranceLinks: setting.allowEntranceTravel ? origin.entranceLinks : <(Node, Node), int>{},
      weights: origin.weights,
    );
  }

  NavigateDoubleArguments twoArgument(NavigateSettings setting) {
    final startEntrance1 = setting.startEntrance ?? defaultEntrance;
    final startEntrance2 = setting.startEntrance2 ?? startEntrance1;
    final origin = provider.navigateDoubleArguments(world, startEntrance1, startEntrance2);
    return NavigateDoubleArguments(
      start1: setting.overrideStart ?? origin.start1,
      start2: setting.overrideStart2 ?? origin.start2,
      resources: setting.resolveResources(origin.resources),
      exits: setting.useExits ? origin.exits : <Node>{},
      keyResource: setting.useKeyResource ? origin.keyResource : null,
      entranceLinks: setting.allowEntranceTravel ? origin.entranceLinks : <(Node, Node), int>{},
      weights: origin.weights,
    );
  }
}
