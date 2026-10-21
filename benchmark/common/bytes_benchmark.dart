import 'dart:io';
import 'dart:typed_data';

import 'peak_monitor.dart';

typedef BytesBenchmarkIteration = ({
  Uint8List bytes,
  int checksum,
  int createUs,
  int outputUs,
  int totalUs,
});

Future<Map<String, Object>> measureBytesBenchmark({
  required int rows,
  required int columns,
  required int iterations,
  required String output,
  required Future<BytesBenchmarkIteration> Function() generate,
}) async {
  if (iterations < 1) {
    throw ArgumentError.value(iterations, 'iterations', 'Must be positive');
  }
  Uint8List? lastBytes;
  final result = await PeakMonitor.measure(() async {
    var createUs = 0;
    var outputUs = 0;
    var totalUs = 0;
    int? checksum;
    final batchTimer = Stopwatch()..start();
    for (var iteration = 0; iteration < iterations; iteration++) {
      lastBytes = null;
      final measured = await generate();
      if (checksum != null && checksum != measured.checksum) {
        throw StateError('Byte benchmark checksum changed between iterations');
      }
      checksum = measured.checksum;
      createUs += measured.createUs;
      outputUs += measured.outputUs;
      totalUs += measured.totalUs;
      lastBytes = measured.bytes;
    }
    batchTimer.stop();
    return {
      'create_us': createUs / iterations,
      'output_us': outputUs / iterations,
      'total_us': totalUs / iterations,
      'rows': rows,
      'cells': rows * columns,
      'checksum': checksum!,
      'file_bytes': lastBytes!.length,
      'iterations': iterations,
      'batch_total_us': batchTimer.elapsedMicroseconds,
    };
  });
  // This file is only for cross-reader validation, outside all measurements.
  await File(output).writeAsBytes(lastBytes!, flush: true);
  return result;
}
