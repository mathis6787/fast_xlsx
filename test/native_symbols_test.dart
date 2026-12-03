import 'dart:io';

import 'package:fast_xlsx/src/hook/native_symbols.dart';
import 'package:fast_xlsx/src/hook/record_use_mapping.g.dart';
import 'package:record_use/record_use.dart';
import 'package:test/test.dart';

void main() {
  Recordings usages(List<Method> methods) => Recordings(
    calls: {
      for (final method in methods)
        method: [const CallTearoff(loadingUnit: LoadingUnit('main'))],
    },
    instances: {},
  );
  const bindings = Library(bindingsUri);

  test('missing usage data differs from an unused native library', () {
    expect(nativeSymbolsToKeep(null), isNull);
    expect(nativeSymbolsToKeep(usages([])), isEmpty);
  });

  test('maps wrapped functions and address-only finalizer references', () {
    expect(
      nativeSymbolsToKeep(
        usages([
          const Method('_fx_writer_open', bindings),
          const Method('fx_writer_close', bindings),
          const Method('fx_upload_close', bindings),
        ]),
      ),
      {'fx_writer_open', 'fx_writer_close', 'fx_upload_close'},
    );
  });

  test('ignores annotations in other libraries even with matching names', () {
    expect(
      nativeSymbolsToKeep(
        usages([
          const Method(
            'fx_writer_close',
            Library('package:other/bindings.dart'),
          ),
        ]),
      ),
      isEmpty,
    );
  });

  test('rejects a stale mapping instead of discarding a needed function', () {
    expect(
      () => nativeSymbolsToKeep(
        usages([const Method('new_native_api', bindings)]),
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('Regenerate the FFI bindings'),
        ),
      ),
    );
  });

  test('address functions retain callbacks without explicit native calls', () {
    const finalizers = Library(finalizersUri);
    expect(
      nativeSymbolsToKeep(
        usages([
          const Method('uploadCloseAddress', finalizers),
          const Method('readerCloseAddress', finalizers),
          const Method('writerCloseAddress', finalizers),
          const Method('outputCloseAddress', finalizers),
        ]),
      ),
      {
        'fx_upload_close',
        'fx_reader_close',
        'fx_writer_close',
        'fx_output_close',
      },
    );
    expect(
      recordUseMapping.values.toSet(),
      containsAll(finalizerSymbolMapping.values),
    );
  });

  test('the generated mapping covers the complete C API', () {
    final source = File('src/fast_xlsx.h');
    final names = RegExp(r'\b(fx_[a-z_]+)\s*\(')
        .allMatches(source.readAsStringSync())
        .map((match) => match.group(1)!)
        .toSet();
    expect(names, isNotEmpty);
    expect(recordUseMapping.values.toSet(), names);
  });
}
