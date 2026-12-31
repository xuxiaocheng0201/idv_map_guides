import 'package:flutter/services.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/l10n.dart';
import 'package:idv_map_guides/core_data/worlds.dart';
import 'package:idv_map_guides/core_data/worlds_base.dart';
import 'package:idv_map_guides/core_navigator/serde.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:idv_map_guides/pages/worlds/world_navigate_panel.dart';
import 'package:idv_map_guides/painter/path_drawer.dart';
import 'package:idv_map_guides/painter/world_layer_paint.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

class WorldListPageArguments {
  final WorldsManager<BaseWorldsEnums> manager;
  final List<BaseWorldsEnums> worlds;
  final EntranceType entrance;
  final NavigateSettings settings;
  const WorldListPageArguments({required this.manager, required this.worlds, required this.entrance, required this.settings});

  @override
  String toString() {
    return 'WorldListPageArguments(type: ${manager.provider.type.name}, difficulty: ${manager.provider.difficulty.name}, worlds: ${worlds.map((e) => e.name).toList()}), entrance: ${entrance.index}';
  }
}

class WorldListPage extends StatefulWidget {
  final WorldListPageArguments arguments;
  const WorldListPage({super.key, required this.arguments});

  @override
  State<WorldListPage> createState() => _WorldListPageState();
}

class _WorldListPageState extends State<WorldListPage> with TickerProviderStateMixin {
  WorldsManager<BaseWorldsEnums> get manager => widget.arguments.manager;
  List<BaseWorldsEnums> get worlds => widget.arguments.worlds;
  List<GroundLayer> get layers => manager.provider.allLayers;
  EntranceType get entrance => widget.arguments.entrance;
  NavigateSettings get _defaultNavigateSettings => widget.arguments.settings;

  int _currentWorldIndex = 0;
  int _currentLayerIndex = 0;
  BaseWorldsEnums get _currentWorld => worlds[_currentWorldIndex];

  bool _navigateMode = true;
  bool _showNavigateProperties = true;
  NavigatePathView _navigatePathView = NavigatePathView.both;
  NavigateEditMode _navigateEditMode = NavigateEditMode.none;
  final Map<BaseWorldsEnums, NavigateSettings> _navigateSettings = <BaseWorldsEnums, NavigateSettings>{};

  NavigateSettings get _currentSettings => _navigateSettings[_currentWorld]!;

  bool _isFullscreen = false;
  bool _showStructureLabels = true;

  late final AnimationController _flowController;
  bool _guideActive = true;
  double? get _pathFlowPhase => _guideActive ? _flowController.value : null;

  void _toggleGuide() {
    setState(() => _guideActive = !_guideActive);
    if (_guideActive) {
      _flowController.repeat();
    } else {
      _flowController.stop();
    }
  }

  final FocusNode _focusNode = FocusNode(debugLabel: 'WorldListPage');
  DateTime? _viewMetricStartTime;
  String? _viewMetricMapName;
  String? _viewMetricEntranceName;

  void _startView() {
    if (!mounted) return;
    _viewMetricStartTime = DateTime.now();
    _viewMetricMapName = worldLabel(_currentWorld, context);
    _viewMetricEntranceName = entranceLabel(context, entrance);
    Sentry.addBreadcrumb(Breadcrumb.userInteraction(
      subCategory: 'viewWorld',
      data: {
        'type': manager.provider.type.assets,
        'difficulty': manager.provider.difficulty.assets,
        'world': _viewMetricMapName,
        'entrance': _viewMetricEntranceName,
        'layer': _currentLayerIndex,
      },
    ));
  }

  void _endView() {
    final startTime = _viewMetricStartTime;
    final mapName = _viewMetricMapName;
    final entranceName = _viewMetricEntranceName;
    if (startTime == null || mapName == null || entranceName == null) return;
    final elapsedMs = DateTime.now().difference(startTime).inMilliseconds;
    Sentry.metrics.distribution(
      'world_view',
      elapsedMs.toDouble(),
      unit: SentryMetricUnit.millisecond,
      attributes: {
        'map_name': SentryAttribute.string(mapName),
        'entrance_type': SentryAttribute.string(entranceName),
      },
    );
    _viewMetricStartTime = null;
    _viewMetricMapName = null;
    _viewMetricEntranceName = null;
  }

  void _switchView(int newWorldIndex) {
    _endView();
    setState(() => _currentWorldIndex = newWorldIndex);
    _startView();
  }

  @override
  void initState() {
    super.initState();
    _flowController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..repeat();
    for (final world in worlds) {
      _navigateSettings[world] = _defaultNavigateSettings;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startView();
    });
  }

  @override
  void dispose() {
    _endView();
    _flowController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        appBar: AppBar(
          title: Text(S.of(context).worldsShowMap),
          centerTitle: true,
          actions: [
            IconButton(
              onPressed: () => setState(() => _navigateMode = !_navigateMode),
              icon: const Icon(Icons.navigation_outlined),
              selectedIcon: const Icon(Icons.navigation),
              isSelected: _navigateMode,
              tooltip: S.of(context).worldsNavigateMode,
            ),
            IconButton(
              onPressed: _navigateMode ? () => setState(() => _showNavigateProperties = !_showNavigateProperties) : null,
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              isSelected: _showNavigateProperties,
              tooltip: S.of(context).worldsNavigateSetting,
            ),
            IconButton(
              onPressed: () => setState(() => _isFullscreen = !_isFullscreen),
              icon: Icon(_isFullscreen ? Icons.grid_view : Icons.fullscreen),
              isSelected: _isFullscreen,
              tooltip: _isFullscreen ? S.of(context).worldsFullscreenExit : S.of(context).worldsFullscreen,
            ),
            IconButton(
              onPressed: () => setState(() => _showStructureLabels = !_showStructureLabels),
              icon: const Icon(Icons.label_off_outlined),
              selectedIcon: const Icon(Icons.label),
              isSelected: _showStructureLabels,
              tooltip: _showStructureLabels ? S.of(context).worldsStructureLabelsHide : S.of(context).worldsStructureLabelsShow,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: SegmentedButton(
                selected: {_currentWorldIndex},
                segments: [
                  for (final (index, world) in worlds.indexed)
                    ButtonSegment(
                      value: index,
                      label: Text(worldLabel(world, context)),
                    )
                ],
                showSelectedIcon: false,
                emptySelectionAllowed: false,
                multiSelectionEnabled: false,
                onSelectionChanged: (indexes) => _switchView(indexes.first),
              ),
            ),
          ],
        ),
        body: FutureBuilder<World>(
          future: manager.getWorld(_currentWorld),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || !snapshot.hasData) {
              if (snapshot.hasError) {
                Sentry.captureException(snapshot.error, stackTrace: snapshot.stackTrace);
              }
              return Center(
                child: IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => setState(() {}),
                ),
              );
            }
            final world = snapshot.data!;
            final layer = layers[_currentLayerIndex];
            final settings = _currentSettings;
            final navigateArguments = _navigateMode
                ? UnionNavigateArguments(
                    provider: manager.provider,
                    world: world,
                    defaultEntrance: entrance,
                  )
                : null;
            final oneArguments = navigateArguments?.oneArgument(settings);
            final doubleArguments = navigateArguments?.twoArgument(settings);
            final navigateDouble = settings.useDouble;
            final origin = manager.provider.navigateInfos(world);
            final hasKeyResource = origin.keyResource != null && settings.resolveResources(origin.resources, origin.possibleResources, allLayers: layers).contains(origin.keyResource!.position);
            Future<dynamic>? navigationFuture;
            if (navigateArguments != null) {
              navigationFuture = navigateDouble
                  ? manager.getNavigateDoubleResult(_currentWorld, doubleArguments!)
                  : manager.getNavigateResult(_currentWorld, oneArguments!);
            }
            return FutureBuilder(
              initialData: null,
              future: navigationFuture,
              builder: (context, asyncSnapshot) {
                List<Node>? path1;
                List<Node>? path2;
                var resourceOwners = const <Node, int>{};
                final data = asyncSnapshot.data;
                if (navigateDouble) {
                  if (data is DoubleRoutePath) {
                    path1 = data.path1;
                    path2 = data.path2;
                    resourceOwners = data.resourceOwners;
                  }
                } else {
                  if (data is List<Node>) path1 = data;
                }
                final loading = asyncSnapshot.connectionState != ConnectionState.done;
                final resources = navigateDouble ? doubleArguments?.resources : oneArguments?.resources;
                Widget buildLayerPaint(GroundLayer layer, bool auto) {
                  final hidePath1 = navigateDouble && _navigatePathView == NavigatePathView.path2;
                  final hidePath2 = navigateDouble && _navigatePathView == NavigatePathView.path1;
                  return WorldLayerPaint(
                    world: world,
                    layer: layer,
                    auto: auto,
                    resources: resources ?? <Node>{},
                    path: hidePath1 ? null : path1,
                    path2: hidePath2 ? null : path2,
                    resourceOwners: resourceOwners,
                    showLabels: _showStructureLabels,
                    structureLabels: manager.provider.structureLabels,
                    layerStructureLabels: manager.provider.layerStructureLabels,
                    pathFlowPhase: _pathFlowPhase,
                    onCellTap: _navigateMode ? (tapLayer, x, y) => _handleNavigateCellTap(world, tapLayer, x, y) : null,
                  );
                }
                return Row(
                  children: [
                    Expanded(
                      child: AnimatedBuilder(
                        animation: _flowController,
                        builder: (context, _) => Stack(
                          children: [
                            Positioned.fill(
                              child: _isFullscreen ?
                              Column(
                                children: [
                                  SegmentedButton(
                                    selected: {_currentLayerIndex},
                                    segments: [
                                      for (final (index, layer) in layers.indexed)
                                        ButtonSegment(
                                          value: index,
                                          label: Text(layerLabel(context, layer)),
                                        )
                                    ],
                                    showSelectedIcon: false,
                                    emptySelectionAllowed: false,
                                    multiSelectionEnabled: false,
                                    onSelectionChanged: (i) => setState(() {
                                      _currentLayerIndex = i.first;
                                    }),
                                  ),
                                  const SizedBox(height: 4),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: InteractiveViewer(
                                        child: buildLayerPaint(layer, false),
                                      ),
                                    ),
                                  ),
                                ],
                              ) :
                              OrientationBuilder(
                                builder: (context, orientation) {
                                  return Flex(
                                    direction: switch (orientation) {
                                      Orientation.portrait => Axis.vertical,
                                      Orientation.landscape => Axis.horizontal,
                                    },
                                    children: [
                                      for (final layer in layers)
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: Column(
                                              children: [
                                                Text(
                                                  layerLabel(context, layer),
                                                  style: Theme.of(context).textTheme.titleMedium,
                                                  textAlign: TextAlign.center,
                                                ),
                                                const SizedBox(height: 4),
                                                Expanded(
                                                  child: buildLayerPaint(layer, true),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              right: 12,
                              bottom: 12,
                              child: _GuideControls(
                                active: _guideActive,
                                hasPath: path1 != null && path1.isNotEmpty,
                                onToggle: _toggleGuide,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_navigateMode && _showNavigateProperties)
                      SizedBox(
                        width: 300,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: SingleChildScrollView(
                            child: WorldNavigatePanel(
                              settings: settings,
                              allLayers: layers,
                              oneArguments: oneArguments,
                              doubleArguments: doubleArguments,
                              path1: path1,
                              path2: path2,
                              loading: loading,
                              hasKeyResource: hasKeyResource,
                              defaultWeights: origin.navigateWeights,
                              pathView: _navigatePathView,
                              editMode: _navigateEditMode,
                              onSettingsChanged: (value) => setState(() => _navigateSettings[_currentWorld] = value),
                              onPathViewChanged: (value) => setState(() => _navigatePathView = value),
                              onEditModeChanged: (value) => setState(() => _navigateEditMode = value),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final reverse = HardwareKeyboard.instance.isShiftPressed;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.escape:
        Navigator.of(context).maybePop();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.tab:
        if (_isFullscreen) {
          _cycleLayer(reverse: reverse);
        } else {
          _cycleWorld(reverse: reverse);
        }
        return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _cycleLayer({required bool reverse}) {
    final len = layers.length;
    setState(() {
      _currentLayerIndex = (_currentLayerIndex + (reverse ? -1 : 1) + len) % len;
    });
  }

  void _cycleWorld({required bool reverse}) {
    final len = worlds.length;
    _switchView((_currentWorldIndex + (reverse ? -1 : 1) + len) % len);
  }

  void _handleNavigateCellTap(World world, GroundLayer layer, int x, int y) {
    if (!_navigateMode || _navigateEditMode == NavigateEditMode.none) return;
    final cell = world.cell(layer, x, y);
    if (cell == null || cell.structureId == null) return;
    final settings = _currentSettings;
    switch (_navigateEditMode) {
      case NavigateEditMode.none:
        break;
      case NavigateEditMode.start:
        setState(() => _navigateSettings[_currentWorld] = settings.copyWith(overrideStart: Node(layer, x, y)));
        break;
      case NavigateEditMode.start2:
        setState(() => _navigateSettings[_currentWorld] = settings.copyWith(overrideStart2: Node(layer, x, y)));
        break;
      case NavigateEditMode.resource:
        final groupIds = world.structureResourceGroupIds(cell.structureId!);
        final targets = world.structureResourceGroup(cell.structureId!);
        final selected = Set<Node>.of(settings.resolveResources(world.resources, world.possibleResources, allLayers: layers));
        if (targets.isEmpty) {
          final manual = selected.where((node) {
            if (world.allResources.contains(node)) return false;
            final structureId = world.cell(node.layer, node.x, node.y)?.structureId;
            return structureId != null && groupIds.contains(structureId);
          }).toSet();
          if (manual.isEmpty) {
            selected.add(Node(layer, x, y));
          } else {
            selected.removeAll(manual);
          }
        } else if (targets.every(selected.contains)) {
          selected.removeAll(targets);
        } else {
          selected.addAll(targets);
        }
        setState(() => _navigateSettings[_currentWorld] = settings.copyWith(overrideResources: selected));
        break;
    }
  }
}

class _GuideControls extends StatelessWidget {
  const _GuideControls({
    required this.active,
    required this.hasPath,
    required this.onToggle,
  });

  final bool active;
  final bool hasPath;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Material(
      color: const Color(0xD90C151E),
      elevation: 3,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        onPressed: hasPath ? onToggle : null,
        iconSize: 20,
        tooltip: active ? s.worldsNavigateGuideStop : s.worldsNavigateGuidePlay,
        color: active ? pathColor : const Color(0xFF8FA3B5),
        icon: Icon(active ? Icons.pause_rounded : Icons.play_arrow_rounded),
      ),
    );
  }
}
