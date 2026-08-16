import 'dart:convert';

import '../db/create_backend.dart';
import '../db/save_backend.dart';
import '../models/save_models.dart';
import '../models/scene_script.dart';
import '../../domain/dates.dart';
import '../../domain/degradation.dart';
import '../../domain/ending.dart';

/// 存档格式 v2：多线并存。
/// 顶层是 { version, activeRoute, routes: { id: { name, promise, promiseAt,
/// diaries, scripts, choices } }, settings }；旧单线存档在读取时自动迁移。
class HonmeiRepository {
  HonmeiRepository([SaveBackend? backend])
    : _backend = backend ?? createSaveBackend();

  final SaveBackend _backend;
  Map<String, dynamic>? _cache;
  var _routeSeq = 0;

  Future<Map<String, dynamic>> _data() async {
    if (_cache != null) return _cache!;
    final raw = await _backend.read();
    if (raw == null || raw.trim().isEmpty) {
      _cache = _empty();
    } else {
      final decoded = jsonDecode(raw);
      _cache = decoded is Map
          ? _migrate(Map<String, dynamic>.from(decoded))
          : _empty();
    }
    return _cache!;
  }

  Future<void> _flush() async {
    final data = await _data();
    await _backend.write(jsonEncode(data));
  }

  Map<String, dynamic> _empty() => {
    'version': 2,
    'activeRoute': null,
    'routes': <String, dynamic>{},
    'settings': <String, dynamic>{},
  };

  /// 旧格式（无 routes 键）包进一条名为「本命線」的线，内容原样搬入。
  Map<String, dynamic> _migrate(Map<String, dynamic> data) {
    if (data.containsKey('routes')) {
      data['version'] = 2;
      return data;
    }
    final promise = data['promise'];
    String? text;
    DateTime? createdAt;
    if (promise is Map) {
      final map = _map(promise);
      text = map['text']?.toString();
      createdAt = DateTime.tryParse(map['createdAt']?.toString() ?? '');
    }
    return {
      'version': 2,
      'activeRoute': 'main',
      'routes': {
        'main': {
          'name': '本命線',
          'promise': text ?? '',
          'promiseAt': (createdAt ?? DateTime.now()).toIso8601String(),
          'diaries': _map(data['diaries']),
          'scripts': _map(data['scripts']),
          'choices': _map(data['choices']),
        },
      },
      'settings': _map(data['settings']),
    };
  }

  Map<String, dynamic> _map(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return {};
  }

  Map<String, dynamic> _routesMap(Map<String, dynamic> data) =>
      _map(data['routes']);

  Map<String, dynamic>? _route(Map<String, dynamic> data, String routeId) {
    final raw = _routesMap(data)[routeId];
    if (raw is! Map) return null;
    return _map(raw);
  }

  RouteSave _routeFromJson(String id, Map<String, dynamic> map) => RouteSave(
    id: id,
    name: (map['name'] ?? '本命線').toString(),
    promise: (map['promise'] ?? '').toString(),
    createdAt:
        DateTime.tryParse(map['promiseAt']?.toString() ?? '') ?? DateTime.now(),
  );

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

  // ---- 路线管理 ----

  Future<List<RouteSave>> routes() async {
    final data = await _data();
    final list = <RouteSave>[];
    for (final entry in _routesMap(data).entries) {
      list.add(_routeFromJson(entry.key, _map(entry.value)));
    }
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Future<String?> activeRouteId() async {
    final id = (await _data())['activeRoute']?.toString();
    if (id == null || id.isEmpty) return null;
    return _routesMap(await _data()).containsKey(id) ? id : null;
  }

  /// 新开一条线，并立即把它设为当前线。
  Future<RouteSave> addRoute({
    required String name,
    required String promise,
  }) async {
    final data = await _data();
    // Windows 的微秒钟分辨率低，连续建线会撞 id，尾巴上带自增序号兜底。
    final id = 'r${DateTime.now().microsecondsSinceEpoch}-${_routeSeq++}';
    final createdAt = DateTime.now();
    final route = RouteSave(
      id: id,
      name: name.trim(),
      promise: promise.trim(),
      createdAt: createdAt,
    );
    _routesMap(data)[id] = {
      'name': route.name,
      'promise': route.promise,
      'promiseAt': createdAt.toIso8601String(),
      'diaries': <String, dynamic>{},
      'scripts': <String, dynamic>{},
      'choices': <String, dynamic>{},
    };
    data['activeRoute'] = id;
    await _flush();
    return route;
  }

  Future<void> renameRoute({
    required String routeId,
    required String name,
  }) async {
    final data = await _data();
    final route = _route(data, routeId);
    if (route == null) return;
    route['name'] = name.trim();
    await _flush();
  }

  /// 移除一条线：约定、日记、剧本、选项一并删除。
  /// 删掉当前线时自动切到最早创建的剩余线。
  Future<void> removeRoute(String routeId) async {
    final data = await _data();
    _routesMap(data).remove(routeId);
    if (data['activeRoute'] == routeId) {
      data['activeRoute'] = _earliestRouteId(data);
    }
    await _flush();
  }

  String? _earliestRouteId(Map<String, dynamic> data) {
    final routes = _routesMap(data);
    if (routes.isEmpty) return null;
    String? bestId;
    DateTime? bestAt;
    for (final entry in routes.entries) {
      final at = DateTime.tryParse(
        _map(entry.value)['promiseAt']?.toString() ?? '',
      );
      if (bestAt == null || (at != null && at.isBefore(bestAt))) {
        bestAt = at;
        bestId = entry.key;
      }
    }
    return bestId ?? routes.keys.first;
  }

  Future<void> setActiveRoute(String routeId) async {
    final data = await _data();
    if (!_routesMap(data).containsKey(routeId)) return;
    data['activeRoute'] = routeId;
    await _flush();
  }

  // ---- 当前线的内容 ----

  Future<void> upsertDiary({
    required String routeId,
    required String date,
    required String body,
    String? mood,
  }) async {
    final data = await _data();
    final route = _route(data, routeId);
    if (route == null) return;
    final diaries = _map(route['diaries']);
    diaries[date] = {
      'date': date,
      'body': body,
      'mood': mood,
      'createdAt': DateTime.now().toIso8601String(),
    };
    route['diaries'] = diaries;
    await _flush();
  }

  Future<DiaryNote?> diaryByDate(String routeId, String date) async {
    final route = _route(await _data(), routeId);
    if (route == null) return null;
    final raw = _map(route['diaries'])[date];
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

  Future<List<DiaryNote>> recentDiaries(String routeId, {int limit = 7}) async {
    final route = _route(await _data(), routeId);
    if (route == null) return const [];
    final notes = <DiaryNote>[];
    for (final key in _map(route['diaries']).keys) {
      final note = await diaryByDate(routeId, key);
      if (note != null) notes.add(note);
    }
    notes.sort((a, b) => b.date.compareTo(a.date));
    return notes.take(limit).toList();
  }

  Future<void> upsertScript(
    SceneScript script, {
    required String routeId,
    required bool isFallback,
  }) async {
    final playable = script.ensuredPlayable();
    final data = await _data();
    final route = _route(data, routeId);
    if (route == null) return;
    final scripts = _map(route['scripts']);
    scripts[playable.date] = {
      ...playable.toJson(),
      'isFallback': isFallback,
      'createdAt': DateTime.now().toIso8601String(),
    };
    route['scripts'] = scripts;
    await _flush();
  }

  Future<SceneScript?> scriptByDate(String routeId, String date) async {
    final route = _route(await _data(), routeId);
    if (route == null) return null;
    final raw = _map(route['scripts'])[date];
    if (raw is! Map) return null;
    return SceneScript.fromJson(_map(raw));
  }

  Future<SceneScript?> latestRealScript(String routeId) async {
    final scripts = await dayScripts(routeId);
    if (scripts.isEmpty) return null;
    return scripts.last;
  }

  Future<Set<String>> scriptDates(String routeId) async {
    return {for (final script in await dayScripts(routeId)) script.date};
  }

  Future<String> exportRaw() async {
    return const JsonEncoder.withIndent('  ').convert(await _data());
  }

  Future<void> importRaw(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('存档不是对象');
    }
    // 先认后迁：否则任意乱 JSON 都会被 _migrate 包成合法 v2 档。
    final map = Map<String, dynamic>.from(decoded);
    if (!_looksLikeSave(map)) {
      throw const FormatException('这不是本命線存档');
    }
    final migrated = _migrate(map);
    await _backend.write(jsonEncode(migrated));
    _cache = migrated;
  }

  bool _looksLikeSave(Map<String, dynamic> map) {
    return map.containsKey('routes') ||
        map.containsKey('promise') ||
        map.containsKey('diaries') ||
        map.containsKey('scripts') ||
        map.containsKey('settings');
  }

  Future<void> clearChoice(String routeId, String date) async {
    final data = await _data();
    final route = _route(data, routeId);
    if (route == null) return;
    final choices = _map(route['choices']);
    choices.remove(date);
    route['choices'] = choices;
    await _flush();
  }

  Future<List<SceneScript>> dayScripts(String routeId) async {
    final route = _route(await _data(), routeId);
    if (route == null) return const [];
    final scripts = _map(route['scripts']);
    final list = <SceneScript>[];
    for (final key in scripts.keys) {
      if (!SceneScript.isDayDate(key)) continue;
      final raw = scripts[key];
      if (raw is! Map) continue;
      list.add(SceneScript.fromJson(_map(raw)));
    }
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  Future<List<MonthSummary>> monthlySummaries(String routeId, int year) async {
    final lastOfMonth = <int, SceneScript>{};
    for (final script in await dayScripts(routeId)) {
      final day = SceneScript.tryParseDayDate(script.date);
      if (day == null || day.year != year) continue;
      lastOfMonth[day.month] = script;
    }
    final months = lastOfMonth.keys.toList()..sort();
    final summaries = <MonthSummary>[];
    for (final month in months) {
      final script = lastOfMonth[month]!;
      final diary = await diaryByDate(routeId, script.date);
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

  Future<int> consecutiveBadEnds(String routeId) async {
    var count = 0;
    for (final script in (await dayScripts(routeId)).reversed) {
      if (parseEndingHint(script.endingHint) == EndingHint.bad) {
        count += 1;
      } else {
        break;
      }
    }
    return count;
  }

  Future<bool> hasTrueEnd(String routeId) async {
    for (final script in await dayScripts(routeId)) {
      if (parseEndingHint(script.endingHint) == EndingHint.trueEnd) {
        return true;
      }
    }
    return false;
  }

  /// 劣化看整份存档：任何一条线上写下的日子都算「有在写」。
  Future<Set<String>> writtenDates() async {
    final data = await _data();
    final written = <String>{};
    for (final raw in _routesMap(data).values) {
      final route = _map(raw);
      written.addAll(_map(route['diaries']).keys.toSet());
      written.addAll(_map(route['scripts']).keys.where(SceneScript.isDayDate));
    }
    return written;
  }

  Future<void> recordChoice({
    required String routeId,
    required String date,
    required String optionId,
    required String optionText,
  }) async {
    final data = await _data();
    final route = _route(data, routeId);
    if (route == null) return;
    final choices = _map(route['choices']);
    choices[date] = {
      'date': date,
      'optionId': optionId,
      'optionText': optionText,
      'chosenAt': DateTime.now().toIso8601String(),
    };
    route['choices'] = choices;
    await _flush();
  }

  Future<ChoiceFlag?> choiceByDate(String routeId, String date) async {
    final route = _route(await _data(), routeId);
    if (route == null) return null;
    final raw = _map(route['choices'])[date];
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

  Future<List<DaySummary>> recentSummaries(
    String routeId, {
    int limit = 7,
  }) async {
    final diaries = await recentDiaries(routeId, limit: limit);
    final summaries = <DaySummary>[];
    for (final diary in diaries) {
      final script = await scriptByDate(routeId, diary.date);
      final choice = await choiceByDate(routeId, diary.date);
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

  Future<SaveSnapshot> loadSnapshot({DateTime? now, String? routeId}) async {
    final today = dateOnly(now ?? DateTime.now());
    final todayDate = formatDate(today);
    final allRoutes = await routes();
    final id = routeId ?? await activeRouteId();
    RouteSave? current;
    for (final route in allRoutes) {
      if (route.id == id) current = route;
    }
    final todayDiary = current == null
        ? null
        : await diaryByDate(current.id, todayDate);
    final todayScript = current == null
        ? null
        : await scriptByDate(current.id, todayDate);
    final latestScript = current == null
        ? null
        : await latestRealScript(current.id);
    final prologue = current == null
        ? null
        : await scriptByDate(current.id, SceneScript.prologueDate);
    final written = await writtenDates();
    final gap = daysSinceLastWrite(
      writtenDates: written,
      today: today,
      fallbackAnchor: current?.createdAt,
    );
    final routeDates = current == null
        ? <String>{}
        : await scriptDates(current.id);
    final summaries = <RouteSummary>[];
    for (final route in allRoutes) {
      final scripts = await dayScripts(route.id);
      summaries.add(
        RouteSummary(
          id: route.id,
          name: route.name,
          promise: route.promise,
          episodes: scripts.length,
          lastDate: scripts.isEmpty ? null : scripts.last.date,
        ),
      );
    }
    return SaveSnapshot(
      routes: summaries,
      routeId: current?.id ?? '',
      routeName: current?.name ?? '',
      promise: current?.promise,
      promiseAt: current?.createdAt,
      today: today,
      todayDate: todayDate,
      todayDiary: todayDiary,
      todayScript: todayScript,
      latestScript: latestScript,
      prologue: prologue,
      streak: currentStreak(written, today),
      daysSinceWrite: gap,
      degradation: degradationForGap(gap),
      scriptDates: routeDates,
      consecutiveBad: current == null
          ? 0
          : await consecutiveBadEnds(current.id),
      hasTrueEnd: current == null ? false : await hasTrueEnd(current.id),
      recapScript: current == null
          ? null
          : await scriptByDate(current.id, SceneScript.recapDate(today.year)),
    );
  }

  String _excerpt(String body, [int max = 80]) {
    final trimmed = body.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.length <= max) return trimmed;
    return '${trimmed.substring(0, max)}…';
  }
}
