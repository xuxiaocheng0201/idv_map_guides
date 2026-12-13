import 'package:idv_map_guides/core/data.dart';

extension NodeIdentify on Node {
  String get identify => '${layer.index}.$x.$y';
}
