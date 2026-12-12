import 'dart:collection';

import 'package:collection/collection.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/classification.dart';
import 'package:idv_map_guides/core_data/l10n.dart';
import 'package:idv_map_guides/core_data/worlds.dart';
import 'package:idv_map_guides/core_data/worlds_base.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:idv_map_guides/main.dart';
import 'package:idv_map_guides/pages/worlds_page.dart';
import 'package:idv_map_guides/painter/entrance_thumbnail_painter.dart';
import 'package:idv_map_guides/routes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

class EntranceFeaturePageArguments {
  final WorldsManager<BaseWorldsEnums> manager;
  const EntranceFeaturePageArguments({required this.manager});

  @override
  String toString() {
    return 'EntranceFeaturePageArguments(type: ${manager.provider.type.name}, difficulty: ${manager.provider.difficulty.name})';
  }
}

class EntranceFeaturePage extends StatefulWidget {
  final EntranceFeaturePageArguments arguments;
  const EntranceFeaturePage({super.key, required this.arguments});

  @override
  State<EntranceFeaturePage> createState() => _EntranceFeaturePageState();
}

class _EntranceFeaturePageState extends State<EntranceFeaturePage> with SingleTickerProviderStateMixin {
  WorldsManager<BaseWorldsEnums> get manager => widget.arguments.manager;

  bool _loading = true;
  bool _loadError = false;
  final Map<EntranceType, SplayTreeMap<EntranceFeature, LinkedHashMap<BoolList, List<BaseWorldsEnums>>>> _worlds = {};

  NavigateSettings _defaultNavigateSettings = NavigateSettings();
  bool _showNavigateProperties = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  EntranceThumbnailPainter _painter(World world, BaseWorldsEnums worldType, EntranceType entrance) {
    final paint = manager.provider.entranceThumbnail(worldType, entrance);
    return paint == null
        ? EntranceThumbnailPainter.auto(world: world, entrance: entrance)
        : EntranceThumbnailPainter.custom(world: world, entrance: entrance,
      offsetMinX: paint.minX, offsetMaxX: paint.maxX,
      offsetMinY: paint.minY, offsetMaxY: paint.maxY,
    );
  }

  Future<void> _loadAllData() async {
    try {
      for (final entrance in manager.provider.validEntrances) {
        final featureMap = SplayTreeMap<EntranceFeature, LinkedHashMap<BoolList, List<BaseWorldsEnums>>>();
        for (final worldType in manager.provider.allWorlds) {
          final world = await manager.getWorld(worldType);
          final painter = _painter(world, worldType, entrance);
          final signature = painter.getSignature();
          final feature = manager.provider.inferEntranceFeature(world, entrance);
          featureMap.putIfAbsent(feature, () => LinkedHashMap<BoolList, List<BaseWorldsEnums>>(
            equals: (a, b) => const ListEquality<bool>().equals(a, b),
            hashCode: (a) => const ListEquality<bool>().hash(a),
          )).putIfAbsent(signature, () => []).add(worldType);
        }
        _worlds[entrance] = featureMap;
      }
      if (mounted) setState(() => _loading = false);
    } catch (e, st) {
      Sentry.captureException(e, stackTrace: st);
      if (mounted) setState(() { _loading = false; _loadError = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context).entrancesChooseMap(manager.provider.type.label(context), manager.provider.difficulty.label(context))),
        actions: [
          IconButton(
            onPressed: _loading ? null : () => setState(() => _showNavigateProperties = !_showNavigateProperties),
            icon: Icon(_showNavigateProperties ? Icons.settings : Icons.settings_outlined),
            tooltip: S.of(context).worldsNavigateSetting,
          ),
          if (initializeSentry)
            IconButton(
              icon: const Icon(Icons.feedback),
              tooltip: S.of(context).feedback,
              onPressed: () => SentryFeedbackForm.show(context),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError
          ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red),
                Text(S.of(context).loadError),
              ],
            ),
          )
          : Row(
            children: [
              Expanded(child: _buildEntranceTabBar(context)),
              if (_showNavigateProperties)
                SizedBox(
                  width: 300,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: SingleChildScrollView(
                      child: _buildNavigateProperties(context),
                    ),
                  ),
                ),
            ],
          ),
    );
  }

  Widget _buildNavigateProperties(BuildContext context) {
    final settings = _defaultNavigateSettings;
    const ButtonStyle compactSegmentStyle = ButtonStyle(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      minimumSize: WidgetStatePropertyAll(Size.zero),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      ),
      textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12)),
    );
    return Column(
      children: [
        Text(
          S.of(context).entrancesNavigateSetting,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        _buildNavigateCard(
          context,
          icon: Icons.people_alt,
          title: S.of(context).worldsNavigateDoubleMode,
          trailing: Switch(
            value: settings.useDouble,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (value) => setState(() => _defaultNavigateSettings = settings.copyWith(useDouble: value)),
          ),
        ),
        _buildNavigateCard(
          context,
          icon: Icons.flag,
          title: S.of(context).worldsNavigateStartNode,
          body: SegmentedButton<EntranceType?>(
            segments: [
              ButtonSegment<EntranceType?>(value: null, label: Text(S.of(context).entrancesNavigateSettingDefault)),
              for (final entrance in manager.provider.validEntrances)
                ButtonSegment<EntranceType?>(value: entrance, label: Text(entranceLabel(context, entrance))),
            ],
            selected: {settings.startEntrance},
            showSelectedIcon: false,
            emptySelectionAllowed: false,
            multiSelectionEnabled: false,
            onSelectionChanged: (value) => setState(() => _defaultNavigateSettings = settings.copyWith(startEntrance: value.first)),
            style: compactSegmentStyle,
          ),
        ),
        if (settings.useDouble)
          _buildNavigateCard(
            context,
            icon: Icons.flag_outlined,
            title: S.of(context).worldsNavigateDoubleStartNode,
            body: SegmentedButton<EntranceType?>(
              segments: [
                ButtonSegment<EntranceType?>(value: null, label: Text(S.of(context).entrancesNavigateSettingDefault)),
                for (final entrance in manager.provider.validEntrances)
                  ButtonSegment<EntranceType?>(value: entrance, label: Text(entranceLabel(context, entrance))),
              ],
              selected: {settings.startEntrance2},
              showSelectedIcon: false,
              emptySelectionAllowed: false,
              multiSelectionEnabled: false,
              onSelectionChanged: (value) => setState(() => _defaultNavigateSettings = settings.copyWith(startEntrance2: value.first)),
              style: compactSegmentStyle,
            ),
          ),
        _buildNavigateCard(
          context,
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
            onSelectionChanged: (value) => setState(() => _defaultNavigateSettings = settings.copyWith(resourceScope: value.first)),
            style: compactSegmentStyle,
          ),
        ),
        _buildNavigateCard(
          context,
          icon: Icons.key,
          title: S.of(context).worldsNavigateKeyResource,
          trailing: Switch(
            value: settings.useKeyResource,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (value) => setState(() => _defaultNavigateSettings = settings.copyWith(useKeyResource: value)),
          ),
        ),
        _buildNavigateCard(
          context,
          icon: Icons.exit_to_app,
          title: S.of(context).worldsNavigateExit,
          trailing: Switch(
            value: settings.useExits,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (value) => setState(() => _defaultNavigateSettings = settings.copyWith(useExits: value)),
          ),
        ),
      ],
    );
  }

  Widget _buildNavigateCard(BuildContext context, {
    required IconData icon,
    required String title,
    String? value,
    bool selected = false,
    Widget? trailing,
    Widget? body,
    List<Widget> actions = const <Widget>[],
  }) {
    final header = Row(
      children: [
        Icon(icon, size: 18, color: selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant),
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
                      color: selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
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
        children: [
          header,
          const SizedBox(height: 6),
          body,
        ],
      ),
    );
  }

  Widget _buildEntranceTabBar(BuildContext context) {
    final entrances = manager.provider.validEntrances;
    return DefaultTabController(
      length: entrances.length,
      child: Column(
        children: [
          TabBar(
            tabs: [
              for (final entrance in entrances)
                Tab(text: entranceLabel(context, entrance)),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                for (final entrance in entrances)
                  _buildFeatureTabBar(context, entrance),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureTabBar(BuildContext context, EntranceType entrance) {
    final worlds = _worlds[entrance]!;
    return DefaultTabController(
      length: worlds.length,
      child: Column(
        children: [
          TabBar.secondary(
            tabs: [
              for (final feature in worlds.keys)
                Tab(text: entranceFeatureLabel(context, feature)),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                for (final entry in worlds.entries)
                  _buildThumbnailGrid(context, entrance, entry.key, entry.value),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnailGrid(BuildContext context, EntranceType entrance, EntranceFeature _, LinkedHashMap<BoolList, List<BaseWorldsEnums>> worlds) {
    final worldsList = worlds.values.toList();
    return Padding(
      padding: const EdgeInsets.all(8),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 180,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: worldsList.length,
        itemBuilder: (context, index) {
          final worlds = worldsList[index];
          final firstWorld = worlds.first;
          return LayoutBuilder(
            builder: (context, constraints) {
              return Tooltip(
                message: worlds.map((m) => worldLabel(m, context)).join(' / '),
                verticalOffset: constraints.maxWidth / 2 + 4,
                showDuration: const Duration(seconds: 3),
                child: FutureBuilder<World>(
                  future: manager.getWorld(firstWorld),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      Sentry.captureException(snapshot.error!, stackTrace: snapshot.stackTrace!);
                      return const Center(child: Text('error'));
                    }
                    final world = snapshot.requireData;
                    return InkWell(
                      onTap: () {
                        final arguments = WorldListPageArguments(
                          manager: manager,
                          worlds: worlds,
                          entrance: entrance,
                          settings: _defaultNavigateSettings,
                        );
                        Sentry.addBreadcrumb(Breadcrumb.userInteraction(
                          subCategory: 'worldThumbnail',
                          data: {
                            'arguments': arguments.toString(),
                          },
                        ));
                        Navigator.pushNamed(
                          context,
                          Routes.worlds,
                          arguments: arguments,
                        );
                      },
                      child: CustomPaint(
                        painter: _painter(world, firstWorld, entrance),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
