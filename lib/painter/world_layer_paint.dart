import 'dart:math';

import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/structure_labels_ui.dart';
import 'package:idv_map_guides/painter/painter_common.dart';
import 'package:idv_map_guides/painter/path_drawer.dart';
import 'package:idv_map_guides/painter/world_painter.dart';
import 'package:material_ui/material_ui.dart';

class WorldLayerPaint extends StatelessWidget {
  final World world;
  final GroundLayer layer;
  final bool auto;
  final Set<Node>? resources;
  final List<Node>? path;
  final List<Node>? path2;
  final Map<Node, int> resourceOwners;
  final void Function(GroundLayer layer, int x, int y)? onCellTap;
  final bool showLabels;
  final Map<String, StructureLabelGetter> structureLabels;
  final Map<String, LayerStructureLabelGetter> layerStructureLabels;

  /// 路线样式；为 null 时使用 [WorldPainter] 的默认样式
  final PathStyle? pathStyle;

  /// 路线揭示进度（0–1）；1 表示完整显示
  final double pathReveal;

  /// 流光相位；为 null 时不绘制流光
  final double? pathFlowPhase;

  const WorldLayerPaint({
    super.key,
    required this.world,
    required this.layer,
    required this.auto,
    this.resources,
    this.path,
    this.path2,
    this.resourceOwners = const <Node, int>{},
    this.onCellTap,
    this.showLabels = true,
    this.structureLabels = const <String, StructureLabelGetter>{},
    this.layerStructureLabels = const <String, LayerStructureLabelGetter>{},
    this.pathStyle,
    this.pathReveal = 1.0,
    this.pathFlowPhase,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      child: Center(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final painter = auto ? WorldPainter.auto(world: world, layer: layer) : WorldPainter(world: world, layer: layer);
            painter.path = path ?? <Node>[];
            painter.path2 = path2 ?? <Node>[];
            painter.resources = resources ?? <Node>{};
            painter.resourceOwners = resourceOwners;
            final style = pathStyle;
            if (style != null) painter.pathStyle = style;
            painter.pathReveal = pathReveal;
            painter.pathFlowPhase = pathFlowPhase;
            final labels = structureLabels;
            final layerLabels = layerStructureLabels;
            if (showLabels && labels.isNotEmpty) {
              painter.labelOf = (typeName) => structureLabel(context, labels, typeName, layerLabels: layerLabels, layer: layer);
            }
            final cellSize = min(constraints.maxWidth / painter.width, constraints.maxHeight / painter.height);
            final paintSize = Size(painter.width * cellSize, painter.height * cellSize);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: onCellTap == null ? null : (details) {
                final local = details.localPosition;
                final x = painter.minX + (local.dx / cellSize).floor();
                final y = painter.maxY - (local.dy / cellSize).floor();
                if (x < world.minX || world.maxX < x || y < world.minY || world.maxY < y) {
                  return;
                }
                onCellTap!(layer, x, y);
              },
              child: SizedBox.fromSize(
                size: paintSize,
                child: CustomPaint(
                  size: paintSize,
                  painter: painter,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
