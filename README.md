# fast_xlsx

Read and write large XLSX files row by row from Dart using Rust.
Currently, imports read only the first worksheet, and exports create one
worksheet per workbook.

## Install

```sh
dart pub add fast_xlsx
```

Requires Dart 3.14 or later (before 4.0) on Linux, macOS, or Windows (arm64 or
x64). By default, builds fetch the prebuilt native library from GitHub
Releases when needed. XLSX operations run offline.

## Write and read a workbook

```dart
import 'package:fast_xlsx/fast_xlsx.dart';

Future<void> main() async {
  const path = 'inventory.xlsx';
  final writer = FastXlsxWriter(sheetName: 'Inventory');
  try {
    writer.addRow([const XlsxCell.text('Orange'), const XlsxCell.integer(42)]);
    await writer.writeToPath(path);
  } finally {
    writer.close();
  }

  final reader = await FastXlsxReader.openPath(path);
  await for (final row in reader.rows()) {
    print(row.cells);
  }
}
```

Choose a new output path in an existing directory. Each reader supports one
pass through `rows()`. The stream closes the reader on completion, error, or
cancellation. If you skip iteration, call `reader.close()`.

## Cell values

Read `cell.type` before using a typed getter such as `asInt` or `asDouble`.
A getter for an incompatible type throws `TypeError`. Dates and worksheet
errors have string values on import and are written as plain text on export.

`row.rowIndex` is the original zero-based worksheet index. The reader skips
entirely blank rows and trims trailing blank cells, so row lengths can vary.

## Streams and in-memory exports

- `FastXlsxReader.open(stream)` stages the complete input on temporary disk
  before yielding rows. Use `openPath()` or `openFile()` for existing files.
- The reader parses rows on demand by default. Set
  `readMode: FastXlsxReadMode.buffered` to load all rows into memory on open.
- The default writer uses temporary disk. `finish()` streams the completed
  workbook in chunks. Consume the output stream once and await completion or
  cancellation to release its resources.
- For small workbooks, use `FastXlsxWriter.inMemory()` and `finishBytes()` to
  return a `Uint8List` without temporary files.

Native parsing and writing run synchronously on the isolate that calls the
package. To keep your main isolate responsive during a large import or export,
use `Isolate.run()` from `dart:isolate`. Open and use the reader or writer
inside the callback.

## More

- [File and stream example](example/fast_xlsx_example.dart)
- [Benchmark methodology and results](https://github.com/mathis6787/fast_xlsx/blob/main/benchmark/README.md)

## Contributing

Bug reports, feature ideas, and pull requests are welcome.
See the [contributing guide](CONTRIBUTING.md) to get started.
