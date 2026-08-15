import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/models/save_models.dart';

class LlmException implements Exception {
  LlmException(this.message);
  final String message;

  @override
  String toString() => message;
}

class LlmClient {
  LlmClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;

  Future<String> complete({
    required LlmSettings settings,
    required String system,
    required String user,
  }) async {
    if (!settings.isConfigured) {
      throw LlmException('还没有写下 API Key');
    }
    final uri = Uri.parse(_join(settings.apiBase, 'chat/completions'));
    final response = await _http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${settings.apiKey.trim()}',
          },
          body: jsonEncode({
            'model': settings.model.trim(),
            'temperature': 0.8,
            'messages': [
              {'role': 'system', 'content': system},
              {'role': 'user', 'content': user},
            ],
          }),
        )
        .timeout(const Duration(seconds: 90));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw LlmException('HTTP ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw LlmException('回复不是对象');
    }
    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      throw LlmException('没有 choices');
    }
    final first = choices.first;
    if (first is! Map) {
      throw LlmException('choice 格式不对');
    }
    final message = first['message'];
    if (message is! Map) {
      throw LlmException('message 格式不对');
    }
    final content = message['content']?.toString() ?? '';
    if (content.trim().isEmpty) {
      throw LlmException('模型没有写出正文');
    }
    return content;
  }

  String _join(String base, String path) {
    final trimmed = base.trim();
    if (trimmed.isEmpty) {
      throw LlmException('API Base 是空的');
    }
    final withoutSlash = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    return '$withoutSlash/$path';
  }
}
