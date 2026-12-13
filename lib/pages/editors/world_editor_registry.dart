import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/errors.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/pages/editors/editor_store.dart';

class WorldEditorRegistry {
  final EditorStore store;
  Map<String, Structure> structures = {};
  late WorldFile worldFile;
  late World world;
  WorldErrors globalErrors = WorldErrors(errors: <WorldError>[]);
  Map<int, WorldErrors> errorsByInstanceIndex = {};
  Map<int, int> instanceIndexToStructureId = {};

  WorldEditorRegistry(this.store) {
    worldFile = emptyWorldFile(store.codec);
    world = emptyWorld(store.codec);
  }

  void read(void Function(void Function()) setState) {
    final structures = deserializeStructures(store.structuresData);
    final worldFile = deserializeWorld(store.worldData, store.codec);
    setState(() {
      this.structures = structures;
      this.worldFile = worldFile;
    });
  }

  void write() {
    final content = serializeWorld(worldFile, store.codec);
    store.worldData = content;
  }

  void buildWorld(void Function(void Function()) setState) {
    final world = World(
      layers: worldFile.layers,
      minX: worldFile.minX,
      maxX: worldFile.maxX,
      minY: worldFile.minY,
      maxY: worldFile.maxY,
    );
    final globalErrors = WorldErrors(errors: <WorldError>[]);
    final errorsByInstanceIndex = <int, WorldErrors>{};
    final instanceIndexToStructureId = <int, int>{};
    if (worldFile.instances.isEmpty) {
      globalErrors.push(WorldError.emptyMap());
    }
    for (int i = 0; i < worldFile.instances.length; i++) {
      final instance = worldFile.instances[i];
      try {
        final structured = resolvePlacedStructure(instance, structures);
        final structureId = world.placeStructure(structured);
        instanceIndexToStructureId[i] = structureId;
      } on WorldErrors catch (e) {
        errorsByInstanceIndex[i] = e;
      } on WorldError catch (e) {
        errorsByInstanceIndex[i] = WorldErrors(errors: [e]);
      }
    }
    for (final entry in worldFile.entrances.entries) {
      world.placeEntrance(entry.key, entry.value);
    }
    try {
      world.validate();
    } on WorldErrors catch (e) {
      globalErrors.merge(e);
    }
    setState(() {
      this.world = world;
      this.globalErrors = globalErrors;
      this.errorsByInstanceIndex = errorsByInstanceIndex;
      this.instanceIndexToStructureId = instanceIndexToStructureId;
    });
  }

  bool get hasErrors => !globalErrors.isEmpty || errorsByInstanceIndex.isNotEmpty;

  int addInstance(GroundLayer layer, void Function(void Function()) setState) {
    final index = worldFile.instances.length;
    final instance = StructureInstance(
      typeName: corridorTypeName,
      layer: layer,
      originX: 0,
      originY: 0,
    );
    setState(() => worldFile.instances.add(instance));
    return index;
  }

  void removeInstance(int index, void Function(void Function()) setState) {
    setState(() => worldFile.instances.removeAt(index));
  }

  int duplicateInstance(int index, void Function(void Function()) setState) {
    final origin = worldFile.instances[index];
    final copy = origin.copyWith();
    final newIndex = worldFile.instances.length;
    setState(() => worldFile.instances.add(copy));
    return newIndex;
  }
}
