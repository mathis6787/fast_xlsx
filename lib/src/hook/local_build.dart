import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:logging/logging.dart';
import 'package:native_toolchain_rust/native_toolchain_rust.dart';

Future<void> runLocalBuild(
  BuildInput input,
  BuildOutputBuilder output, {
  bool treeShake = true,
}) async {
  final rustBuilder = RustBuilder(
    assetName: 'src/fast_xlsx_bindings.g.dart',
    cratePath: 'rust',
    extraCargoEnvironmentVariables: {
      'CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER': 'aarch64-linux-gnu-gcc',
    },
  );

  final logger = Logger.detached('RustBuilder')
    ..level = Level.INFO
    ..onRecord.listen((record) {
      final outputSink = record.level >= Level.WARNING ? stderr : stdout;
      outputSink.writeln(record.message);
      if (record.error != null) {
        outputSink.writeln(record.error);
      }
      if (record.stackTrace != null) {
        outputSink.writeln(record.stackTrace);
      }
    });

  if (!treeShake || !input.config.linkingEnabled) {
    await rustBuilder.run(input: input, output: output, logger: logger);
    return;
  }

  // Cargo produces both crate types in one build. The SDK requests a dynamic
  // asset, but the link hook needs the static archive to remove unused code.
  final rustOutput = BuildOutputBuilder();
  await rustBuilder.run(input: input, output: rustOutput, logger: logger);
  final built = rustOutput.build();
  output.dependencies.addAll(built.dependencies);
  final library = built.assets.code.single;
  final archive = File.fromUri(
    library.file!.resolve(
      input.config.code.targetOS.libraryFileName(
        'fast_xlsx_native',
        StaticLinking(),
      ),
    ),
  );
  if (!await archive.exists()) {
    throw StateError(
      'Cargo did not produce the static archive: ${archive.path}',
    );
  }
  output.assets.code.add(
    CodeAsset(
      package: input.packageName,
      name: 'src/fast_xlsx_bindings.g.dart',
      linkMode: StaticLinking(),
      file: archive.uri,
    ),
    routing: ToLinkHook(input.packageName),
  );
}
