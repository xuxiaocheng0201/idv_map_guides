import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/l10n.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:idv_map_guides/pages/navigate/navigate_advanced.dart';
import 'package:idv_map_guides/pages/navigate/navigate_card.dart';
import 'package:material_ui/material_ui.dart';

class EntranceNavigatePanel extends StatelessWidget {
  final NavigateSettings settings;
  final List<EntranceType> entrances;
  final List<GroundLayer> allLayers;
  final NavigateWeights defaultWeights;
  final bool hasKeyResource;
  final ValueChanged<NavigateSettings> onSettingsChanged;

  const EntranceNavigatePanel({
    super.key,
    required this.settings,
    required this.entrances,
    required this.allLayers,
    required this.defaultWeights,
    required this.hasKeyResource,
    required this.onSettingsChanged,
  });

  @override
  Widget build(BuildContext context) {
    void update(NavigateSettings value) => onSettingsChanged(value);
    return Column(
      children: [
        Text(
          S.of(context).entrancesNavigateSetting,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        NavigateCard(
          icon: Icons.people_alt,
          title: S.of(context).worldsNavigateDoubleMode,
          trailing: Switch(
            value: settings.useDouble,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (value) => update(settings.copyWith(useDouble: value)),
          ),
        ),
        NavigateCard(
          icon: Icons.flag,
          title: S.of(context).worldsNavigateStartNode,
          body: SegmentedButton<EntranceType?>(
            segments: [
              ButtonSegment<EntranceType?>(value: null, label: Text(S.of(context).entrancesNavigateSettingDefault)),
              for (final entrance in entrances)
                ButtonSegment<EntranceType?>(value: entrance, label: Text(entranceLabel(context, entrance))),
            ],
            selected: {settings.startEntrance},
            showSelectedIcon: false,
            emptySelectionAllowed: false,
            multiSelectionEnabled: false,
            onSelectionChanged: (value) => update(settings.copyWith(startEntrance: value.first)),
            style: navigateCompactSegmentStyle,
          ),
        ),
        if (settings.useDouble)
          NavigateCard(
            icon: Icons.flag_outlined,
            title: S.of(context).worldsNavigateDoubleStartNode,
            body: SegmentedButton<EntranceType?>(
              segments: [
                ButtonSegment<EntranceType?>(value: null, label: Text(S.of(context).entrancesNavigateSettingDefault)),
                for (final entrance in entrances)
                  ButtonSegment<EntranceType?>(value: entrance, label: Text(entranceLabel(context, entrance))),
              ],
              selected: {settings.startEntrance2},
              showSelectedIcon: false,
              emptySelectionAllowed: false,
              multiSelectionEnabled: false,
              onSelectionChanged: (value) => update(settings.copyWith(startEntrance2: value.first)),
              style: navigateCompactSegmentStyle,
            ),
          ),
        NavigateCard(
          icon: Icons.inventory,
          title: S.of(context).worldsNavigateResourceScope,
          body: SegmentedButton<ResourceScope>(
            segments: [
              ButtonSegment<ResourceScope>(value: ResourceScope.none, label: Text(S.of(context).entrancesNavigateSettingEmpty)),
              ButtonSegment<ResourceScope>(value: ResourceScope.guaranteed, label: Text(S.of(context).worldsNavigateResourceGuaranteed)),
              ButtonSegment<ResourceScope>(value: ResourceScope.all, label: Text(S.of(context).worldsNavigateResourceAll)),
            ],
            selected: {settings.resourceScope},
            showSelectedIcon: false,
            emptySelectionAllowed: false,
            multiSelectionEnabled: false,
            onSelectionChanged: (value) => update(settings.copyWith(resourceScope: value.first)),
            style: navigateCompactSegmentStyle,
          ),
        ),
        if (allLayers.length > 1)
          NavigateCard(
            icon: Icons.layers_outlined,
            title: S.of(context).worldsNavigateResourceLayers,
            body: NavigateLayerSegments(
              allLayers: allLayers,
              selected: settings.resolveResourceLayers(allLayers),
              onChanged: (layers) => update(settings.selectResourceLayers(layers, allLayers)),
            ),
          ),
        NavigateCard(
          icon: Icons.key,
          title: S.of(context).worldsNavigateKeyResource,
          trailing: Switch(
            value: settings.useKeyResource,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (value) => update(settings.copyWith(useKeyResource: value)),
          ),
        ),
        NavigateCard(
          icon: Icons.exit_to_app,
          title: S.of(context).worldsNavigateExit,
          trailing: Switch(
            value: settings.useExits,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (value) => update(settings.copyWith(useExits: value)),
          ),
        ),
        NavigateCard(
          icon: Icons.swap_horiz,
          title: S.of(context).worldsNavigateEntranceTravel,
          trailing: Switch(
            value: settings.allowEntranceTravel,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (value) => update(settings.copyWith(allowEntranceTravel: value)),
          ),
        ),
        NavigateWeightsSection(
          weights: settings.overrideWeights ?? defaultWeights,
          useDouble: settings.useDouble,
          hasKeyResource: hasKeyResource && settings.useKeyResource,
          onChanged: (value) => update(settings.copyWith(overrideWeights: value)),
          onReset: settings.overrideWeights == null
              ? null
              : () => update(settings.copyWith(overrideWeights: null)),
        ),
      ],
    );
  }
}
