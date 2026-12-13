import 'dart:math';

import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/pages/editors/editor_store.dart';

class StructuresEditorRegistry {
  final EditorStore store;
  Map<String, Structure> structures = <String, Structure>{};
  Map<String, (int, int)> canvas = <String, (int, int)>{};
  List<String> names = <String>[];

  StructuresEditorRegistry(this.store);

  void read(void Function(void Function()) setState) {
    final structures = deserializeStructures(store.structuresData);
    final names = structures.keys.toList();
    names.sort();
    final canvas = structures.map((name, structure) {
      return MapEntry(name, structure.cells.isEmpty ? (defaultCanvasWidth, defaultCanvasHeight) : (
        structure.cells.keys.map((p) => p.x).reduce(max) + 1,
        structure.cells.keys.map((p) => p.y).reduce(max) + 1,
      ));
    });
    setState(() {
      this.structures = structures;
      this.names = names;
      this.canvas = canvas;
    });
  }

  void write() {
    final content = serializeStructures(structures);
    store.structuresData = content;
  }

  int? addStructure(String name, void Function(void Function()) setState) {
    if (structures.containsKey(name)) return null;
    final newNames = names.toList();
    newNames.add(name);
    newNames.sort();
    final index = newNames.indexOf(name);
    final structure = Structure(
      name: name,
      isCorridor: false,
      isNoDirection: false,
      cells: <Position, CellInfo>{},
      outline: null,
    );
    setState(() {
      names = newNames;
      structures[name] = structure;
      canvas[name] = (defaultCanvasWidth, defaultCanvasHeight);
    });
    return index;
  }

  int? renameStructure(int index, String newName, void Function(void Function()) setState) {
    if (structures.containsKey(newName)) return null;
    final name = names[index];
    final newNames = names.toList();
    newNames[index] = newName;
    newNames.sort();
    final newIndex = newNames.indexOf(newName);
    setState(() {
      names = newNames;
      final structure = structures.remove(name)!;
      final newStructure = structure.copyWith(name: newName);
      structures[newName] = newStructure;
      final canva = canvas[name]!;
      canvas[newName] = canva;
    });
    return newIndex;
  }

  void removeStructure(int index, void Function(void Function()) setState) {
    setState(() {
      final name = names.removeAt(index);
      structures.remove(name);
      canvas.remove(name);
    });
  }

  void modifyCanvas(int index, (int, int) Function(int, int) modifier, void Function(void Function()) setState) {
    final name = names[index];
    final (width, height) = canvas[name]!;
    final (newWidth, newHeight) = modifier(width, height);
    setState(() => canvas[name] = (newWidth, newHeight));
  }
}
