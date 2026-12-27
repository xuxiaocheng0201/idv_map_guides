import 'dart:math';

import 'package:collection/collection.dart';
import 'package:file_picker/file_picker.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/l10n.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/l10n.dart';
import 'package:idv_map_guides/pages/editors/corridor_cells_editor_dialog.dart';
import 'package:idv_map_guides/pages/editors/corridor_rotation.dart';
import 'package:idv_map_guides/pages/editors/editor_store.dart';
import 'package:idv_map_guides/pages/editors/value_editor.dart';
import 'package:idv_map_guides/pages/editors/world_editor_registry.dart';
import 'package:idv_map_guides/painter/editor_world_painter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

class WorldEditorPage extends StatefulWidget {
  final String mapKey;
  final EditorStore store;
  const WorldEditorPage({super.key, required this.mapKey, required this.store});

  @override
  State<WorldEditorPage> createState() => _WorldEditorPageState();
}

class _WorldEditorPageState extends State<WorldEditorPage> {
  late WorldEditorRegistry _registry;
  late GroundLayer _currentLayer;
  bool _isEditingEntrances = false;
  bool _isPickingPosition = false;
  int? _selectedInstanceIndex;
  Position? _selectedCell;

  final ScrollController _toolsScrollController = ScrollController();

  WorldCodec get codec => widget.store.codec;

  @override
  void initState() {
    super.initState();
    _registry = WorldEditorRegistry(widget.store);
    _currentLayer = codec.layers.first;
    _registry.read(setState);
    _registry.buildWorld(setState);
    _selectedInstanceIndex = null;
    _selectedCell = null;
  }

  @override
  void dispose() {
    _toolsScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('地图编辑器'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            color: Colors.red,
            tooltip: '清空',
            onPressed: () async {
              await showDialog<void>(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    content: const Text('确认是否清空地图'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('取消'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          widget.store.resetWorld();
                          _registry.read(setState);
                          _registry.buildWorld(setState);
                          setState(() {
                            _currentLayer = codec.layers.first;
                            _isPickingPosition = false;
                            _selectedInstanceIndex = null;
                            _selectedCell = null;
                          });
                        },
                        child: const Text('确认'),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: '导入',
            onPressed: () async {
              final file = await FilePicker.pickFile(
                initialDirectory: widget.store.saveDirectory,
              );
              if (file == null) return;
              final path = file.path;
              if (path == null) {
                widget.store.saveDirectory = null;
                widget.store.saveFilename = null;
              } else {
                widget.store.saveDirectory = p.dirname(path);
                widget.store.saveFilename = p.basename(path);
              }
              final content = await file.readAsBytes();
              widget.store.worldData = content;
              _registry.read(setState);
              _registry.buildWorld(setState);
              setState(() {
                _isPickingPosition = false;
                _selectedInstanceIndex = null;
                _selectedCell = null;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: '保存',
            onPressed: () => _registry.write(),
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: '导出',
            onPressed: () => FilePicker.saveFile(
              initialDirectory: widget.store.saveDirectory,
              fileName: widget.store.saveFilename ?? 'world.data',
              bytes: widget.store.worldData,
            ),
          ),
        ],
        backgroundColor: Theme.of(context).splashColor,
        surfaceTintColor: Colors.transparent,
      ),
      body: Row(
        children: [
          Expanded(
            flex: 1,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.add),
                          label: const Text('添加'),
                          onPressed: _addInstance,
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          color: Colors.red,
                          tooltip: '删除当前结构',
                          onPressed: _selectedInstanceIndex == null ? null : _removeInstance,
                        ),
                        const SizedBox(width: 8),
                        if (_registry.hasErrors)
                          IconButton(
                            icon: const Icon(
                              Icons.error,
                              color: Colors.red,
                            ),
                            tooltip: '点击查看地图错误',
                            onPressed: _showErrorsDialog,
                          ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: Icon(
                            _isEditingEntrances ? Icons.door_front_door : Icons.door_front_door_outlined,
                          ),
                          tooltip: _isEditingEntrances ? '退出入口编辑' : '编辑入口',
                          onPressed: () => setState(() {
                            _isEditingEntrances = !_isEditingEntrances;
                            _isPickingPosition = false;
                            _selectedInstanceIndex = null;
                            _selectedCell = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _registry.worldFile.instances.length,
                    itemBuilder: (context, index) {
                      final instance = _registry.worldFile.instances[index];
                      final hasError = _registry.errorsByInstanceIndex.containsKey(index);
                      return ListTile(
                        selected: index == _selectedInstanceIndex,
                        title: Text(
                          '#${index + 1} ${instance.typeName}',
                          style: TextStyle(color: hasError ? Colors.red : null),
                        ),
                        subtitle: Text(
                          '层级: ${layerLabel(context, instance.layer)}  位置: (${instance.originX}, ${instance.originY}) 旋转 ${instance.rotation.label(context)}',
                        ),
                        onTap: () => setState(() {
                          _selectedInstanceIndex = index;
                          _isPickingPosition = false;
                        }),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            flex: 3,
            child: _buildWorldViewer(context),
          ),
          const VerticalDivider(width: 1),
          SizedBox(
            width: 300,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: LayoutBuilder(
                builder: (context, constraints) => ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: SingleChildScrollView(
                    child: _isEditingEntrances ? _buildEntranceProperties(context) : _buildInstanceProperties(context),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _addInstance() {
    final structureId = _registry.addInstance(_currentLayer, setState);
    _registry.buildWorld(setState);
    setState(() => _selectedInstanceIndex = structureId);
  }

  void _removeInstance() {
    final index = _selectedInstanceIndex;
    if (index == null || !_isValidInstanceIndex(index)) return;
    _deleteInstance(index);
  }

  bool _isValidInstanceIndex(int index) =>
      index >= 0 && index < _registry.worldFile.instances.length;

  int? get _validSelectedInstanceIndex {
    final index = _selectedInstanceIndex;
    if (index == null || !_isValidInstanceIndex(index)) return null;
    return index;
  }

  void _deleteInstance(int index) {
    _registry.removeInstance(index, setState);
    _registry.buildWorld(setState);
    setState(() {
      _selectedInstanceIndex = null;
      _isPickingPosition = false;
      _selectedCell = null;
    });
  }

  void _showErrorsDialog() {
    final allErrors = <String>[];
    _registry.errorsByInstanceIndex.forEach((index, errors) {
      final instance = _registry.worldFile.instances[index];
      allErrors.add('结构 #${index + 1} ${instance.typeName}:');
      for (final e in errors.errors) {
        allErrors.add('  - $e');
      }
    });
    if (!_registry.globalErrors.isEmpty) {
      allErrors.add('跨结构验证');
      for (final e in _registry.globalErrors.errors) {
        allErrors.add('  - $e');
      }
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('地图错误'),
        content: SizedBox(
          width: MediaQuery.widthOf(context) * 0.5,
          height: MediaQuery.heightOf(context) * 0.5,
          child: ListView(
            children: allErrors.map((e) => Text(e)).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
        ],
      ),
    );
  }

  Widget _buildWorldViewer(BuildContext context) {
    final currentLayerInWorld = _registry.worldFile.layers.contains(_currentLayer);
    return Column(
      children: [
        Scrollbar(
          controller: _toolsScrollController,
          thumbVisibility: true,
          thickness: 4,
          child: SingleChildScrollView(
            controller: _toolsScrollController,
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                currentLayerInWorld ? IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: () {
                    setState(() => _registry.worldFile.layers.remove(_currentLayer));
                    _registry.buildWorld(setState);
                  },
                ) : IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    setState(() => _registry.worldFile.layers.add(_currentLayer));
                    _registry.buildWorld(setState);
                  },
                ),
                for (final layer in codec.layers)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: ChoiceChip(
                      label: Text(layerLabel(context, layer)),
                      selected: _currentLayer == layer,
                      onSelected: (selected) => setState(() => _currentLayer = layer),
                      backgroundColor: _registry.worldFile.layers.contains(layer) ? null : Colors.grey.withValues(alpha: 0.3),
                    ),
                  ),
                const SizedBox(width: 16),
                ValueEditor(
                  label: 'X',
                  value: _registry.worldFile.minX,
                  onSet: (newMinX) {
                    setState(() => _registry.worldFile.minX = newMinX);
                    _registry.buildWorld(setState);
                  },
                ),
                const SizedBox(width: 16),
                ValueEditor(
                  label: '～',
                  value: _registry.worldFile.maxX,
                  onSet: (newMaxX) {
                    setState(() => _registry.worldFile.maxX = newMaxX);
                    _registry.buildWorld(setState);
                  },
                ),
                const SizedBox(width: 16),
                ValueEditor(
                  label: 'Y',
                  value: _registry.worldFile.minY,
                  onSet: (newMinY) {
                    setState(() => _registry.worldFile.minY = newMinY);
                    _registry.buildWorld(setState);
                  },
                ),
                const SizedBox(width: 16),
                ValueEditor(
                  label: '～',
                  value: _registry.worldFile.maxY,
                  onSet: (newMaxY) {
                    setState(() => _registry.worldFile.maxY = newMaxY);
                    _registry.buildWorld(setState);
                  },
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: currentLayerInWorld ? Padding(
            padding: const EdgeInsets.all(8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cellSize = min(constraints.maxWidth / _registry.world.width, constraints.maxHeight / _registry.world.height);
                final paintSize = Size(_registry.world.width * cellSize, _registry.world.height * cellSize);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => _handleWorldTap(details.localPosition, paintSize, cellSize),
                  child: CustomPaint(
                    size: paintSize,
                    painter: EditorWorldPainter(
                      world: _registry.world,
                      layer: _currentLayer,
                      selectedStructure: _registry.instanceIndexToStructureId[_validSelectedInstanceIndex],
                    ),
                  ),
                );
              },
            ),
          ) : Center(
            child: const Text('当前层级不在地图中，请点击左上角添加'),
          ),
        ),
      ],
    );
  }

  void _handleWorldTap(Offset localPosition, Size paintSize, double cellSize) {
    if (paintSize.width == 0 || paintSize.height == 0) return;
    final world = _registry.world;
    final x = (localPosition.dx / cellSize).floor() + world.minX;
    final y = world.maxY - (localPosition.dy / cellSize).floor();
    if (_isEditingEntrances) {
      final position = Position(x: x, y: y);
      setState(() => _selectedCell = position);
      return;
    }
    if (_isPickingPosition) {
      final pickingIndex = _validSelectedInstanceIndex;
      if (pickingIndex == null) {
        setState(() {
          _selectedInstanceIndex = null;
          _isPickingPosition = false;
        });
      } else {
        final instance = _registry.worldFile.instances[pickingIndex];
        setState(() {
          instance.originX = x;
          instance.originY = y;
          _isPickingPosition = false;
        });
        _registry.buildWorld(setState);
        return;
      }
    }
    final cell = world.cell(_currentLayer, x, y);
    if (cell == null || cell.structureId == null) {
      setState(() => _selectedInstanceIndex = null);
      return;
    }
    int? instanceIndex;
    for (final entry in _registry.instanceIndexToStructureId.entries) {
      final (index, id) = (entry.key, entry.value);
      if (id == cell.structureId) {
        instanceIndex = index;
        break;
      }
    }
    if (instanceIndex != null) {
      setState(() => _selectedInstanceIndex = instanceIndex);
    }
  }

  Widget _buildEntranceProperties(BuildContext context) {
    final position = _selectedCell;
    if (position == null) {
      return const Center(
        child: Text('请选择一个单元格'),
      );
    }
    EntranceType? currentType;
    for (final entry in _registry.worldFile.entrances.entries) {
      if (position == entry.value) {
        currentType = entry.key;
        break;
      }
    }
    return Column(
      children: [
        Text(
          '单元格 (${position.x}, ${position.y})',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const Divider(),
        DropdownButtonFormField<int>(
          initialValue: currentType == null ? 0 : (currentType.code + 1),
          decoration: const InputDecoration(labelText: '入口类型'),
          items: [
            const DropdownMenuItem(value: 0, child: Text('无')),
            for (final type in codec.entrances)
              DropdownMenuItem(value: type.code + 1, child: Text(entranceLabel(context, type))),
          ],
          onChanged: (index) {
            if (currentType != null) setState(() => _registry.worldFile.entrances.remove(currentType));
            if (index == null || index == 0) {
              _registry.buildWorld(setState);
            } else {
              final value = codec.entrances.firstWhere((e) => e.code + 1 == index);
              setState(() => _registry.worldFile.entrances[value] = position);
              _registry.buildWorld(setState);
            }
          },
        ),
      ],
    );
  }

  Widget _buildInstanceProperties(BuildContext context) {
    final index = _validSelectedInstanceIndex;
    if (index == null) {
      return const Center(
        child: Text('请选择一个结构实例'),
      );
    }
    final instance = _registry.worldFile.instances[index];
    final hasCorridorCells = instance.cells?.isNotEmpty ?? false;
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Text(
                '#${index + 1} ${instance.typeName}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                tooltip: '删除此结构实例',
                onPressed: () => _deleteInstance(index),
              ),
              IconButton(
                icon: const Icon(Icons.copy),
                tooltip: '复制此结构实例',
                onPressed: () {
                  final newIndex = _registry.duplicateInstance(index, setState);
                  _registry.buildWorld(setState);
                  setState(() {
                    _selectedInstanceIndex = newIndex;
                    _isPickingPosition = true;
                    _selectedCell = null;
                  });
                },
              ),
            ],
          ),
        ),
        const Divider(),
        DropdownButtonFormField<String>(
          initialValue: _registry.structures.containsKey(instance.typeName) || instance.typeName == corridorTypeName ? instance.typeName : null,
          decoration: const InputDecoration(labelText: '结构类型'),
          items: _registry.structures.keys
              .map((name) => DropdownMenuItem(value: name, child: Text(name)))
              .toList()
            ..add(const DropdownMenuItem(value: corridorTypeName, child: Text(corridorTypeName)))
            ..sortBy((e) => e.value!),
          onChanged: (value) {
            if (value != null) {
              setState(() {
                instance.typeName = value;
                if (value != corridorTypeName) {
                  instance.cells = null;
                } else {
                  instance.cells ??= <Position, CellInfo>{};
                }
              });
              _registry.buildWorld(setState);
            }
          },
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<GroundLayer>(
          initialValue: instance.layer,
          decoration: const InputDecoration(labelText: '所属层级'),
          items: codec.layers
              .map((layer) => DropdownMenuItem(value: layer, child: Text(layerLabel(context, layer))))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => instance.layer = value);
              _registry.buildWorld(setState);
            }
          },
        ),
        const SizedBox(height: 8),
        ValueEditor(
          label: '原点 X',
          value: instance.originX,
          onSet: (newOriginX) {
            setState(() => instance.originX = newOriginX);
            _registry.buildWorld(setState);
          },
        ),
        const SizedBox(height: 8),
        ValueEditor(
          label: '原点 Y',
          value: instance.originY,
          onSet: (newOriginY) {
            setState(() => instance.originY = newOriginY);
            _registry.buildWorld(setState);
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: Icon(_isPickingPosition ? Icons.my_location : Icons.location_searching),
          label: Text(_isPickingPosition ? '点击地图选择位置' : '在地图上选择位置'),
          onPressed: () => setState(() {
            _isPickingPosition = !_isPickingPosition;
            _selectedCell = null;
          }),
        ),
        const SizedBox(height: 8),
        Builder(
          builder: (context) {
            final List<Rotation> allowedRotations;
            if (instance.typeName == corridorTypeName) {
              allowedRotations = [Rotation.cw0];
            } else if (_registry.structures[instance.typeName]?.isNoDirection ?? false) {
              allowedRotations = [Rotation.cw0, Rotation.cw90];
            } else {
              allowedRotations = Rotation.values;
            }
            return DropdownButtonFormField<Rotation>(
              initialValue: allowedRotations.contains(instance.rotation) ? instance.rotation : null,
              decoration: const InputDecoration(labelText: '旋转'),
              items: allowedRotations
                  .map((rotation) => DropdownMenuItem(value: rotation, child: Text(rotation.label(context))))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => instance.rotation = value);
                  _registry.buildWorld(setState);
                }
              },
            );
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(instance.isSuspicious ? '需要校对' : '校对完成'),
            const SizedBox(width: 8),
            Switch(
              value: instance.isSuspicious,
              onChanged: (value) {
                setState(() => instance.isSuspicious = value);
                _registry.buildWorld(setState);
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (instance.typeName == corridorTypeName) ...[
          ElevatedButton.icon(
            icon: const Icon(Icons.edit),
            label: const Text('打开走廊编辑器'),
            onPressed: () => _openCorridorCellsEditor(instance),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: '逆时针旋转走廊单元格 90°',
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.rotate_90_degrees_ccw),
                    label: const Text('逆时针'),
                    onPressed: hasCorridorCells ? () => _rotateCorridor(instance, Rotation.cw270) : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Tooltip(
                  message: '顺时针旋转走廊单元格 90°',
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.rotate_90_degrees_cw),
                    label: const Text('顺时针'),
                    onPressed: hasCorridorCells ? () => _rotateCorridor(instance, Rotation.cw90) : null,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (_registry.errorsByInstanceIndex.containsKey(index)) ...[
          const Divider(),
          const Text('该实例存在错误：', style: TextStyle(color: Colors.red)),
          ..._registry.errorsByInstanceIndex[index]!.errors.map((e) => Text('• $e')),
        ],
      ],
    );
  }

  void _rotateCorridor(StructureInstance instance, Rotation rotation) {
    final cells = instance.cells;
    if (cells == null || cells.isEmpty) return;
    final rotated = rotateCorridorCells(
      cells: cells,
      originX: instance.originX,
      originY: instance.originY,
      rotation: rotation,
    );
    setState(() => instance.cells = rotated.cells);
    _registry.buildWorld(setState);
  }

  Future<void> _openCorridorCellsEditor(StructureInstance instance) async {
    final cells = instance.cells ?? <Position, CellInfo>{};
    final result = await showDialog<Map<Position, CellInfo>?>(
      context: context,
      barrierDismissible: false,
      builder: (context) => CorridorCellsEditorDialog(cells: cells),
    );
    if (result != null) {
      setState(() {
        instance.cells = result;
        _registry.buildWorld(setState);
      });
    }
  }
}
