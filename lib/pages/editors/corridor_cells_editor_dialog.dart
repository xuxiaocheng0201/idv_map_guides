import 'dart:math';

import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/pages/editors/cell_properties_panel.dart';
import 'package:idv_map_guides/pages/editors/editor_store.dart';
import 'package:idv_map_guides/pages/editors/value_editor.dart';
import 'package:idv_map_guides/painter/editor_structure_painter.dart';
import 'package:material_ui/material_ui.dart';

class CorridorCellsEditorDialog extends StatefulWidget {
  final Map<Position, CellInfo> cells;

  const CorridorCellsEditorDialog({super.key, required this.cells});

  @override
  State<CorridorCellsEditorDialog> createState() => _CorridorCellsEditorDialogState();
}

class _CorridorCellsEditorDialogState extends State<CorridorCellsEditorDialog> {
  late Map<Position, CellInfo> _cells;
  int _width = defaultCanvasWidth;
  int _height = defaultCanvasHeight;
  Position? _selectedCell;

  @override
  void initState() {
    super.initState();
    _cells = Map.from(widget.cells);
    if (_cells.isNotEmpty) {
      _width = _cells.keys.map((p) => p.x).reduce(max) + 1;
      _height = _cells.keys.map((p) => p.y).reduce(max) + 1;
    }
    _selectedCell = null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('编辑走廊单元格'),
      content: SizedBox(
        width: MediaQuery.widthOf(context) * 0.7,
        height: MediaQuery.heightOf(context) * 0.6,
        child: Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cellSize = min(constraints.maxWidth / _width, constraints.maxHeight / _height);
                  final paintSize = Size(_width * cellSize, _height * cellSize);
                  return GestureDetector(
                    onTapUp: (details) {
                      final x = (details.localPosition.dx / cellSize).floor();
                      final y = _height - (details.localPosition.dy / cellSize).floor() - 1;
                      if (x < 0 || _width <= x || y < 0 || _height <= y) return;
                      final pos = Position(x: x, y: y);
                      setState(() {
                        if (_selectedCell == pos) {
                          _selectedCell = null;
                        } else {
                          _selectedCell = pos;
                          _cells.putIfAbsent(pos, () => const CellInfo());
                        }
                      });
                    },
                    child: CustomPaint(
                      size: paintSize,
                      painter: EditorStructurePainter(
                        structure: Structure(
                          name: corridorTypeName,
                          isCorridor: true,
                          isNoDirection: true,
                          cells: _cells,
                        ),
                        width: _width,
                        height: _height,
                        editingOutline: false,
                        selectedCell: _selectedCell,
                        selectedVertexIndex: null,
                      ),
                    ),
                  );
                },
              ),
            ),
            const VerticalDivider(width: 1),
            SizedBox(
              width: 240,
              child: _buildCorridorProperties(),
            ),
          ],
        ),
      ),
      actions: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('画布大小:'),
            const SizedBox(width: 8),
            ValueEditor(
              label: '宽',
              value: _width,
              onSet: (newWidth) => setState(() => _width = max(1, newWidth)),
            ),
            const SizedBox(width: 8),
            ValueEditor(
              label: '高',
              value: _height,
              onSet: (newHeight) => setState(() => _height = max(1, newHeight)),
            ),
          ],
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _cells),
          child: const Text('保存'),
        ),
      ],
    );
  }

  Widget _buildCorridorProperties() {
    final position = _selectedCell;
    if (position == null) {
      return const Center(
        child: Text('点击画布空白格子添加单元格'),
      );
    }
    return CellPropertiesPanel(
      position: position,
      cell: _cells[position]!,
      showStairs: false,
      showResource: false,
      showDoorQuickToggle: true,
      onChanged: (newCell) => setState(() => _cells[position] = newCell),
      onDelete: () => setState(() {
        _cells.remove(position);
        _selectedCell = null;
      }),
    );
  }
}
