import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:idv_map_guides/core_data/classification.dart';

part 'feature.freezed.dart';

@freezed
abstract class B1EntranceFeature with _$B1EntranceFeature implements EntranceFeature {
  const B1EntranceFeature._();
  const factory B1EntranceFeature({
    required int cells,
  }) = _B1EntranceFeature;

  @override
  int compareTo(EntranceFeature other) {
    if (other is B1EntranceFeature) return cells.compareTo(other.cells);
    return 0;
  }
}
