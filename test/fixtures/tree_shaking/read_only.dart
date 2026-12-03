import 'dart:io';

import 'package:fast_xlsx/fast_xlsx.dart';

Future<void> main(List<String> args) async {
  final reader = await FastXlsxReader.open(File(args.single).openRead());
  final rows = await reader.rows().toList();
  if (rows.length != 1 || rows.single.cells.single.value != 42) {
    throw StateError('Read-only XLSX round trip failed: $rows');
  }
}
