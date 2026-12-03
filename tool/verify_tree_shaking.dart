import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:fast_xlsx/src/hook/hashes.dart';

/// Compiles real consumers and checks both their behavior and native exports.
Future<void> main(List<String> args) async {
  final options =
      (ArgParser()
            ..addFlag(
              'downloaded',
              negatable: false,
              help: 'Use pinned release archives instead of compiling Rust.',
            )
            ..addFlag(
              'offline',
              negatable: false,
              help: 'Resolve Dart packages offline.',
            ))
          .parse(args);
  if (options.flag('downloaded') &&
      !assetHashes.keys.any(
        (name) => name.endsWith('.a') || name.endsWith('.lib'),
      )) {
    throw StateError(
      'The pinned native release has no static archives. '
      'Publish and pin the twelve-file release before testing downloaded tree shaking.',
    );
  }
  final repository = Directory.fromUri(Platform.script.resolve('../'));
  final consumer = await Directory.systemTemp.createTemp('fast_xlsx_link_');
  try {
    await File.fromUri(consumer.uri.resolve('pubspec.yaml')).writeAsString('''
name: fast_xlsx_link_consumer
publish_to: none
environment:
  sdk: '>=3.14.0 <4.0.0'
dependencies:
  fast_xlsx:
    path: ${jsonEncode(repository.path)}
hooks:
  user_defines:
    fast_xlsx:
      local_build: ${!options.flag('downloaded')}
''');
    Future<void> run(String executable, List<String> arguments) async {
      stdout.writeln('> ${[executable, ...arguments].join(' ')}');
      final environment = Map<String, String>.of(Platform.environment)
        ..remove('FAST_XLSX_LOCAL_BUILD');
      final process = await Process.start(
        executable,
        arguments,
        workingDirectory: consumer.path,
        environment: environment,
        includeParentEnvironment: false,
        mode: ProcessStartMode.inheritStdio,
      );
      final code = await process.exitCode;
      if (code != 0) throw StateError('Command failed with exit code $code');
    }

    final dart = Platform.resolvedExecutable;
    await run(dart, ['pub', 'get', if (options.flag('offline')) '--offline']);
    final inspector = File.fromUri(consumer.uri.resolve('inspect.dart'));
    await inspector.writeAsString('''
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
void main(List<String> args) {
  final library = DynamicLibrary.open(args[0]);
  for (final symbol in (jsonDecode(args[1]) as List).cast<String>()) {
    if (!library.providesSymbol(symbol)) throw StateError('Missing: \$symbol');
  }
  for (final symbol in (jsonDecode(args[2]) as List).cast<String>()) {
    if (library.providesSymbol(symbol)) throw StateError('Unexpected: \$symbol');
  }
  stdout.writeln('Native exports verified.');
}
''');
    final sizes = <String, int>{};
    final xlsx = consumer.uri.resolve('probe.xlsx').toFilePath();
    for (final name in [
      'write_only',
      'read_only',
      'read_write',
      'finalizer_addresses',
      'unused',
      'unshaken',
    ]) {
      if (name == 'unshaken') {
        final pubspec = File.fromUri(consumer.uri.resolve('pubspec.yaml'));
        await pubspec.writeAsString(
          '${await pubspec.readAsString()}      tree_shake: false\n',
        );
      }
      final source = File.fromUri(consumer.uri.resolve('$name.dart'));
      await File.fromUri(
        repository.uri.resolve(
          'test/fixtures/tree_shaking/${name == 'unshaken' ? 'write_only' : name}.dart',
        ),
      ).copy(source.path);
      await run(dart, [
        'build',
        'cli',
        '--target=${source.path}',
        '--output=out/$name',
      ]);
      final bundle = Directory.fromUri(
        consumer.uri.resolve('out/$name/bundle/'),
      );
      final executable = bundle.uri
          .resolve('bin/$name${Platform.isWindows ? '.exe' : ''}')
          .toFilePath();
      if (name == 'write_only' || name == 'unshaken') {
        if (await File(xlsx).exists()) await File(xlsx).delete();
        await run(executable, [xlsx]);
        await File(xlsx).delete();
        await run(executable, [xlsx, '--memory']);
      } else {
        await run(executable, [
          if (name == 'read_only' || name == 'read_write') xlsx,
        ]);
      }
      final libraries = bundle
          .listSync(recursive: true)
          .whereType<File>()
          .where(
            (f) =>
                f.uri.pathSegments.last.contains('fast_xlsx') &&
                ['.dylib', '.so', '.dll'].any(f.path.endsWith),
          )
          .toList();
      if (name == 'unused') {
        if (libraries.isNotEmpty) {
          throw StateError('Unused native library was bundled.');
        }
        sizes[name] = 0;
        continue;
      }
      final library = libraries.single;
      sizes[name] = library.lengthSync();
      final (required, forbidden) = switch (name) {
        'write_only' => (
          [
            'fx_writer_open',
            'fx_writer_open_in_memory',
            'fx_writer_close',
            'fx_output_close',
          ],
          ['fx_reader_next_row', 'fx_begin_upload', 'fx_reader_close'],
        ),
        'read_only' => (
          [
            'fx_begin_upload',
            'fx_reader_next_row',
            'fx_reader_close',
            'fx_upload_close',
          ],
          ['fx_writer_open', 'fx_writer_close'],
        ),
        'finalizer_addresses' => (
          [
            'fx_upload_close',
            'fx_reader_close',
            'fx_writer_close',
            'fx_output_close',
          ],
          ['fx_writer_open', 'fx_reader_next_row', 'fx_begin_upload'],
        ),
        'unshaken' => (
          ['fx_writer_open', 'fx_reader_next_row', 'fx_begin_upload'],
          <String>[],
        ),
        _ => (['fx_writer_open_in_memory', 'fx_reader_next_row'], <String>[]),
      };
      await run(dart, [
        inspector.path,
        library.path,
        jsonEncode(required),
        jsonEncode(forbidden),
      ]);
    }
    if (sizes['read_only']! >= sizes['read_write']! ||
        sizes['write_only']! >= sizes['read_write']!) {
      throw StateError(
        'Single-purpose native libraries did not shrink: $sizes',
      );
    }
    stdout.writeln('Native library sizes (bytes): ${jsonEncode(sizes)}');
    stdout.writeln('All six AOT consumers passed.');
  } finally {
    await consumer.delete(recursive: true);
  }
}
