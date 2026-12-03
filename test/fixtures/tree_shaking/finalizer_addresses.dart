import 'package:fast_xlsx/src/native_finalizers.dart';

void main() {
  // Use the same address functions as NativeFinalizer, without explicit close.
  print([
    uploadCloseAddress().address,
    readerCloseAddress().address,
    writerCloseAddress().address,
    outputCloseAddress().address,
  ]);
}
