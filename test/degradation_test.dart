import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/domain/degradation.dart';

void main() {
  final today = DateTime(2026, 8, 15);

  test('今天或昨天写过就不劣化', () {
    expect(degradationForGap(0), DegradationLevel.intact);
    expect(degradationForGap(1), DegradationLevel.intact);
    expect(degradationForGap(2), DegradationLevel.thinning);
    expect(degradationForGap(4), DegradationLevel.faded);
  });

  test('今天没写时，连续天数从昨天往回数', () {
    final dates = {'2026-08-14', '2026-08-13', '2026-08-11'};
    expect(currentStreak(dates, today), 2);
  });

  test('中断后的连续天数归零再计', () {
    expect(currentStreak({'2026-08-10'}, today), 0);
  });

  test('距离上次写作的天数按最近一天计算', () {
    expect(
      daysSinceLastWrite(
        writtenDates: {'2026-08-10', '2026-08-12'},
        today: today,
      ),
      3,
    );
  });
}
