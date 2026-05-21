// lib/services/openai_service.dart
import 'package:dio/dio.dart';
import 'dart:convert';
import 'ai_service.dart';

class OpenAIService implements AIService {
  final String _apiKey;
  final Dio _dio;

  OpenAIService({required String apiKey})
      : _apiKey = apiKey,
        _dio = Dio() {
    _dio.options.headers['Authorization'] = 'Bearer $_apiKey';
    _dio.options.headers['Content-Type'] = 'application/json';
    _dio.options.baseUrl = 'https://api.openai.com/v1';
  }

  @override
  bool get isReady => _apiKey.isNotEmpty;

  @override
  Future<Map<String, String?>?> fetchDefinitions(String word) async {
    if (!isReady) {
      print("OpenAIService is not ready. API key might be missing.");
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
          "model": "gpt-3.5-turbo", // 或 gpt-4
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
            RegExp regExp = RegExp(r'\{.*\}', dotAll: true);
            Match? match = regExp.firstMatch(content);
            if (match != null) {
              String jsonString = match.group(0)!;
              var decodedMap = json.decode(jsonString);
              if (decodedMap is Map<String, dynamic> &&
                  decodedMap.containsKey('en') &&
                  decodedMap.containsKey('zh')) {
                print("OpenAI parsed definitions for '$word': $decodedMap");
                return {
                  'en': decodedMap['en'] as String?,
                  'zh': decodedMap['zh'] as String?,
                };
              } else {
                print("OpenAI returned invalid JSON structure: $jsonString");
              }
            } else {
              print("OpenAI response didn't contain valid JSON: $content");
            }
          }
        }
      }
    } catch (e) {
      print('Error fetching definition from OpenAI: $e');
    }
    return null;
  }
}
