import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:fast_xlsx/src/hook/download_asset.dart';
import 'package:fast_xlsx/src/hook/hashes.dart';
import 'package:fast_xlsx/src/hook/local_build.dart';
import 'package:fast_xlsx/src/hook/targets.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) {
      return;
    }

    final localBuild =
        (input.userDefines['local_build'] as bool? ?? false) ||
        _environmentFlagEnabled('FAST_XLSX_LOCAL_BUILD');
    final treeShake = input.userDefines['tree_shake'] as bool? ?? true;
    final CodeConfig codeConfig;

    try {
      codeConfig = input.config.code;
    } catch (_) {
      return;
    }

    if (localBuild) {
      try {
        await runLocalBuild(input, output, treeShake: treeShake);
      } on ProcessException catch (error) {
        stderr.writeln(error.message);
        rethrow;
      }
      return;
    }

    if (assetHashes.isEmpty) {
      try {
        await runLocalBuild(input, output, treeShake: treeShake);
      } on ProcessException catch (error) {
        stderr.writeln(error.message);
        rethrow;
      }
      return;
    }

    final targetOS = codeConfig.targetOS;
    final targetArchitecture = codeConfig.targetArchitecture;
    // Keep older, dynamic-only releases usable until static archives have been
    // published and pinned for all six targets. Never require Rust implicitly.
    final archiveName = createAssetFileName(
      targetOS,
      targetArchitecture,
      kind: NativeAssetKind.staticLibrary,
    );
    final kind =
        treeShake &&
            input.config.linkingEnabled &&
            assetHashes.containsKey(archiveName)
        ? NativeAssetKind.staticLibrary
        : NativeAssetKind.dynamicLibrary;
    final outputDirectory = Directory.fromUri(input.outputDirectory);
    final file = await downloadAsset(
      targetOS: targetOS,
      targetArchitecture: targetArchitecture,
      outputDirectory: outputDirectory,
      kind: kind,
    );

    await verifyAssetHash(
      file,
      targetOS: targetOS,
      targetArchitecture: targetArchitecture,
      kind: kind,
    );

    output.assets.code.add(
      CodeAsset(
        package: input.packageName,
        name: 'src/fast_xlsx_bindings.g.dart',
        linkMode: kind == NativeAssetKind.staticLibrary
            ? StaticLinking()
            : DynamicLoadingBundled(),
        file: file.uri,
      ),
      routing: treeShake && input.config.linkingEnabled
          ? ToLinkHook(input.packageName)
          : const ToAppBundle(),
    );
  });
}

bool _environmentFlagEnabled(String name) {
  final value = Platform.environment[name]?.toLowerCase();
  return value == '1' || value == 'true' || value == 'yes';
}

Future<void> verifyAssetHash(
  File asset, {
  required OS targetOS,
  required Architecture targetArchitecture,
  NativeAssetKind kind = NativeAssetKind.dynamicLibrary,
}) async {
  final assetFileName = createAssetFileName(
    targetOS,
    targetArchitecture,
    kind: kind,
  );
  final expectedHash = assetHashes[assetFileName];
  if (expectedHash == null) {
    throw StateError(
      'Missing pinned hash for $assetFileName. '
      'Run `dart run tool/generate_asset_hashes.dart` after publishing assets.',
    );
  }

  final actualHash = await hashAsset(asset);
  if (actualHash != expectedHash) {
    throw StateError(
      'Asset hash mismatch for $assetFileName: $actualHash != $expectedHash',
    );
  }
}
