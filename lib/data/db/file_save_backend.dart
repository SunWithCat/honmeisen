import 'dart:io';

import 'save_backend.dart';

class FileSaveBackend implements SaveBackend {
  FileSaveBackend([this.file]);

  final File? file;
  static const _androidPkg = 'com.sunwithcat.honmeisen';

  Future<File> _resolve() async {
    if (file != null) return file!;
    final dir = Directory(await _root());
    await dir.create(recursive: true);
    return File('${dir.path}${Platform.pathSeparator}save.json');
  }

  Future<String> _root() async {
    if (Platform.isAndroid) {
      for (final path in [
        '/data/user/0/$_androidPkg/files/honmeisen',
        '/data/data/$_androidPkg/files/honmeisen',
      ]) {
        final dir = Directory(path);
        try {
          await dir.create(recursive: true);
          return dir.path;
        } catch (_) {}
      }
    }
    if (Platform.isIOS) {
      final home = Platform.environment['HOME'];
      if (home != null && home.isNotEmpty) {
        return '$home/Documents/honmeisen';
      }
    }
    final desktop =
        Platform.environment['APPDATA'] ??
        Platform.environment['HOME'] ??
        Directory.systemTemp.path;
    return '$desktop${Platform.pathSeparator}honmeisen';
  }

  @override
  Future<String?> read() async {
    final target = await _resolve();
    if (await target.exists()) return target.readAsString();
    final tmp = File('${target.path}.tmp');
    if (await tmp.exists()) return tmp.readAsString();
    return null;
  }

  @override
  Future<void> write(String raw) async {
    final target = await _resolve();
    await target.parent.create(recursive: true);
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(raw, flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await tmp.rename(target.path);
  }
}
