import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core_data/l10n.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/navigator_double.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:idv_map_guides/pages/navigate/navigate_card.dart';
import 'package:idv_map_guides/pages/navigate/navigate_settings.dart';
import 'package:idv_map_guides/painter/path_drawer.dart';
import 'package:material_ui/material_ui.dart';

enum NavigateEditMode { none, start, start2, resource }

enum NavigatePathView { both, path1, path2 }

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
    return NavigateSettingsBody(
      title: S.of(context).worldsNavigateSetting,
      settings: settings,
      allLayers: allLayers,
      defaultWeights: defaultWeights,
      hasKeyResource: hasKeyResource,
      onSettingsChanged: update,
      leading: <Widget>[
        if (settings.useDouble)
          _PathViewCard(pathView: pathView, onChanged: onPathViewChanged),
        if (settings.useDouble) const _RouteLegend(),
        _StartNodeCard(
          icon: Icons.flag,
          title: S.of(context).worldsNavigateStartNode,
          value: oneArguments == null
              ? null
              : S.of(context).worldsNavigateStartNodeValue(
                layerLabel(context, oneArguments!.start.layer),
                oneArguments!.start.x,
                oneArguments!.start.y,
              ),
          editing: editingStart,
          onToggleEdit: () => toggleEdit(NavigateEditMode.start),
          onReset: () => update(settings.copyWith(overrideStart: null)),
        ),
        if (settings.useDouble)
          _StartNodeCard(
            icon: Icons.flag_outlined,
            title: S.of(context).worldsNavigateDoubleStartNode,
            value: doubleArguments == null
                ? null
                : S.of(context).worldsNavigateStartNodeValue(
                  layerLabel(context, doubleArguments!.start2.layer),
                  doubleArguments!.start2.x,
                  doubleArguments!.start2.y,
                ),
            editing: editingStart2,
            onToggleEdit: () => toggleEdit(NavigateEditMode.start2),
            onReset: () => update(settings.copyWith(overrideStart2: null)),
          ),
      ],
      resourceCard: _ResourceCard(
        settings: settings,
        resourceCount: resourceCount,
        editing: editingResource,
        onToggleEdit: () => toggleEdit(NavigateEditMode.resource),
        onReset: () => update(
          settings.copyWith(
            resourceScope: ResourceScope.guaranteed,
            overrideResources: null,
          ),
        ),
        onClear: () => update(
          settings.copyWith(
            resourceScope: ResourceScope.none,
            overrideResources: <Node>{},
          ),
        ),
        onChanged: update,
      ),
      extra: <Widget>[if (approximatePath) const _ResourceLimitHint()],
      footer: <Widget>[
        _PathLengthCard(
          loading: loading,
          useDouble: settings.useDouble,
          path1: path1,
          path2: path2,
        ),
      ],
    );
  }
}

class _PathViewCard extends StatelessWidget {
  final NavigatePathView pathView;
  final ValueChanged<NavigatePathView> onChanged;

  const _PathViewCard({required this.pathView, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: Icons.visibility_outlined,
      title: S.of(context).worldsNavigatePathView,
      stretch: true,
      trailing: SegmentedButton<NavigatePathView>(
        selected: {pathView},
        showSelectedIcon: false,
        emptySelectionAllowed: false,
        multiSelectionEnabled: false,
        segments: const [
          ButtonSegment<NavigatePathView>(
            value: NavigatePathView.path1,
            label: Text('1'),
          ),
          ButtonSegment<NavigatePathView>(
            value: NavigatePathView.both,
            label: Text('1+2'),
          ),
          ButtonSegment<NavigatePathView>(
            value: NavigatePathView.path2,
            label: Text('2'),
          ),
        ],
        onSelectionChanged: (value) => onChanged(value.first),
        style: navigateCompactSegmentStyle,
      ),
    );
  }
}

class _StartNodeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? value;
  final bool editing;
  final VoidCallback onToggleEdit;
  final VoidCallback onReset;

  const _StartNodeCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.editing,
    required this.onToggleEdit,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: icon,
      title: title,
      stretch: true,
      value: value,
      selected: editing,
      actions: [
        NavigateIconAction(
          icon: editing ? Icons.check : Icons.touch_app,
          tooltip: editing
              ? S.of(context).worldsNavigateStartNodeEditExit
              : S.of(context).worldsNavigateStartNodeEdit,
          onPressed: onToggleEdit,
          selected: editing,
        ),
        NavigateIconAction(
          icon: Icons.restart_alt,
          tooltip: S.of(context).worldsNavigateReset,
          onPressed: onReset,
        ),
      ],
    );
  }
}

class _ResourceCard extends StatelessWidget {
  final NavigateSettings settings;
  final int resourceCount;
  final bool editing;
  final VoidCallback onToggleEdit;
  final VoidCallback onReset;
  final VoidCallback onClear;
  final ValueChanged<NavigateSettings> onChanged;

  const _ResourceCard({
    required this.settings,
    required this.resourceCount,
    required this.editing,
    required this.onToggleEdit,
    required this.onReset,
    required this.onClear,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: Icons.inventory,
      title: S.of(context).worldsNavigateResource,
      stretch: true,
      value: S.of(context).worldsNavigateResourceValue(resourceCount),
      selected: editing,
      actions: [
        NavigateIconAction(
          icon: editing ? Icons.check : Icons.touch_app,
          tooltip: editing
              ? S.of(context).worldsNavigateResourceEditExit
              : S.of(context).worldsNavigateResourceEdit,
          onPressed: onToggleEdit,
          selected: editing,
        ),
        NavigateIconAction(
          icon: Icons.restart_alt,
          tooltip: S.of(context).worldsNavigateReset,
          onPressed: onReset,
        ),
        NavigateIconAction(
          icon: Icons.clear_all,
          tooltip: S.of(context).worldsNavigateResourceClear,
          onPressed: onClear,
        ),
      ],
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

class _ResourceLimitHint extends StatelessWidget {
  const _ResourceLimitHint();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 14,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              S.of(context).worldsNavigateResourceLimitHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PathLengthCard extends StatelessWidget {
  final bool loading;
  final bool useDouble;
  final List<Node>? path1;
  final List<Node>? path2;

  const _PathLengthCard({
    required this.loading,
    required this.useDouble,
    required this.path1,
    required this.path2,
  });

  @override
  Widget build(BuildContext context) {
    return NavigateCard(
      icon: Icons.route_outlined,
      title: S.of(context).worldsNavigatePathLength,
      stretch: true,
      value: loading
          ? null
          : useDouble
          ? '${path1?.length ?? 0} / ${path2?.length ?? 0}'
          : '${path1?.length ?? 0}',
      trailing: loading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : null,
    );
  }
}

class _RouteLegend extends StatelessWidget {
  const _RouteLegend();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _LegendBadge(color: pathColor, owner: 1),
              const SizedBox(width: 6),
              Text(S.of(context).worldsNavigateLegendPlayer1, style: textStyle),
              const SizedBox(width: 14),
              const _LegendBadge(color: path2Color, owner: 2),
              const SizedBox(width: 6),
              Text(S.of(context).worldsNavigateLegendPlayer2, style: textStyle),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            S.of(context).worldsNavigateLegendOwnerHint,
            style: textStyle?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _LegendBadge extends StatelessWidget {
  final Color color;
  final int owner;

  const _LegendBadge({required this.color, required this.owner});

  @override
  Widget build(BuildContext context) {
    final square = owner == 2;
    return Container(
      width: 16,
      height: 16,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: square ? BorderRadius.circular(4) : null,
      ),
      child: Text(
        '$owner',
        style: const TextStyle(
          color: Color(0xFF07121B),
          fontSize: 11,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}
