// lib/services/ai_service.dart
abstract class AIService {
  bool get isReady;
  Future<Map<String, String?>?> fetchDefinitions(String word);
}
