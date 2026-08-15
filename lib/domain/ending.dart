import '../data/models/scene_script.dart';
import 'degradation.dart';

/// 模型写下的 End 提示。应用只负责演出，不当规则引擎。
enum EndingHint { none, approaching, normal, bad, trueEnd }

EndingHint parseEndingHint(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'approaching':
    case 'near':
      return EndingHint.approaching;
    case 'normal':
      return EndingHint.normal;
    case 'bad':
      return EndingHint.bad;
    case 'true':
    case 'trueend':
    case 'true_end':
      return EndingHint.trueEnd;
    default:
      return EndingHint.none;
  }
}

extension EndingHintPlay on EndingHint {
  bool get opensChapter => this == EndingHint.trueEnd || this == EndingHint.bad;

  String get homeCopy => switch (this) {
    EndingHint.none => '',
    EndingHint.approaching => '这一话正在靠近约定',
    EndingHint.normal => '这一话被读成 Normal End',
    EndingHint.bad => '这一话靠近 Bad End',
    EndingHint.trueEnd => '这一话被读成 True End',
  };

  String get chapterTitle => switch (this) {
    EndingHint.trueEnd => 'True End',
    EndingHint.bad => 'Bad End',
    EndingHint.normal => 'Normal End',
    EndingHint.approaching => '接近',
    EndingHint.none => '',
  };

  String? get banner => switch (this) {
    EndingHint.approaching => '这一话正在靠近约定',
    EndingHint.normal => '这一话被读成 Normal End',
    _ => null,
  };
}

/// 日历劣化是底；模型写的 End 只叠加演出，不改存档算术。
double playDegrade({
  required DegradationLevel calendar,
  required EndingHint hint,
  required int consecutiveBad,
}) {
  var amount = degradeAmount(calendar);
  if (hint == EndingHint.bad) {
    amount += 0.22;
  }
  if (consecutiveBad >= 2) {
    amount += 0.12;
  }
  if (hint == EndingHint.trueEnd) {
    amount = amount < 0.12 ? amount : 0.12;
  }
  if (amount < 0) return 0;
  if (amount > 0.92) return 0.92;
  return amount;
}

SceneBackground? chapterBackdrop(EndingHint hint) {
  return switch (hint) {
    EndingHint.trueEnd => SceneBackground.sky,
    EndingHint.bad => SceneBackground.voidBg,
    _ => null,
  };
}
