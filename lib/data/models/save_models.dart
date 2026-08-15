import '../../domain/degradation.dart';
import 'scene_script.dart';

class LlmSettings {
  const LlmSettings({
    this.apiBase = 'https://api.deepseek.com',
    this.apiKey = '',
    this.model = 'deepseek-v4-flash',
  });

  final String apiBase;
  final String apiKey;
  final String model;

  bool get isConfigured => apiKey.trim().isNotEmpty;

  LlmSettings copyWith({String? apiBase, String? apiKey, String? model}) {
    return LlmSettings(
      apiBase: apiBase ?? this.apiBase,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
    );
  }
}

class DiaryNote {
  const DiaryNote({
    required this.date,
    required this.body,
    this.mood,
    required this.createdAt,
  });

  final String date;
  final String body;
  final String? mood;
  final DateTime createdAt;
}

class ChoiceFlag {
  const ChoiceFlag({
    required this.date,
    required this.optionId,
    required this.optionText,
    required this.chosenAt,
  });

  final String date;
  final String optionId;
  final String optionText;
  final DateTime chosenAt;
}

class DaySummary {
  const DaySummary({
    required this.date,
    this.diaryExcerpt,
    this.title,
    this.routeHint,
    this.endingHint,
    this.choiceText,
  });

  final String date;
  final String? diaryExcerpt;
  final String? title;
  final String? routeHint;
  final String? endingHint;
  final String? choiceText;
}

class MonthSummary {
  const MonthSummary({
    required this.month,
    this.title,
    this.routeHint,
    this.excerpt,
  });

  final String month;
  final String? title;
  final String? routeHint;
  final String? excerpt;
}

class RouteChapter {
  const RouteChapter({required this.routeHint, required this.scripts});

  final String routeHint;
  final List<SceneScript> scripts;
}

class SaveSnapshot {
  const SaveSnapshot({
    required this.promise,
    required this.promiseAt,
    required this.today,
    required this.todayDate,
    required this.todayDiary,
    required this.todayScript,
    required this.latestScript,
    required this.prologue,
    required this.streak,
    required this.daysSinceWrite,
    required this.degradation,
    required this.scriptDates,
    this.consecutiveBad = 0,
    this.hasTrueEnd = false,
    this.recapScript,
  });

  final String? promise;
  final DateTime? promiseAt;
  final DateTime today;
  final String todayDate;
  final DiaryNote? todayDiary;
  final SceneScript? todayScript;
  final SceneScript? latestScript;
  final SceneScript? prologue;
  final int streak;
  final int daysSinceWrite;
  final DegradationLevel degradation;
  final Set<String> scriptDates;
  final int consecutiveBad;
  final bool hasTrueEnd;
  final SceneScript? recapScript;

  bool get hasPromise => promise != null && promise!.trim().isNotEmpty;
}
