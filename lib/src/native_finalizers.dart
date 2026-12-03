library;

import 'dart:ffi' as ffi;

import 'package:meta/meta.dart';

import 'fast_xlsx_bindings.g.dart' as native;

typedef UploadCloseNative = ffi.Void Function(
  ffi.Pointer<native.FxUploadHandle>,
);
typedef ReaderCloseNative = ffi.Void Function(
  ffi.Pointer<native.FxReaderHandle>,
);
typedef WriterCloseNative = ffi.Void Function(
  ffi.Pointer<native.FxWriterHandle>,
);
typedef OutputCloseNative = ffi.Void Function(
  ffi.Pointer<native.FxOutputHandle>,
);

const _assetId = 'package:fast_xlsx/src/fast_xlsx_bindings.g.dart';

// Native.addressOf is a compiler intrinsic, so it does not record a normal
// tear-off of the annotated external function. Record the enclosing function
// instead, keeping callbacks even when no explicit close call is reachable.
@RecordUse()
ffi.Pointer<ffi.NativeFunction<UploadCloseNative>> uploadCloseAddress() {
  _checkNativeMetadata(
    const ffi.Native<UploadCloseNative>(
      symbol: 'fx_upload_close',
      assetId: _assetId,
    ),
  );
  return ffi.Native.addressOf(native.fx_upload_close);
}

// In Dart 3.14, address-only AOT consumers can lose the fields of Native
// constants during tree shaking. Keep these fields live with a non-inlined
// validation, otherwise the intrinsic may resolve a null asset or symbol.
// The address-only AOT fixture covers this independently of ordinary calls.
@pragma('vm:never-inline')
void _checkNativeMetadata(ffi.Native annotation) {
  if (annotation.assetId != _assetId || annotation.symbol == null) {
    throw StateError('Missing native finalizer metadata.');
  }
}

@RecordUse()
ffi.Pointer<ffi.NativeFunction<ReaderCloseNative>> readerCloseAddress() {
  _checkNativeMetadata(
    const ffi.Native<ReaderCloseNative>(
      symbol: 'fx_reader_close',
      assetId: _assetId,
    ),
  );
  return ffi.Native.addressOf(native.fx_reader_close);
}

@RecordUse()
ffi.Pointer<ffi.NativeFunction<WriterCloseNative>> writerCloseAddress() {
  _checkNativeMetadata(
    const ffi.Native<WriterCloseNative>(
      symbol: 'fx_writer_close',
      assetId: _assetId,
    ),
  );
  return ffi.Native.addressOf(native.fx_writer_close);
}

@RecordUse()
ffi.Pointer<ffi.NativeFunction<OutputCloseNative>> outputCloseAddress() {
  _checkNativeMetadata(
    const ffi.Native<OutputCloseNative>(
      symbol: 'fx_output_close',
      assetId: _assetId,
    ),
  );
  return ffi.Native.addressOf(native.fx_output_close);
}
