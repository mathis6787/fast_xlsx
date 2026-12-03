import 'package:fast_xlsx/fast_xlsx.dart';

void main() {
  // Import the package and use a Dart model, without any native API.
  print(const XlsxCell.integer(42).value);
}
