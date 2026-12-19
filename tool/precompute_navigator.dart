import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:idv_map_guides/core/data.dart';
import 'package:idv_map_guides/core/serde.dart';
import 'package:idv_map_guides/core/world.dart';
import 'package:idv_map_guides/core_data/classification.dart';
import 'package:idv_map_guides/core_data/modules.dart';
import 'package:idv_map_guides/core_navigator/navigator.dart';
import 'package:idv_map_guides/core_navigator/serde.dart';
import 'package:idv_map_guides/core_navigator/setting.dart';

Future<Uint8List> readAsset(Directory root, WorldType type, WorldDifficulty difficulty, String name) async {
  final path = '${root.path}/assets/maps/${type.assets}/${difficulty.assets}/$name';
  final file = File(path);
  if (!await file.exists()) throw StateError('Missing: $path');
  return Uint8List.fromList(await file.readAsBytes());
}

String precomputedAssetPath(Directory root, WorldType type, WorldDifficulty difficulty, String name) {
  return '${root.path}/assets/navigator/${type.assets}/${difficulty.assets}/$name.precomputed';
}

Future<void> writeAsset(Directory root, WorldType type, WorldDifficulty difficulty, String name, Uint8List data) async {
  final file = File(precomputedAssetPath(root, type, difficulty, name));
  await file.parent.create(recursive: true);
  await file.writeAsBytes(data);
}

String computeWorldHash(Uint8List structuresBytes, Uint8List worldBytes) {
  final structuresHash = sha256.convert(structuresBytes).toString();
  final worldHash = sha256.convert(worldBytes).toString();
  return 'v3/$structuresHash/$worldHash';
}

Future<bool> isWorldUpToDate(
  Directory root,
  WorldType type,
  WorldDifficulty difficulty,
  String name,
  String expectedHash,
  WorldCodec codec,
) async {
  final file = File(precomputedAssetPath(root, type, difficulty, name));
  if (!await file.exists()) return false;
  try {
    final content = await file.readAsBytes();
    final (storedHash, _) = deserializePrecomputedNavigatePath(content, codec);
    return storedHash == expectedHash;
  } catch (_) {
    return false;
  }
}

List<NavigateArguments> generatePreloadArguments(UnionNavigateArguments arguments) {
  final info = arguments.provider.navigateInfos(arguments.world);
  final startEntranceOptions = arguments.provider.validEntrances;
  final resourceScopeOptions = const <ResourceScope>[ResourceScope.guaranteed, ResourceScope.all];
  final useExitsOptions = const <bool>[true, false];
  final useKeyResourceOptions = info.keyResource == null ? const <bool>[true] : const <bool>[true, false];
  final allowEntranceTravelOptions = info.entranceLinks.isEmpty ? const <bool>[true] : const <bool>[true, false];
  final args = <NavigateArguments>[];
  for (final startEntrance in startEntranceOptions) {
    for (final resourceScope in resourceScopeOptions) {
      for (final useExits in useExitsOptions) {
        for (final useKeyResource in useKeyResourceOptions) {
          for (final allowEntranceTravel in allowEntranceTravelOptions) {
            args.add(arguments.oneArgument(
              NavigateSettings(
                startEntrance: startEntrance,
                resourceScope: resourceScope,
                useExits: useExits,
                useKeyResource: useKeyResource,
                allowEntranceTravel: allowEntranceTravel,
              ),
            ));
          }
        }
      }
    }
  }
  return args;
}

Future<void> main(List<String> args) async {
  final force = args.contains('--force') || args.contains('-f');
  final root = Directory.current;
  stdout.writeln('[precompute] 开始预计算导航');
  for (final type in WorldType.values) {
    for (final difficulty in WorldDifficulty.values) {
      final provider = worldsProviderFor(type, difficulty);
      if (provider == null) {
        stdout.writeln('[precompute] 跳过 ${type.name}/${difficulty.name}');
        continue;
      }
      final codec = provider.codec;
      final total = provider.allWorlds.length;
      int current = 0;
      stdout.writeln('[precompute] 处理 ${type.name}/${difficulty.name}，共 $total 个世界');
      final structuresBytes = await readAsset(root, type, difficulty, 'structures.data');
      final structures = deserializeStructures(structuresBytes);
      for (final world in provider.allWorlds) {
        current++;
        final worldBytes = await readAsset(root, type, difficulty, provider.worldAssets(world));
        final worldHash = computeWorldHash(structuresBytes, worldBytes);
        if (!force && await isWorldUpToDate(root, type, difficulty, provider.precomputedNavigateAssets(world), worldHash, codec)) {
          stdout.writeln('[precompute] ($current/$total) ${type.name}/${difficulty.name}/$world 缓存有效，跳过');
          continue;
        }
        stdout.writeln('[precompute] ($current/$total) ${type.name}/${difficulty.name}/$world 开始计算');
        final worldInstance = constructWorld(structures, deserializeWorld(worldBytes, codec));
        final arguments = UnionNavigateArguments(provider: provider, world: worldInstance, defaultEntrance: provider.validEntrances.first);
        final navigateArgs = generatePreloadArguments(arguments);
        final paths = <NavigateArguments, List<Node>>{};
        for (int i = 0; i < navigateArgs.length; i++) {
          final arg = navigateArgs[i];
          stdout.writeln('[precompute] (${i + 1}/${navigateArgs.length}) ${arg.resources.length} 个资源点，计算中...');
          paths[arg] = navigate(worldInstance, arg);
        }
        final data = serializePrecomputedNavigatePath(worldHash, paths, codec);
        await writeAsset(root, type, difficulty, provider.precomputedNavigateAssets(world), data);
        stdout.writeln('[precompute] 已写入 ${type.name}/${difficulty.name}/$world (${paths.length} 条导航)');
      }
    }
  }
}
