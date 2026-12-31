import 'package:flutter/widgets.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core_data/structure_labels.dart';
import 'package:idv_map_guides/generated/l10n.dart';

typedef StructureLabelGetter = String Function(S s);
typedef LayerStructureLabelGetter = String? Function(S s, GroundLayer layer);

String? structureLabel(
  BuildContext context,
  Map<String, StructureLabelGetter> labels,
  String typeName, {
  Map<String, LayerStructureLabelGetter> layerLabels = const {},
  GroundLayer? layer,
}) {
  final baseName = baseStructureTypeName(typeName);
  if (layer != null) {
    final layerGetter = layerLabels[baseName];
    if (layerGetter != null) {
      final layerLabel = layerGetter(S.of(context), layer);
      if (layerLabel != null) return layerLabel;
    }
  }
  final getter = labels[baseName];
  if (getter == null) return null;
  return getter(S.of(context));
}
