import 'dart:typed_data';

import 'package:fast_xlsx/fast_xlsx.dart';
import 'package:test/test.dart';

void main() {
  test('in-memory bytes preserve text identifiers and typed values', () async {
    final writer = FastXlsxWriter.inMemory(sheetName: 'Modèle');
    writer.addRow(const [
      XlsxCell.text('0012345678901'),
      XlsxCell.text('Équipement'),
      XlsxCell.integer(0),
      XlsxCell.doubleValue(12.5),
      XlsxCell.boolean(false),
      XlsxCell.blank(),
      XlsxCell.text('終'),
    ]);
    final bytes = writer.finishBytes();
    expect(bytes, isA<Uint8List>());
    writer.close();
    writer.close();
    final reader = await FastXlsxReader.open(Stream.value(bytes));
    expect(reader.sheetName, 'Modèle');
    expect(await reader.rows().toList(), const [
      XlsxRow(
        rowIndex: 0,
        cells: [
          XlsxCell.text('0012345678901'),
          XlsxCell.text('Équipement'),
          XlsxCell.integer(0),
          XlsxCell.doubleValue(12.5),
          XlsxCell.boolean(false),
          XlsxCell.blank(),
          XlsxCell.text('終'),
        ],
      ),
    ]);
    expect(() => writer.finishBytes(), throwsStateError);
    expect(() => writer.finish(), throwsStateError);
    expect(() => writer.addRow(const []), throwsStateError);
  });

  test('in-memory output also supports small stream chunks', () async {
    final writer = FastXlsxWriter.inMemory(sheetName: 'Stream');
    writer.addRow(const [XlsxCell.text('00123'), XlsxCell.boolean(true)]);
    final chunks = await writer.finish(chunkSize: 7).toList();
    expect(
      chunks.every((chunk) => chunk.isNotEmpty && chunk.length <= 7),
      isTrue,
    );
    final reader = await FastXlsxReader.open(Stream.fromIterable(chunks));
    expect(await reader.rows().toList(), const [
      XlsxRow(
        rowIndex: 0,
        cells: [XlsxCell.text('00123'), XlsxCell.boolean(true)],
      ),
    ]);
    expect(() => writer.finishBytes(), throwsStateError);
  });

  test('finishBytes requires an explicitly in-memory writer', () async {
    final writer = FastXlsxWriter(sheetName: 'Disk');
    try {
      expect(() => writer.finishBytes(), throwsStateError);
      writer.addRow(const [XlsxCell.text('still usable')]);
      await writer.finish().drain<void>();
    } finally {
      writer.close();
    }
  });

  test('in-memory writer validates worksheet names', () {
    expect(
      () => FastXlsxWriter.inMemory(sheetName: 'invalid/name'),
      throwsA(isA<FastXlsxException>()),
    );
  });

  test('closing an unfinished memory writer prevents further use', () {
    final writer = FastXlsxWriter.inMemory(sheetName: 'Discard');
    writer.close();
    writer.close();
    expect(() => writer.finishBytes(), throwsStateError);
    expect(() => writer.addRow(const []), throwsStateError);
  });

  test('in-memory output can be cancelled after its first chunk', () async {
    final writer = FastXlsxWriter.inMemory(sheetName: 'Cancel');
    writer.addRow(const [XlsxCell.text('value')]);
    await writer.finish(chunkSize: 1).take(1).drain<void>();
    writer.close();
    expect(() => writer.finishBytes(), throwsStateError);
  });

  test('empty in-memory workbooks remain valid XLSX files', () async {
    final writer = FastXlsxWriter.inMemory(sheetName: 'Empty');
    final reader = await FastXlsxReader.open(
      Stream.value(writer.finishBytes()),
    );
    expect(reader.sheetName, 'Empty');
    expect(await reader.rows().toList(), isEmpty);
  });
}
