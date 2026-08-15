import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/data/db/file_save_backend.dart';

void main() {
  test('先写临时文件再替换，中断后也能从临时文件读回', () async {
    final dir = await Directory.systemTemp.createTemp('honmeisen_save_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}${Platform.pathSeparator}save.json');
    final backend = FileSaveBackend(file);

    await backend.write('{"ok":true}');
    expect(await backend.read(), '{"ok":true}');
    expect(await File('${file.path}.tmp').exists(), isFalse);

    await file.delete();
    await File('${file.path}.tmp').writeAsString('{"recovered":true}');
    expect(await backend.read(), '{"recovered":true}');
  });
}
