import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

// The benchmark is a separate package excluded from publication.
// ignore: avoid_relative_lib_imports
import '../benchmark/runner/lib/report.dart';

void main() {
  for (final run in ['2026-09-26_191521', '2026-09-26_200119']) {
    test('historical measurements $run remain compatible', () {
      final payload = jsonDecode(
        File('benchmark/results/$run.json').readAsStringSync(),
      ) as Map<String, dynamic>;

      final report = renderReport(payload);

      // Git may check out the saved report with CRLF on Windows.
      final saved = File('benchmark/results/$run.md')
          .readAsStringSync()
          .replaceAll('\r\n', '\n');
      if (run == '2026-09-26_200119') {
        expect(report, saved);
      } else {
        // The earlier saved report predates two existing prose changes.
        // Preserve every measurement and table without restoring stale prose.
        List<String> tablesAndHeadings(String text) => text
            .split('\n')
            .where((line) => line.startsWith('|') || line.startsWith('#'))
            .toList();
        expect(tablesAndHeadings(report), tablesAndHeadings(saved));
      }
      expect(report, isNot(contains('Disk versus memory')));
    });
  }

  test('byte-output report displays per-file phases for every case and mode', () {
    final records = <Map<String, dynamic>>[];
    for (final (name, rows, cells, iterations) in [
      ('template_50', 2, 50, 100),
      ('10k_bytes', 1000, 10000, 1),
      ('1m_bytes', 100000, 1000000, 1),
    ]) {
      for (final (library, mode) in [
        ('fast_xlsx', 'write_bytes_disk'),
        ('fast_xlsx', 'write_bytes_memory'),
        ('excel_plus', 'write_bytes'),
      ]) {
        for (var trial = 0; trial < 2; trial++) {
          final total = 300 + trial * 400;
          records.add({
            'case': name,
            'library': library,
            'mode': mode,
            'rows': rows,
            'cells': cells,
            'checksum': 123,
            'file_bytes': 6000,
            'iterations': iterations,
            'batch_total_us': total * iterations,
            'create_us': 100 + trial * 200,
            'output_us': 200 + trial * 200,
            'total_us': total,
            'peak_rss_bytes': (64 + trial * 32) * 1048576,
            'peak_temp_bytes': trial * 2 * 1048576,
          });
        }
      }
    }
    final report = renderReport(_payload(memoryResults: records));

    expect(report, contains('### template_50 (2 × 25; 50 cells)'));
    expect(report, contains('### 10k_bytes (1000 × 10; 10000 cells)'));
    expect(report, contains('### 1m_bytes (100000 × 10; 1000000 cells)'));
    for (final label in [
      'Disk → bytes (`write_bytes_disk`)',
      'Memory → bytes (`write_bytes_memory`)',
      'Encode → bytes (`write_bytes`)',
    ]) {
      expect(label.allMatches(report), hasLength(3));
    }
    expect(
      report,
      contains(
        '| fast_xlsx | Memory → bytes (`write_bytes_memory`) | 100 | 2 | '
        '0.200 | 0.300 | 0.500 | 0.300–0.700 | 50.000 | 80.0 | 1.000 | 6000 |',
      ),
    );
    expect(report, contains('per-file averages within each process'));
    expect(report, contains('never divided by the iteration count'));
    expect(report, contains('native Rust allocations'));
    expect(report, contains('sampled every 10 ms'));
    expect(report, contains('Short-lived peaks may be missed'));
    expect(
      report,
      contains('zero does not prove there was no temporary disk I/O'),
    );
    expect(report, isNot(contains('## Interpretation')));
  });

  test('report takes package and native backend versions from the payload', () {
    final report = renderReport({
      ..._payload(),
      'packages': {'fast_xlsx': 'local 0.2.0', 'excel_plus': '2.27.1'},
      'native_backend': {
        'rust_xlsxwriter': '0.100.0',
        'rust_version': 'rustc example',
        'git_revision': 'abc123',
        'git_dirty': true,
      },
    });

    expect(
      report,
      contains('Packages: fast_xlsx local 0.2.0, excel_plus 2.27.1'),
    );
    expect(
      report,
      contains(
        'Native backend: rust_xlsxwriter=0.100.0, rust_version=rustc example, '
        'git_revision=abc123, git_dirty=true',
      ),
    );
    expect(report, isNot(contains('excel_plus 2.23.0')));
  });
}

Map<String, dynamic> _payload({
  List<Map<String, dynamic>> memoryResults = const [],
}) => {
  'timestamp_utc': '2026-10-21T00:00:00Z',
  'platform': 'test',
  'architecture': 'arm64',
  'cpu_count': 8,
  'dart_version': 'test',
  'repetitions': 2,
  'cases': <Map<String, dynamic>>[],
  'results': <Map<String, dynamic>>[],
  'fast_xlsx_extras': <Map<String, dynamic>>[],
  'memory_results': memoryResults,
};
