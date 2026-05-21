// lib/providers/settings_provider.dart
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  static const String _apiKeyKey = 'api_key';
  static const String _serviceTypeKey = 'service_type';
  static const String _qwenSecretKeyPref = 'qwen_secret_key';

  String _apiKey = '';
  String _serviceType = 'openai'; // 默认服务
  String _qwenSecretKey = '';

  // Getter for in-memory value
  String get apiKey => _apiKey;
  String get serviceType => _serviceType;
  String get qwenSecretKey => _qwenSecretKey;

  // 修改：检查 AI 是否已配置，考虑服务类型和所需凭据
  bool get isAIConfigured {
    if (_apiKey.isEmpty) {
      return false; // API Key 是必需的
    }
    // 根据当前服务类型检查额外的凭据
    switch (_serviceType.toLowerCase()) {
      case 'qwen':
        // Qwen 需要 API Key 和 Secret Key
        return _qwenSecretKey.isNotEmpty;
      case 'openai': // 或其他只需要 API Key 的服务
      case 'deepseek': // 假设 DeepSeek 也只需要 API Key
        // 这些服务只需要 API Key
        return true;
      default:
        // 未知服务类型，默认只检查 API Key
        return true;
    }
  }

  // (保持其余方法不变)

  Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiKeyKey);
  }

  Future<String> getServiceType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_serviceTypeKey) ?? 'openai';
  }

  Future<String?> getSecretKeyForService(String serviceType) async {
    final prefs = await SharedPreferences.getInstance();
    switch (serviceType.toLowerCase()) {
      case 'qwen':
        return prefs.getString(_qwenSecretKeyPref);
      default:
        return null;
    }
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _apiKey = prefs.getString(_apiKeyKey) ?? '';
    _serviceType = prefs.getString(_serviceTypeKey) ?? 'openai';
    _qwenSecretKey = prefs.getString(_qwenSecretKeyPref) ?? '';
    notifyListeners();
  }

  Future<void> saveApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyKey, apiKey);
    _apiKey = apiKey;
    notifyListeners();
  }

  Future<void> saveServiceType(String serviceType) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serviceTypeKey, serviceType);
    _serviceType = serviceType;
    notifyListeners();
  }

  Future<void> saveSecretKeyForService(
      String serviceType, String secretKey) async {
    final prefs = await SharedPreferences.getInstance();
    switch (serviceType.toLowerCase()) {
      case 'qwen':
        await prefs.setString(_qwenSecretKeyPref, secretKey);
        _qwenSecretKey = secretKey;
        break;
      default:
        break;
    }
    notifyListeners();
  }
}
