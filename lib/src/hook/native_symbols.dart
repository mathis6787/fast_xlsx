import 'package:record_use/record_use.dart';

import 'record_use_mapping.g.dart';

const bindingsAssetName = 'src/fast_xlsx_bindings.g.dart';
const bindingsUri = 'package:fast_xlsx/$bindingsAssetName';
const finalizersUri = 'package:fast_xlsx/src/native_finalizers.dart';
const finalizerSymbolMapping = {
  'uploadCloseAddress': 'fx_upload_close',
  'readerCloseAddress': 'fx_reader_close',
  'writerCloseAddress': 'fx_writer_close',
  'outputCloseAddress': 'fx_output_close',
};

/// Native API symbols retained by the application, or null without usage data.
///
/// Calls and tear-offs are recorded. Annotated address functions also retain
/// callbacks used by NativeFinalizer. Restrict matching to our libraries so
/// unrelated RecordUse annotations cannot accidentally keep or drop symbols.
Set<String>? nativeSymbolsToKeep(Recordings? uses) {
  if (uses == null) return null;
  final symbols = <String>{};
  for (final method in uses.calls.keys) {
    final mapping = switch (method.library.uri) {
      bindingsUri => recordUseMapping,
      finalizersUri => finalizerSymbolMapping,
      _ => null,
    };
    if (mapping == null) continue;
    final symbol = mapping[method.name];
    if (symbol == null) {
      throw StateError(
        'No native symbol mapping for ${method.name}. '
        'Regenerate the FFI bindings and record-use mapping together.',
      );
    }
    symbols.add(symbol);
  }
  return symbols;
}
