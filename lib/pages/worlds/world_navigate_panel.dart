import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core_data/l10n.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/navigator_double.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:idv_map_guides/pages/navigate/navigate_advanced.dart';
import 'package:idv_map_guides/pages/navigate/navigate_card.dart';
import 'package:material_ui/material_ui.dart';

enum NavigateEditMode {
  none,
  start,
  start2,
  resource,
}

enum NavigatePathView {
  both,
  path1,
  path2,
}

class WorldNavigatePanel extends StatelessWidget {
  final NavigateSettings settings;
  final List<GroundLayer> allLayers;
  final NavigateArguments? oneArguments;
  final NavigateDoubleArguments? doubleArguments;
  final List<Node>? path1;
  final List<Node>? path2;
  final bool loading;
  final bool hasKeyResource;
  final NavigateWeights defaultWeights;
  final NavigatePathView pathView;
  final NavigateEditMode editMode;
  final ValueChanged<NavigateSettings> onSettingsChanged;
  final ValueChanged<NavigatePathView> onPathViewChanged;
  final ValueChanged<NavigateEditMode> onEditModeChanged;

  const WorldNavigatePanel({
    super.key,
    required this.settings,
    required this.allLayers,
    required this.oneArguments,
    required this.doubleArguments,
    required this.path1,
    required this.path2,
    required this.loading,
    required this.hasKeyResource,
    required this.defaultWeights,
    required this.pathView,
    required this.editMode,
    required this.onSettingsChanged,
    required this.onPathViewChanged,
    required this.onEditModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final resourceCount = settings.useDouble
        ? doubleArguments?.resources.length ?? 0
        : oneArguments?.resources.length ?? 0;
    final approximatePath = !settings.useDouble && navigateExceedsExactSearchLimit(resourceCount);
    final editingStart = editMode == NavigateEditMode.start;
    final editingStart2 = editMode == NavigateEditMode.start2;
    final editingResource = editMode == NavigateEditMode.resource;
    void update(NavigateSettings value) => onSettingsChanged(value);
    void toggleEdit(NavigateEditMode mode) => onEditModeChanged(editMode == mode ? NavigateEditMode.none : mode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(S.of(context).worldsNavigateSetting),
        const SizedBox(height: 4),
        NavigateCard(
          icon: Icons.people_alt,
          title: S.of(context).worldsNavigateDoubleMode,
          stretch: true,
          trailing: Switch(
            value: settings.useDouble,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (value) => update(settings.copyWith(useDouble: value)),
          ),
        ),
        if (settings.useDouble)
          NavigateCard(
            icon: Icons.visibility_outlined,
            title: S.of(context).worldsNavigatePathView,
            stretch: true,
            trailing: SegmentedButton<NavigatePathView>(
              selected: {pathView},
              showSelectedIcon: false,
              emptySelectionAllowed: false,
              multiSelectionEnabled: false,
              segments: const [
                ButtonSegment(
                  value: NavigatePathView.path1,
                  label: Text('1'),
                ),
                ButtonSegment(
                  value: NavigatePathView.both,
                  label: Text('1+2'),
                ),
                ButtonSegment(
                  value: NavigatePathView.path2,
                  label: Text('2'),
                ),
              ],
              onSelectionChanged: (s) => onPathViewChanged(s.first),
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: WidgetStatePropertyAll(Size(28, 28)),
                padding: WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                ),
              ),
            ),
          ),
        NavigateCard(
          icon: Icons.flag,
          title: S.of(context).worldsNavigateStartNode,
          stretch: true,
          value: oneArguments == null ? null : S.of(context).worldsNavigateStartNodeValue(
            layerLabel(context, oneArguments!.start.layer),
            oneArguments!.start.x,
            oneArguments!.start.y,
          ),
          selected: editingStart,
          actions: [
            NavigateIconAction(
              icon: editingStart ? Icons.check : Icons.touch_app,
              tooltip: editingStart
                ? S.of(context).worldsNavigateStartNodeEditExit
                : S.of(context).worldsNavigateStartNodeEdit,
              onPressed: () => toggleEdit(NavigateEditMode.start),
              selected: editingStart,
            ),
            NavigateIconAction(
              icon: Icons.restart_alt,
              tooltip: S.of(context).worldsNavigateReset,
              onPressed: () => update(settings.copyWith(overrideStart: null)),
            ),
          ],
        ),
        if (settings.useDouble)
          NavigateCard(
            icon: Icons.flag_outlined,
            title: S.of(context).worldsNavigateDoubleStartNode,
            stretch: true,
            value: doubleArguments == null ? null : S.of(context).worldsNavigateStartNodeValue(
              layerLabel(context, doubleArguments!.start2.layer),
              doubleArguments!.start2.x,
              doubleArguments!.start2.y,
            ),
            selected: editingStart2,
            actions: [
              NavigateIconAction(
                icon: editingStart2 ? Icons.check : Icons.touch_app,
                tooltip: editingStart2
                  ? S.of(context).worldsNavigateStartNodeEditExit
                  : S.of(context).worldsNavigateStartNodeEdit,
                onPressed: () => toggleEdit(NavigateEditMode.start2),
                selected: editingStart2,
              ),
              NavigateIconAction(
                icon: Icons.restart_alt,
                tooltip: S.of(context).worldsNavigateReset,
                onPressed: () => update(settings.copyWith(overrideStart2: null)),
              ),
            ],
          ),
        NavigateCard(
          icon: Icons.inventory,
          title: S.of(context).worldsNavigateResource,
          stretch: true,
          value: S.of(context).worldsNavigateResourceValue(resourceCount),
          selected: editingResource,
          actions: [
            NavigateIconAction(
              icon: editingResource ? Icons.check : Icons.touch_app,
              tooltip: editingResource
                ? S.of(context).worldsNavigateResourceEditExit
                : S.of(context).worldsNavigateResourceEdit,
              onPressed: () => toggleEdit(NavigateEditMode.resource),
              selected: editingResource,
            ),
            NavigateIconAction(
              icon: Icons.restart_alt,
              tooltip: S.of(context).worldsNavigateReset,
              onPressed: () => update(settings.copyWith(resourceScope: ResourceScope.guaranteed, overrideResources: null)),
            ),
            NavigateIconAction(
              icon: Icons.clear_all,
              tooltip: S.of(context).worldsNavigateResourceClear,
              onPressed: () => update(settings.copyWith(resourceScope: ResourceScope.none, overrideResources: <Node>{})),
            ),
          ],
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
            onSelectionChanged: (value) => update(settings.copyWith(resourceScope: value.first, overrideResources: null)),
            style: navigateCompactSegmentStyle,
          ),
        ),
        if (allLayers.length > 1)
          NavigateCard(
            icon: Icons.layers_outlined,
            title: S.of(context).worldsNavigateResourceLayers,
            stretch: true,
            body: NavigateLayerSegments(
              allLayers: allLayers,
              selected: settings.resolveResourceLayers(allLayers),
              onChanged: (layers) => update(settings.selectResourceLayers(layers, allLayers)),
            ),
          ),
        if (approximatePath)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    S.of(context).worldsNavigateResourceLimitHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        if (hasKeyResource)
          NavigateCard(
            icon: Icons.key,
            title: S.of(context).worldsNavigateKeyResource,
            stretch: true,
            trailing: Switch(
              value: settings.useKeyResource,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: (value) => update(settings.copyWith(useKeyResource: value)),
            ),
          ),
        NavigateCard(
          icon: Icons.exit_to_app,
          title: S.of(context).worldsNavigateExit,
          stretch: true,
          trailing: Switch(
            value: settings.useExits,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (value) => update(settings.copyWith(useExits: value)),
          ),
        ),
        NavigateCard(
          icon: Icons.swap_horiz,
          title: S.of(context).worldsNavigateEntranceTravel,
          stretch: true,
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
        NavigateCard(
          icon: Icons.route_outlined,
          title: S.of(context).worldsNavigatePathLength,
          stretch: true,
          value: loading ? null : settings.useDouble
            ? '${path1?.length ?? 0} / ${path2?.length ?? 0}'
            : '${path1?.length ?? 0}',
          trailing: loading ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ) : null,
        ),
      ],
    );
  }
}
