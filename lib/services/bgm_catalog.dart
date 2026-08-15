/// 剧本里的 bgm 短名映射到本地 loop。
/// 只认短名本身，不对日记做关键词选曲。没有对应文件就静音。
abstract final class BgmCatalog {
  static const aliases = <String, String?>{
    'soft_piano': 'soft_piano',
    'piano': 'soft_piano',
    'quiet_room': 'quiet_room',
    'quiet': 'quiet_room',
    'rain': 'rain',
    'soft_rain': 'rain',
    'dusk': 'dusk',
    'morning': 'morning',
    'void': 'void',
    'none': null,
    'silent': null,
    'silence': null,
  };

  static String? assetFor(String raw) {
    final key = raw.trim().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9_]+'),
      '_',
    );
    if (key.isEmpty) return null;
    if (aliases.containsKey(key)) {
      final mapped = aliases[key];
      if (mapped == null) return null;
      return 'assets/bgm/$mapped.ogg';
    }
    return 'assets/bgm/$key.ogg';
  }
}
