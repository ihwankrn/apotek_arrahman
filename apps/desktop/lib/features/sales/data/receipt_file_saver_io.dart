import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<String> saveReceiptPdfBytes(
  Uint8List bytes,
  String fileName, {
  Future<Directory> Function()? directoryProvider,
}) async {
  final dir =
      await (directoryProvider?.call() ?? getApplicationDocumentsDirectory());
  final file = File('${dir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
