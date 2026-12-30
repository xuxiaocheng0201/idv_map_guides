import 'dart:collection';

import 'package:collection/collection.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/classification.dart';
import 'package:idv_map_guides/core_data/l10n.dart';
import 'package:idv_map_guides/core_data/worlds.dart';
import 'package:idv_map_guides/core_data/worlds_base.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:idv_map_guides/main.dart';
import 'package:idv_map_guides/maps/phosphorescence_disease/entrance.dart';
import 'package:idv_map_guides/pages/entrances/entrance_navigate_panel.dart';
import 'package:idv_map_guides/pages/worlds/world_list_page.dart';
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

  NavigateWeights _mapWeights = const NavigateWeights();
  bool _hasKeyResource = false;

  final Map<BaseWorldsEnums, bool> _suspiciousWorlds = {};
  bool get _hasSuspiciousStructures => _suspiciousWorlds.values.any((suspicious) => suspicious);
  final Map<BaseWorldsEnums, bool> _missingStonecutter = {};
  bool get _hasMissingStonecutter => _missingStonecutter.values.any((missing) => missing);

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
      NavigateWeights? mapWeights;
      var hasKeyResource = false;
      _worlds.clear();
      _suspiciousWorlds.clear();
      _missingStonecutter.clear();
      final checkStonecutter = manager.provider.type == WorldType.phosphorescenceDisease;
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
          final infos = manager.provider.navigateInfos(world);
          mapWeights ??= infos.navigateWeights;
          hasKeyResource |= infos.keyResource != null;
          _suspiciousWorlds[worldType] = world.suspiciousStructures.isNotEmpty;
          _missingStonecutter[worldType] = checkStonecutter && world.entrances[PhosphorescenceDiseaseEntranceType.stonecutter] == null;
        }
        _worlds[entrance] = featureMap;
      }
      _mapWeights = mapWeights ?? const NavigateWeights();
      _hasKeyResource = hasKeyResource;
      if (mounted) setState(() => _loading = false);
    } catch (e, st) {
      Sentry.captureException(e, stackTrace: st);
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context).entrancesChooseMap(manager.provider.type.label(context), manager.provider.difficulty.label(context))),
        actions: [
          if (editorMode.value && !_loading && _hasSuspiciousStructures)
            const Tooltip(
              message: '当前难度下存在需要校对的结构',
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.report_gmailerrorred, color: Colors.red, size: 20),
              ),
            ),
          if (editorMode.value && !_loading && _hasMissingStonecutter)
            const Tooltip(
              message: '当前难度下存在缺少切石机入口的地图',
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
              ),
            ),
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
                      child: EntranceNavigatePanel(
                        settings: _defaultNavigateSettings,
                        entrances: manager.provider.validEntrances,
                        allLayers: manager.provider.allLayers,
                        defaultWeights: _mapWeights,
                        hasKeyResource: _hasKeyResource,
                        onSettingsChanged: (value) => setState(() => _defaultNavigateSettings = value),
                      ),
                    ),
                  ),
                ),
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
    final worlds = _worlds[entrance];
    if (worlds == null || worlds.isEmpty) {
      return Center(child: Text(S.of(context).loadError));
    }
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
          final suspiciousWorlds = [
            for (final worldType in worlds)
              if (_suspiciousWorlds[worldType] ?? false) worldType,
          ];
          final missingStonecutterWorlds = [
            for (final worldType in worlds)
              if (_missingStonecutter[worldType] ?? false) worldType,
          ];
          final marked = editorMode.value && (suspiciousWorlds.isNotEmpty || missingStonecutterWorlds.isNotEmpty);
          final message = [
            worlds.map((worldType) => worldLabel(worldType, context)).join(' / '),
            if (editorMode.value && suspiciousWorlds.isNotEmpty)
              '需要校对的结构：${suspiciousWorlds.map((m) => worldLabel(m, context)).join('、')}',
            if (editorMode.value && missingStonecutterWorlds.isNotEmpty)
              '缺少切石机入口：${missingStonecutterWorlds.map((m) => worldLabel(m, context)).join('、')}',
          ].join('\n');
          return LayoutBuilder(
            builder: (context, constraints) {
              return Tooltip(
                message: message,
                verticalOffset: constraints.maxWidth / 2 + 4,
                showDuration: const Duration(seconds: 3),
                child: FutureBuilder<World>(
                  future: manager.getWorld(firstWorld),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      Sentry.captureException(snapshot.error, stackTrace: snapshot.stackTrace);
                      return Center(
                        child: IconButton(
                          icon: const Icon(Icons.refresh),
                          onPressed: () => setState(() {}),
                        ),
                      );
                    }
                    final world = snapshot.data;
                    if (world == null) {
                      return const Center(child: Icon(Icons.error_outline));
                    }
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
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _painter(world, firstWorld, entrance),
                            ),
                          ),
                          if (marked)
                            Positioned(
                              top: 2,
                              right: 2,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 1.5),
                                ),
                              ),
                            ),
                        ],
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
