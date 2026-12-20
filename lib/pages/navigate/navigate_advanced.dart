import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:material_ui/material_ui.dart';

class NavigateWeightsSection extends StatelessWidget {
  static const int minWeight = 1;
  static const int maxWeight = 9;

  final NavigateWeights weights;
  final bool useDouble;
  final bool hasKeyResource;
  final ValueChanged<NavigateWeights> onChanged;
  final VoidCallback? onReset;

  const NavigateWeightsSection({
    super.key,
    required this.weights,
    required this.useDouble,
    required this.hasKeyResource,
    required this.onChanged,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final showKeyResource = hasKeyResource;
    final showWaiting = useDouble && hasKeyResource;
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: const PageStorageKey<String>('navigate-weights-advanced'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 6),
        childrenPadding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
        dense: true,
        visualDensity: VisualDensity.compact,
        leading: Icon(Icons.tune, size: 18, color: theme.colorScheme.onSurfaceVariant),
        title: Text(S.of(context).worldsNavigateAdvanced, style: theme.textTheme.bodyMedium),
        subtitle: Text(S.of(context).worldsNavigateAdvancedHint, style: hintStyle),
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                useDouble ? S.of(context).worldsNavigateWeightsDouble : S.of(context).worldsNavigateWeightsSingle,
                style: hintStyle,
              ),
            ),
          ),
          _buildWeightRow(
            context,
            label: S.of(context).worldsNavigateWeightNormal,
            hint: S.of(context).worldsNavigateWeightNormalHint,
            value: weights.normalWeight,
            onChanged: (value) => onChanged(weights.copyWith(normalWeight: value)),
          ),
          if (showKeyResource)
            _buildWeightRow(
              context,
              label: S.of(context).worldsNavigateWeightKeyResource,
              hint: S.of(context).worldsNavigateWeightKeyResourceHint,
              value: weights.keyResourceWeight,
              onChanged: (value) => onChanged(weights.copyWith(keyResourceWeight: value)),
            ),
          if (showWaiting)
            _buildWeightRow(
              context,
              label: S.of(context).worldsNavigateWeightWaiting,
              hint: S.of(context).worldsNavigateWeightWaitingHint,
              value: weights.waitingWeight,
              onChanged: (value) => onChanged(weights.copyWith(waitingWeight: value)),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 14, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(S.of(context).worldsNavigateWeightHint, style: hintStyle),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt, size: 16),
              label: Text(S.of(context).worldsNavigateAdvancedReset),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightRow(
    BuildContext context, {
    required String label,
    required String hint,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 1, bottom: 1),
      child: Row(
        children: [
          Expanded(
            child: Tooltip(
              message: hint,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
          _buildStepper(
            context,
            icon: Icons.remove,
            tooltip: S.of(context).worldsNavigateWeightDecrease,
            onPressed: value > minWeight ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 20,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          _buildStepper(
            context,
            icon: Icons.add,
            tooltip: S.of(context).worldsNavigateWeightIncrease,
            onPressed: value < maxWeight ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }

  Widget _buildStepper(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 14),
      style: IconButton.styleFrom(
        fixedSize: const Size(26, 26),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
