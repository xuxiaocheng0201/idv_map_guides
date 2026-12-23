import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/l10n.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:idv_map_guides/pages/navigate/navigate_advanced.dart';
import 'package:idv_map_guides/pages/navigate/navigate_card.dart';
import 'package:material_ui/material_ui.dart';

class NavigateSettingsBody extends StatelessWidget {
  final String title;
  final NavigateSettings settings;
  final List<GroundLayer> allLayers;
  final NavigateWeights defaultWeights;
  final bool hasKeyResource;
  final ValueChanged<NavigateSettings> onSettingsChanged;

  /// 双人模式开关之后、资源设置之前的设置项（如起点、路径查看）。
  final List<Widget> leading;
  /// 自定义资源设置卡片；为空时使用默认的资源点范围卡片。
  final Widget? resourceCard;
  /// 资源点层级之后、优先抵达之前的附加内容（如资源点数量提示）。
  final List<Widget> extra;
  /// 权重设置之后的只读信息（如导航总路程）。
  final List<Widget> footer;

  const NavigateSettingsBody({
    super.key,
    required this.title,
    required this.settings,
    required this.allLayers,
    required this.defaultWeights,
    required this.hasKeyResource,
    required this.onSettingsChanged,
    this.leading = const <Widget>[],
    this.resourceCard,
    this.extra = const <Widget>[],
    this.footer = const <Widget>[],
  });

  @override
  Widget build(BuildContext context) {
    final update = onSettingsChanged;
    final resourceCard = this.resourceCard;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        NavigateDoubleModeCard(settings: settings, onChanged: update),
        ...leading,
        resourceCard ??
            NavigateResourceScopeCard(settings: settings, onChanged: update),
        if (allLayers.length > 1)
          NavigateResourceLayersCard(
            settings: settings,
            allLayers: allLayers,
            onChanged: update,
          ),
        ...extra,
        if (hasKeyResource)
          NavigateKeyResourceCard(settings: settings, onChanged: update),
        NavigateExitCard(settings: settings, onChanged: update),
        NavigateEntranceTravelCard(settings: settings, onChanged: update),
        NavigateWeightsCard(
          settings: settings,
          defaultWeights: defaultWeights,
          hasKeyResource: hasKeyResource && settings.useKeyResource,
          onChanged: update,
        ),
        ...footer,
      ],
    );
  }
}

/// 双人模式开关。
class NavigateDoubleModeCard extends StatelessWidget {
  final NavigateSettings settings;
  final ValueChanged<NavigateSettings> onChanged;

  const NavigateDoubleModeCard({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: Icons.people_alt,
      title: S.of(context).worldsNavigateDoubleMode,
      stretch: true,
      trailing: Switch(
        value: settings.useDouble,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        onChanged: (value) => onChanged(settings.copyWith(useDouble: value)),
      ),
    );
  }
}

/// 按出入口选择起点，供默认导航设置使用。
class NavigateStartEntranceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final EntranceType? value;
  final List<EntranceType> entrances;
  final ValueChanged<EntranceType?> onChanged;

  const NavigateStartEntranceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.entrances,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: icon,
      title: title,
      stretch: true,
      body: SegmentedButton<EntranceType?>(
        segments: [
          ButtonSegment<EntranceType?>(
            value: null,
            label: Text(S.of(context).entrancesNavigateSettingDefault),
          ),
          for (final entrance in entrances)
            ButtonSegment<EntranceType?>(
              value: entrance,
              label: Text(entranceLabel(context, entrance)),
            ),
        ],
        selected: {value},
        showSelectedIcon: false,
        emptySelectionAllowed: false,
        multiSelectionEnabled: false,
        onSelectionChanged: (value) => onChanged(value.first),
        style: navigateCompactSegmentStyle,
      ),
    );
  }
}

/// 资源点范围选择。
class NavigateResourceScopeCard extends StatelessWidget {
  final NavigateSettings settings;
  final ValueChanged<NavigateSettings> onChanged;

  const NavigateResourceScopeCard({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: Icons.inventory,
      title: S.of(context).worldsNavigateResourceScope,
      stretch: true,
      body: SegmentedButton<ResourceScope>(
        segments: [
          ButtonSegment<ResourceScope>(
            value: ResourceScope.none,
            label: Text(S.of(context).entrancesNavigateSettingEmpty),
          ),
          ButtonSegment<ResourceScope>(
            value: ResourceScope.guaranteed,
            label: Text(S.of(context).worldsNavigateResourceGuaranteed),
          ),
          ButtonSegment<ResourceScope>(
            value: ResourceScope.all,
            label: Text(S.of(context).worldsNavigateResourceAll),
          ),
        ],
        selected: {settings.resourceScope},
        showSelectedIcon: false,
        emptySelectionAllowed: false,
        multiSelectionEnabled: false,
        onSelectionChanged: (value) => onChanged(
          settings.copyWith(
            resourceScope: value.first,
            overrideResources: null,
          ),
        ),
        style: navigateCompactSegmentStyle,
      ),
    );
  }
}

/// 资源点层级选择。
class NavigateResourceLayersCard extends StatelessWidget {
  final NavigateSettings settings;
  final List<GroundLayer> allLayers;
  final ValueChanged<NavigateSettings> onChanged;

  const NavigateResourceLayersCard({
    super.key,
    required this.settings,
    required this.allLayers,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: Icons.layers_outlined,
      title: S.of(context).worldsNavigateResourceLayers,
      stretch: true,
      body: NavigateLayerSegments(
        allLayers: allLayers,
        selected: settings.resolveResourceLayers(allLayers),
        onChanged: (layers) =>
            onChanged(settings.selectResourceLayers(layers, allLayers)),
      ),
    );
  }
}

/// 优先抵达关键资源（缪斯房）开关。
class NavigateKeyResourceCard extends StatelessWidget {
  final NavigateSettings settings;
  final ValueChanged<NavigateSettings> onChanged;

  const NavigateKeyResourceCard({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: Icons.key,
      title: S.of(context).worldsNavigateKeyResource,
      stretch: true,
      trailing: Switch(
        value: settings.useKeyResource,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        onChanged: (value) =>
            onChanged(settings.copyWith(useKeyResource: value)),
      ),
    );
  }
}

/// 导航至出口结束开关。
class NavigateExitCard extends StatelessWidget {
  final NavigateSettings settings;
  final ValueChanged<NavigateSettings> onChanged;

  const NavigateExitCard({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: Icons.exit_to_app,
      title: S.of(context).worldsNavigateExit,
      stretch: true,
      trailing: Switch(
        value: settings.useExits,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        onChanged: (value) => onChanged(settings.copyWith(useExits: value)),
      ),
    );
  }
}

/// 出入口间移动开关。
class NavigateEntranceTravelCard extends StatelessWidget {
  final NavigateSettings settings;
  final ValueChanged<NavigateSettings> onChanged;

  const NavigateEntranceTravelCard({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: Icons.swap_horiz,
      title: S.of(context).worldsNavigateEntranceTravel,
      stretch: true,
      trailing: Switch(
        value: settings.allowEntranceTravel,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        onChanged: (value) =>
            onChanged(settings.copyWith(allowEntranceTravel: value)),
      ),
    );
  }
}

/// 高级权重设置，统一处理覆盖值与恢复默认。
class NavigateWeightsCard extends StatelessWidget {
  final NavigateSettings settings;
  final NavigateWeights defaultWeights;
  final bool hasKeyResource;
  final ValueChanged<NavigateSettings> onChanged;

  const NavigateWeightsCard({
    super.key,
    required this.settings,
    required this.defaultWeights,
    required this.hasKeyResource,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateWeightsSection(
      weights: settings.overrideWeights ?? defaultWeights,
      useDouble: settings.useDouble,
      hasKeyResource: hasKeyResource,
      onChanged: (value) =>
          onChanged(settings.copyWith(overrideWeights: value)),
      onReset: settings.overrideWeights == null
          ? null
          : () => onChanged(settings.copyWith(overrideWeights: null)),
    );
  }
}
