import 'dates.dart';

/// 数据劣化只看「多久没写下一天」。
/// 这是日历算术，不是对日记正文的关键词审判。
enum DegradationLevel { intact, thinning, faded }

double degradeAmount(DegradationLevel level) {
  return switch (level) {
    DegradationLevel.intact => 0,
    DegradationLevel.thinning => 0.35,
    DegradationLevel.faded => 0.75,
  };
}

DegradationLevel degradationForGap(int daysSinceLastWrite) {
  if (daysSinceLastWrite <= 1) return DegradationLevel.intact;
  if (daysSinceLastWrite <= 3) return DegradationLevel.thinning;
  return DegradationLevel.faded;
}

/// 当前连续写作天数。今天还没写时，从昨天往回数。
int currentStreak(Set<String> writtenDates, DateTime today) {
  if (writtenDates.isEmpty) return 0;
  var cursor = dateOnly(today);
  if (!writtenDates.contains(formatDate(cursor))) {
    cursor = cursor.subtract(const Duration(days: 1));
  }
  var streak = 0;
  while (writtenDates.contains(formatDate(cursor))) {
    streak += 1;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

int daysSinceLastWrite({
  required Set<String> writtenDates,
  required DateTime today,
  DateTime? fallbackAnchor,
}) {
  DateTime? last;
  for (final raw in writtenDates) {
    final parsed = tryParseDate(raw);
    if (parsed == null) continue;
    if (last == null || parsed.isAfter(last)) last = parsed;
  }
  last ??= fallbackAnchor == null ? null : dateOnly(fallbackAnchor);
  if (last == null) return 0;
  return daysBetween(last, today).clamp(0, 3650);
}
