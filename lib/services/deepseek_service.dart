// lib/services/deepseek_service.dart
import 'package:dio/dio.dart';
import 'dart:convert';
import 'ai_service.dart';

class DeepSeekService implements AIService {
  final String _apiKey;
  final Dio _dio;

  DeepSeekService({required String apiKey})
      : _apiKey = apiKey,
        _dio = Dio() {
    _dio.options.headers['Authorization'] = 'Bearer $_apiKey';
    _dio.options.headers['Content-Type'] = 'application/json';
    // DeepSeek API 通常使用这个 URL，具体请参考官方文档
    _dio.options.baseUrl = 'https://api.deepseek.com/v1';
  }

  @override
  bool get isReady => _apiKey.isNotEmpty;

  @override
  Future<Map<String, String?>?> fetchDefinitions(String word) async {
    if (!isReady) {
      print("DeepSeekService is not ready. API key might be missing.");
      return null;
    }

    try {
      final escapedWord = word.replaceAll('"', r'\"');
      final prompt = '''
Define the English word "$escapedWord" in both English and Chinese.
Provide the definition in the following JSON format:
{"en": "English definition here", "zh": "中文定义在这里"}
Do not include any other text or markdown formatting.
Just return the JSON object.
Example for word "example":
{"en": "a thing characteristic of its kind or illustrating a rule", "zh": "一个同类事物的代表或说明规则的事物"}
Now define: "$escapedWord"
''';

      final response = await _dio.post(
        '/chat/completions',
        data: {
          "model": "deepseek-chat", // 使用 DeepSeek 的聊天模型
          "messages": [
            {"role": "user", "content": prompt}
          ],
          "temperature": 0.7,
        },
      );

      if (response.data != null) {
        final choices = response.data['choices'] as List?;
        if (choices != null && choices.isNotEmpty) {
          final content = choices[0]['message']['content'] as String?;
          if (content != null) {
            // 提取 JSON 部分
            RegExp regExp = RegExp(r'\{.*\}', dotAll: true);
            Match? match = regExp.firstMatch(content);
            if (match != null) {
              String jsonString = match.group(0)!;
              var decodedMap = json.decode(jsonString);
              if (decodedMap is Map<String, dynamic> &&
                  decodedMap.containsKey('en') &&
                  decodedMap.containsKey('zh')) {
                print("DeepSeek parsed definitions for '$word': $decodedMap");
                return {
                  'en': decodedMap['en'] as String?,
                  'zh': decodedMap['zh'] as String?,
                };
              } else {
                print("DeepSeek returned invalid JSON structure: $jsonString");
              }
            } else {
              print("DeepSeek response didn't contain valid JSON: $content");
            }
          }
        }
      }
    } catch (e) {
      print('Error fetching definition from DeepSeek: $e');
    }
    return null;
  }
}
