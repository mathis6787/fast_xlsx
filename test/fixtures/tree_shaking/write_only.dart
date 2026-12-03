import 'dart:io';

import 'package:fast_xlsx/fast_xlsx.dart';

Future<void> main(List<String> args) async {
  final memory = args.contains('--memory');
  final writer = memory
      ? FastXlsxWriter.inMemory(sheetName: 'Probe')
      : FastXlsxWriter(sheetName: 'Probe');
  try {
    writer.addRow([const XlsxCell.integer(42)]);
    if (memory) {
      await File(args.first).writeAsBytes(writer.finishBytes());
    } else {
      await writer.writeToPath(args.first);
    }
  } finally {
    writer.close();
  }
}
