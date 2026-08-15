import 'dart:io';

import 'package:intl/intl.dart';

Future<String?> tryWriteDocumentsBackup(String raw) async {
  final stamp = DateFormat('yyyyMMdd-HHmm').format(DateTime.now());
  final name = 'honmeisen-save-$stamp.json';
  final roots = [
    Platform.environment['USERPROFILE'],
    Platform.environment['HOME'],
  ];
  for (final root in roots) {
    if (root == null || root.isEmpty) continue;
    final dir = Directory('$root${Platform.pathSeparator}Documents');
    try {
      if (!await dir.exists()) continue;
      final file = File('${dir.path}${Platform.pathSeparator}$name');
      await file.writeAsString(raw);
      return file.path;
    } catch (_) {}
  }
  return null;
}
