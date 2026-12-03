## Unreleased

- Add a `record_use` link hook that removes unused Rust code from AOT consumers
  and omits the native asset when no native functions are used.
  In macOS ARM64 AOT builds, the bundled native library shrank from 2.56 MB
  with tree shaking disabled to 1.03 MB for read-only use (60% smaller),
  2.03 MB for write-only use (21% smaller), and 2.55 MB when using both
  reading and writing (0.35% smaller).
- Generate usage annotations and symbol mappings with ffigen, including
  address-only references used by native finalizers.
- Build and publish static archives alongside the six dynamic libraries, with
  complete-matrix hash validation and AOT consumer checks in CI.
- Preserve dynamic-only releases and add a `tree_shake: false` opt-out for
  consumers without a native C linker. Prebuilt function-level tree shaking
  requires a new archive-bearing release and updated SHA-256 pins.
- Require Dart 3.14.0.

## 0.2.0

- Add `FastXlsxWriter.inMemory` and `finishBytes()` for XLSX generation without
  temporary files. In-memory writers also support chunked output and path saves.
- Copy completed bytes into an owned Dart `Uint8List` and release the native
  buffer before returning.
- Update `rust_xlsxwriter` to 0.100.0, which avoids temporary-file creation for
  standard worksheets even when the constant-memory feature is enabled.
- Use native assets `fast-xlsx-assets-v1.1.1`, including the in-memory writer
  symbols, with SHA-256 verification for all six supported targets.
- Update the FFI binding generator to `ffigen 23.0.0` for fresh CI installs.

## 0.1.0

- Initial release of the Rust-backed XLSX reader and writer for Dart backends.
- Import XLSX files from byte streams or filesystem paths, with streaming and
  buffered read modes.
- Export single-worksheet XLSX files to byte streams or filesystem paths.
- Support typed cell values and automatic downloads of prebuilt native libraries
  for Linux, macOS, and Windows on arm64 and x64.
- Read the first worksheet only; styling, formulas, merged cells, and CSV are
  outside this release's scope.
