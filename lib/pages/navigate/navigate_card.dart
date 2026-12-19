import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core_data/l10n.dart';
import 'package:material_ui/material_ui.dart';

const ButtonStyle navigateCompactSegmentStyle = ButtonStyle(
  visualDensity: VisualDensity.compact,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  minimumSize: WidgetStatePropertyAll(Size.zero),
  padding: WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 4, vertical: 0),
  ),
  textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12)),
);

class NavigateIconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool selected;

  const NavigateIconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        fixedSize: const Size(30, 30),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        foregroundColor: selected ? scheme.primary : scheme.onSurfaceVariant,
        backgroundColor: selected ? scheme.primaryContainer : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}

class NavigateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? value;
  final bool selected;
  final bool stretch;
  final Widget? trailing;
  final Widget? body;
  final List<Widget> actions;

  const NavigateCard({
    super.key,
    required this.icon,
    required this.title,
    this.value,
    this.selected = false,
    this.stretch = false,
    this.trailing,
    this.body,
    this.actions = const <Widget>[],
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final trailing = this.trailing;
    final body = this.body;
    final header = Row(
      children: [
        Icon(icon, size: 18, color: selected ? scheme.primary : scheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w600 : null,
                  ),
                ),
                if (value != null)
                  TextSpan(
                    text: '  $value',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: selected ? scheme.primary : scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (actions.isNotEmpty) ...[
          const SizedBox(width: 4),
          for (final action in actions) action,
        ],
        if (trailing != null) ...[
          const SizedBox(width: 4),
          trailing,
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      child: body == null ? header : Column(
        crossAxisAlignment: stretch ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
        children: [
          header,
          const SizedBox(height: 6),
          body,
        ],
      ),
    );
  }
}

class NavigateLayerSegments extends StatelessWidget {
  final List<GroundLayer> allLayers;
  final Set<GroundLayer> selected;
  final ValueChanged<Set<GroundLayer>> onChanged;

  const NavigateLayerSegments({
    super.key,
    required this.allLayers,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<GroundLayer>(
      segments: [
        for (final layer in allLayers)
          ButtonSegment<GroundLayer>(value: layer, label: Text(layerLabel(context, layer))),
      ],
      selected: selected,
      showSelectedIcon: false,
      multiSelectionEnabled: true,
      emptySelectionAllowed: false,
      onSelectionChanged: onChanged,
      style: navigateCompactSegmentStyle,
    );
  }
}
