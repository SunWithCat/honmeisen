import 'dart:convert';

import '../db/create_backend.dart';
import '../db/save_backend.dart';
import '../models/save_models.dart';
import '../models/scene_script.dart';
import '../../domain/dates.dart';
import '../../domain/degradation.dart';
import '../../domain/ending.dart';

class HonmeiRepository {
  HonmeiRepository([SaveBackend? backend])
    : _backend = backend ?? createSaveBackend();

  final SaveBackend _backend;
  Map<String, dynamic>? _cache;

  Future<Map<String, dynamic>> _data() async {
    if (_cache != null) return _cache!;
    final raw = await _backend.read();
    if (raw == null || raw.trim().isEmpty) {
      _cache = _empty();
    } else {
      final decoded = jsonDecode(raw);
      _cache = decoded is Map ? Map<String, dynamic>.from(decoded) : _empty();
    }
    return _cache!;
  }

  Future<void> _flush() async {
    final data = await _data();
    await _backend.write(jsonEncode(data));
  }

  Map<String, dynamic> _empty() => {
    'promise': null,
    'diaries': <String, dynamic>{},
    'scripts': <String, dynamic>{},
    'choices': <String, dynamic>{},
    'settings': <String, dynamic>{},
  };

  Map<String, dynamic> _map(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return {};
  }

  Future<LlmSettings> loadSettings() async {
    final settings = _map((await _data())['settings']);
    final fallback = const LlmSettings();
    return LlmSettings(
      apiBase: (settings['apiBase'] ?? fallback.apiBase).toString(),
      apiKey: (settings['apiKey'] ?? '').toString(),
      model: (settings['model'] ?? fallback.model).toString(),
    );
  }

  Future<void> saveSettings(LlmSettings settings) async {
    final data = await _data();
    data['settings'] = {
      'apiBase': settings.apiBase.trim(),
      'apiKey': settings.apiKey,
      'model': settings.model.trim(),
    };
    await _flush();
  }

  Future<({String? text, DateTime? createdAt})> latestPromise() async {
    final raw = (await _data())['promise'];
    if (raw is! Map) return (text: null, createdAt: null);
    final map = _map(raw);
    final text = map['text']?.toString();
    final createdAt = DateTime.tryParse(map['createdAt']?.toString() ?? '');
    return (text: text, createdAt: createdAt);
  }

  Future<void> savePromise(String text) async {
    final data = await _data();
    data['promise'] = {
      'text': text.trim(),
      'createdAt': DateTime.now().toIso8601String(),
    };
    await _flush();
  }

  Future<void> upsertDiary({
    required String date,
    required String body,
    String? mood,
  }) async {
    final data = await _data();
    final diaries = _map(data['diaries']);
    diaries[date] = {
      'date': date,
      'body': body,
      'mood': mood,
      'createdAt': DateTime.now().toIso8601String(),
    };
    data['diaries'] = diaries;
    await _flush();
  }

  Future<DiaryNote?> diaryByDate(String date) async {
    final diaries = _map((await _data())['diaries']);
    final raw = diaries[date];
    if (raw is! Map) return null;
    final map = _map(raw);
    return DiaryNote(
      date: date,
      body: (map['body'] ?? '').toString(),
      mood: map['mood']?.toString(),
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Future<List<DiaryNote>> recentDiaries({int limit = 7}) async {
    final diaries = _map((await _data())['diaries']);
    final notes = <DiaryNote>[];
    for (final entry in diaries.entries) {
      final note = await diaryByDate(entry.key);
      if (note != null) notes.add(note);
    }
    notes.sort((a, b) => b.date.compareTo(a.date));
    return notes.take(limit).toList();
  }

  Future<void> upsertScript(
    SceneScript script, {
    required bool isFallback,
  }) async {
    final playable = script.ensuredPlayable();
    final data = await _data();
    final scripts = _map(data['scripts']);
    scripts[playable.date] = {
      ...playable.toJson(),
      'isFallback': isFallback,
      'createdAt': DateTime.now().toIso8601String(),
    };
    data['scripts'] = scripts;
    await _flush();
  }

  Future<SceneScript?> scriptByDate(String date) async {
    final scripts = _map((await _data())['scripts']);
    final raw = scripts[date];
    if (raw is! Map) return null;
    return SceneScript.fromJson(_map(raw));
  }

  Future<SceneScript?> latestRealScript() async {
    final scripts = await dayScripts();
    if (scripts.isEmpty) return null;
    return scripts.last;
  }

  Future<Set<String>> scriptDates() async {
    return {for (final script in await dayScripts()) script.date};
  }

  Future<String> exportRaw() async {
    return const JsonEncoder.withIndent('  ').convert(await _data());
  }

  Future<void> importRaw(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('存档不是对象');
    }
    final map = Map<String, dynamic>.from(decoded);
    if (!_looksLikeSave(map)) {
      throw const FormatException('这不是本命線存档');
    }
    await _backend.write(jsonEncode(map));
    _cache = map;
  }

  bool _looksLikeSave(Map<String, dynamic> map) {
    return map.containsKey('promise') ||
        map.containsKey('diaries') ||
        map.containsKey('scripts') ||
        map.containsKey('settings');
  }

  Future<void> clearChoice(String date) async {
    final data = await _data();
    final choices = _map(data['choices']);
    choices.remove(date);
    data['choices'] = choices;
    await _flush();
  }

  Future<List<SceneScript>> dayScripts() async {
    final scripts = _map((await _data())['scripts']);
    final list = <SceneScript>[];
    for (final key in scripts.keys) {
      if (!SceneScript.isDayDate(key)) continue;
      final script = await scriptByDate(key);
      if (script != null) list.add(script);
    }
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  Future<List<RouteChapter>> scriptsByRoute() async {
    final groups = <String, List<SceneScript>>{};
    for (final script in await dayScripts()) {
      final name = script.routeHint.trim().isEmpty
          ? '尚未分叉'
          : script.routeHint.trim();
      groups.putIfAbsent(name, () => []).add(script);
    }
    final chapters = [
      for (final entry in groups.entries)
        RouteChapter(routeHint: entry.key, scripts: entry.value),
    ];
    chapters.sort((a, b) => b.scripts.last.date.compareTo(a.scripts.last.date));
    return chapters;
  }

  Future<List<MonthSummary>> monthlySummaries(int year) async {
    final lastOfMonth = <int, SceneScript>{};
    for (final script in await dayScripts()) {
      final day = SceneScript.tryParseDayDate(script.date);
      if (day == null || day.year != year) continue;
      lastOfMonth[day.month] = script;
    }
    final months = lastOfMonth.keys.toList()..sort();
    final summaries = <MonthSummary>[];
    for (final month in months) {
      final script = lastOfMonth[month]!;
      final diary = await diaryByDate(script.date);
      summaries.add(
        MonthSummary(
          month:
              '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}',
          title: script.title,
          routeHint: script.routeHint,
          excerpt: diary == null ? null : _excerpt(diary.body),
        ),
      );
    }
    return summaries;
  }

  Future<int> consecutiveBadEnds() async {
    var count = 0;
    for (final script in (await dayScripts()).reversed) {
      if (parseEndingHint(script.endingHint) == EndingHint.bad) {
        count += 1;
      } else {
        break;
      }
    }
    return count;
  }

  Future<bool> hasTrueEnd() async {
    for (final script in await dayScripts()) {
      if (parseEndingHint(script.endingHint) == EndingHint.trueEnd) {
        return true;
      }
    }
    return false;
  }

  Future<Set<String>> diaryDates() async {
    return _map((await _data())['diaries']).keys.toSet();
  }

  Future<void> recordChoice({
    required String date,
    required String optionId,
    required String optionText,
  }) async {
    final data = await _data();
    final choices = _map(data['choices']);
    choices[date] = {
      'date': date,
      'optionId': optionId,
      'optionText': optionText,
      'chosenAt': DateTime.now().toIso8601String(),
    };
    data['choices'] = choices;
    await _flush();
  }

  Future<ChoiceFlag?> choiceByDate(String date) async {
    final choices = _map((await _data())['choices']);
    final raw = choices[date];
    if (raw is! Map) return null;
    final map = _map(raw);
    return ChoiceFlag(
      date: date,
      optionId: (map['optionId'] ?? '').toString(),
      optionText: (map['optionText'] ?? '').toString(),
      chosenAt:
          DateTime.tryParse(map['chosenAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Future<List<DaySummary>> recentSummaries({int limit = 7}) async {
    final diaries = await recentDiaries(limit: limit);
    final summaries = <DaySummary>[];
    for (final diary in diaries) {
      final script = await scriptByDate(diary.date);
      final choice = await choiceByDate(diary.date);
      summaries.add(
        DaySummary(
          date: diary.date,
          diaryExcerpt: _excerpt(diary.body),
          title: script?.title,
          routeHint: script?.routeHint,
          endingHint: script?.endingHint,
          choiceText: choice?.optionText,
        ),
      );
    }
    return summaries;
  }

  Future<SaveSnapshot> loadSnapshot({DateTime? now}) async {
    final today = dateOnly(now ?? DateTime.now());
    final todayDate = formatDate(today);
    final promise = await latestPromise();
    final todayDiary = await diaryByDate(todayDate);
    final todayScript = await scriptByDate(todayDate);
    final latestScript = await latestRealScript();
    final prologue = await scriptByDate(SceneScript.prologueDate);
    final written = await diaryDates();
    written.addAll(await scriptDates());
    final gap = daysSinceLastWrite(
      writtenDates: written,
      today: today,
      fallbackAnchor: promise.createdAt,
    );
    return SaveSnapshot(
      promise: promise.text,
      promiseAt: promise.createdAt,
      today: today,
      todayDate: todayDate,
      todayDiary: todayDiary,
      todayScript: todayScript,
      latestScript: latestScript,
      prologue: prologue,
      streak: currentStreak(written, today),
      daysSinceWrite: gap,
      degradation: degradationForGap(gap),
      scriptDates: await scriptDates(),
      consecutiveBad: await consecutiveBadEnds(),
      hasTrueEnd: await hasTrueEnd(),
      recapScript: await scriptByDate(SceneScript.recapDate(today.year)),
    );
  }

  String _excerpt(String body, [int max = 80]) {
    final trimmed = body.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.length <= max) return trimmed;
    return '${trimmed.substring(0, max)}…';
  }
}
