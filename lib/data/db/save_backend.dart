/// 本地存档后端。测试可换成内存，正式环境写到用户目录里的 JSON。
abstract class SaveBackend {
  Future<String?> read();
  Future<void> write(String raw);
}

class MemorySaveBackend implements SaveBackend {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String raw) async {
    value = raw;
  }
}
