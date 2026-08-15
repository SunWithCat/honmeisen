import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/domain/degradation.dart';
import 'package:honmeisen/domain/ending.dart';

void main() {
  test('End 提示只做演出，不靠日记关键词', () {
    expect(parseEndingHint('true').opensChapter, isTrue);
    expect(parseEndingHint('bad').opensChapter, isTrue);
    expect(parseEndingHint('none').opensChapter, isFalse);
    expect(parseEndingHint('true').homeCopy, contains('True End'));
    expect(parseEndingHint('bad').homeCopy, contains('Bad End'));
  });

  test('连续 Bad 只加重演出，True End 会把雾散开一点', () {
    final bad = playDegrade(
      calendar: DegradationLevel.intact,
      hint: EndingHint.bad,
      consecutiveBad: 3,
    );
    final trueEnd = playDegrade(
      calendar: DegradationLevel.faded,
      hint: EndingHint.trueEnd,
      consecutiveBad: 0,
    );
    expect(bad, greaterThan(0.3));
    expect(trueEnd, lessThan(0.2));
  });
}
