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
