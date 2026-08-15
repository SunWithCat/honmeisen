/// 从模型回复里取出第一个 JSON 对象。
/// 只做括号配对，不解读日记内容。
String extractJsonObject(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('空回复，进不了存档');
  }

  final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)```', caseSensitive: false);
  final fenced = fence.firstMatch(trimmed);
  final body = (fenced != null ? fenced.group(1)! : trimmed).trim();

  final start = body.indexOf('{');
  if (start < 0) {
    throw const FormatException('回复里没有 JSON 对象');
  }

  var depth = 0;
  var inString = false;
  var escape = false;
  for (var i = start; i < body.length; i++) {
    final ch = body[i];
    if (inString) {
      if (escape) {
        escape = false;
      } else if (ch == r'\') {
        escape = true;
      } else if (ch == '"') {
        inString = false;
      }
      continue;
    }
    if (ch == '"') {
      inString = true;
      continue;
    }
    if (ch == '{') depth += 1;
    if (ch == '}') {
      depth -= 1;
      if (depth == 0) {
        return body.substring(start, i + 1);
      }
    }
  }
  throw const FormatException('JSON 对象没有闭合');
}
