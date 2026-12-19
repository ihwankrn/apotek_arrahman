import 'dart:typed_data';

import 'package:printing/printing.dart';

typedef ReceiptPdfShareHandler = Future<bool> Function(
  Uint8List bytes,
  String fileName,
);

Future<String> saveReceiptPdfBytes(
  Uint8List bytes,
  String fileName, {
  Future<Object> Function()? directoryProvider,
  ReceiptPdfShareHandler? shareHandler,
}) async {
  final started = await (shareHandler?.call(bytes, fileName) ??
      Printing.sharePdf(bytes: bytes, filename: fileName));
  if (!started) {
    throw StateError('The browser did not start the PDF download.');
  }
  return fileName;
}
