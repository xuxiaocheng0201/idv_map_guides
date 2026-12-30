import 'package:flutter/widgets.dart';
import 'package:idv_map_guides/core_data/structure_labels.dart';
import 'package:idv_map_guides/generated/l10n.dart';

typedef StructureLabelGetter = String Function(S s);

String? structureLabel(
  BuildContext context,
  Map<String, StructureLabelGetter> labels,
  String typeName,
) {
  final getter = labels[baseStructureTypeName(typeName)];
  if (getter == null) return null;
  return getter(S.of(context));
}
