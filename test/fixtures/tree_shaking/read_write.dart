import 'dart:io';

import 'package:fast_xlsx/fast_xlsx.dart';

Future<void> main(List<String> args) async {
  final writer = FastXlsxWriter.inMemory(sheetName: 'Probe');
  writer.addRow([const XlsxCell.integer(42)]);
  final bytes = writer.finishBytes();
  await File(args.single).writeAsBytes(bytes);
  final reader = await FastXlsxReader.open(Stream.value(bytes));
  final rows = await reader.rows().toList();
  if (rows.length != 1 || rows.single.cells.single.value != 42) {
    throw StateError('Combined XLSX round trip failed: $rows');
  }
}
