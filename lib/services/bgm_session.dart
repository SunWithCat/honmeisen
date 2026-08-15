import 'package:flutter/services.dart';

import 'bgm_catalog.dart';

/// 按短名点本地 loop。资源不在包里就静音，不印英文名。
class BgmSession {
  BgmSession({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static final instance = BgmSession();

  final AssetBundle _bundle;
  String? _currentAsset;

  String? get currentAsset => _currentAsset;

  Future<void> enter(String bgm) async {
    final asset = BgmCatalog.assetFor(bgm);
    _currentAsset = null;
    if (asset == null) return;
    try {
      await _bundle.load(asset);
      _currentAsset = asset;
    } catch (_) {
      // 没有 loop 就静音，不算故意的 Bad End。
    }
  }

  void leave() {
    _currentAsset = null;
  }
}
