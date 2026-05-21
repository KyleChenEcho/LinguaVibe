// lib/services/qwen_service.dart
import 'package:dio/dio.dart';
import 'dart:convert';
import 'dart:core';
import 'package:crypto/crypto.dart'; // Add this dependency: flutter pub add crypto
import 'ai_service.dart';

class QwenService implements AIService {
  final String _apiKey;
  final String _secretKey;
  final Dio _dio;

  QwenService({required String apiKey, required String secretKey})
      : _apiKey = apiKey,
        _secretKey = secretKey,
        _dio = Dio() {
    // 不在此处设置通用 headers，因为 Qwen 需要动态签名
    _dio.options.baseUrl = 'https://dashscope.aliyuncs.com/api/v1';
  }

  @override
  bool get isReady => _apiKey.isNotEmpty && _secretKey.isNotEmpty;

  @override
  Future<Map<String, String?>?> fetchDefinitions(String word) async {
    if (!isReady) {
      print(
          "QwenService is not ready. API key or Secret key might be missing.");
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

      final timestamp = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      final date =
          DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true)
              .toIso8601String()
              .substring(0, 10);

      final payload = {
        "model": "qwen-max",
        "input": {
          "messages": [
            {"role": "user", "content": prompt}
          ]
        },
        "parameters": {"temperature": 0.7}
      };

      // 1. Construct the signature string
      final signatureString =
          _constructSignatureString(date, json.encode(payload));

      // 2. Sign the string using HMAC-SHA256
      final signature = _signString(signatureString, _secretKey);

      // 3. Set up headers with signature
      final headers = {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
        'X-DashScope-Signature': signature,
        'X-DashScope-Date': date,
        'Timestamp': timestamp.toString(),
        'Accept': 'application/json',
      };

      // 4. Make the request
      final response = await _dio.post(
        '/services/aigc/text-generation/generation',
        data: payload,
        options: Options(headers: headers),
      );

      if (response.data != null) {
        final output = response.data['output'] as Map<String, dynamic>?;
        if (output != null) {
          final text = output['text'] as String?;
          if (text != null) {
            // Extract JSON part from response text
            RegExp regExp = RegExp(r'\{.*\}', dotAll: true);
            Match? match = regExp.firstMatch(text);
            if (match != null) {
              String jsonString = match.group(0)!;
              var decodedMap = json.decode(jsonString);
              if (decodedMap is Map<String, dynamic> &&
                  decodedMap.containsKey('en') &&
                  decodedMap.containsKey('zh')) {
                print("Qwen parsed definitions for '$word': $decodedMap");
                return {
                  'en': decodedMap['en'] as String?,
                  'zh': decodedMap['zh'] as String?,
                };
              } else {
                print(
                    "Qwen returned invalid JSON structure in text: $jsonString");
              }
            } else {
              print("Qwen response text didn't contain valid JSON: $text");
            }
          }
        }
      }
    } catch (e) {
      print('Error fetching definition from Qwen: $e');
    }
    return null;
  }

  String _constructSignatureString(String date, String body) {
    // Example signature string construction (this is a simplified version, refer to official docs for exact format)
    // The actual format depends on the specific Qwen API endpoint requirements.
    // This example assumes a POST request.
    return 'POST\napplication/json\n$body\nx-dashscope-date:$date\n/v1/services/aigc/text-generation/generation';
  }

  String _signString(String stringToSign, String secretKey) {
    final key = utf8.encode(secretKey);
    final hmacSha256 = Hmac(sha256, key);
    final digest = hmacSha256.convert(utf8.encode(stringToSign));
    return base64Encode(digest.bytes);
  }
}
