import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:idv_map_guides/pages/navigate/navigate_settings.dart';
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
    final update = onSettingsChanged;
    return NavigateSettingsBody(
      title: S.of(context).entrancesNavigateSetting,
      settings: settings,
      allLayers: allLayers,
      defaultWeights: defaultWeights,
      hasKeyResource: hasKeyResource,
      onSettingsChanged: update,
      leading: [
        NavigateStartEntranceCard(
          icon: Icons.flag,
          title: S.of(context).worldsNavigateStartNode,
          value: settings.startEntrance,
          entrances: entrances,
          onChanged: (value) => update(settings.copyWith(startEntrance: value)),
        ),
        if (settings.useDouble)
          NavigateStartEntranceCard(
            icon: Icons.flag_outlined,
            title: S.of(context).worldsNavigateDoubleStartNode,
            value: settings.startEntrance2,
            entrances: entrances,
            onChanged: (value) =>
                update(settings.copyWith(startEntrance2: value)),
          ),
      ],
    );
  }
}
