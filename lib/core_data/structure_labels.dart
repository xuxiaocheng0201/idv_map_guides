import 'package:flutter/widgets.dart';
import 'package:idv_map_guides/generated/l10n.dart';

typedef StructureLabelGetter = String Function(S s);

String baseStructureTypeName(String typeName) {
  for (final suffix in const ['_lower', '_upper']) {
    if (typeName.endsWith(suffix)) {
      return typeName.substring(0, typeName.length - suffix.length);
    }
  }
  return typeName;
}

String? structureLabel(
  BuildContext context,
  Map<String, StructureLabelGetter> labels,
  String typeName,
) {
  final getter = labels[baseStructureTypeName(typeName)];
  if (getter == null) return null;
  return getter(S.of(context));
}
