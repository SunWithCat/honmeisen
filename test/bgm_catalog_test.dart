import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/services/bgm_catalog.dart';

void main() {
  test('短名映射到本地 loop，没有对应就静音，不对日记做关键词', () {
    expect(BgmCatalog.assetFor('soft_piano'), 'assets/bgm/soft_piano.ogg');
    expect(BgmCatalog.assetFor('quiet_room'), 'assets/bgm/quiet_room.ogg');
    expect(BgmCatalog.assetFor('none'), isNull);
    expect(BgmCatalog.assetFor('city-night'), 'assets/bgm/city_night.ogg');
  });
}
