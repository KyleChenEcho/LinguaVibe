// lib/providers/words_provider.dart
import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/word.dart';
import '../services/ai_service.dart';
import '../services/openai_service.dart';
import '../services/qwen_service.dart';
import '../services/deepseek_service.dart';
// ... 导入其他服务
import 'settings_provider.dart';
import '../models/review_quality.dart'; // 导入 ReviewQuality 枚举

class WordsProvider extends ChangeNotifier {
  List<Word> _allWords = [];
  late SettingsProvider _settingsProvider;
  AIService? _activeAIService;
  String _currentLanguage = 'en'; // 默认语言
  Isar? _isar;

  // **新增：SharedPreferences 实例和存储键**
  static const String _lastSelectedLanguageKey = 'last_selected_language';
  SharedPreferences? _prefs;
  // **END 新增**

  WordsProvider(this._settingsProvider);

  String get currentLanguage => _currentLanguage;
  AIService? get activeAIService => _activeAIService;
  // 修改：根据当前语言过滤单词列表
  List<Word> get words =>
      _allWords.where((word) => word.language == _currentLanguage).toList();

  Future<void> init() async {
    await _openDB();
    // **新增：初始化 SharedPreferences 并加载上次选择的语言**
    await _initSharedPreferences();
    await loadLastSelectedLanguage(); // 在加载单词前加载语言
    await loadWordsFromDB(); // 加载所有单词
    _settingsProvider.addListener(_onSettingsChanged);
    await initServices();
  }

  Future<void> _initSharedPreferences() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<void> loadLastSelectedLanguage() async {
    if (_prefs == null) {
      print(
          "Warning: SharedPreferences not initialized when loading language.");
      return;
    }
    final savedLanguage =
        _prefs!.getString(_lastSelectedLanguageKey) ?? 'en'; // 默认为 'en'
    _currentLanguage = savedLanguage;
    print("Loaded last selected language: $_currentLanguage"); // Debug print
    // 加载对应语言的单词
    await loadWordsByLanguage(_currentLanguage);
    // 不需要 notifyListeners()，因为 loadWordsByLanguage 会调用
  }

  Future<void> _openDB() async {
    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open([WordSchema], directory: dir.path);
  }

  // 修改: 使 _onSettingsChanged 成为 Future 方法并等待 initServices
  Future<void> _onSettingsChanged() async {
    await initServices(); // 等待服务初始化完成
    notifyListeners(); // 在服务完全准备好后再通知UI
  }

  Future<void> loadWordsFromDB() async {
    if (_isar == null) return;
    _allWords = await _isar!.words.where().findAll();
    notifyListeners();
  }

  // 修改: 从 SettingsProvider 的内存状态获取值，而非异步读取存储
  Future<void> initServices() async {
    // 直接使用 SettingsProvider 的 getter，它们应该在 notifyListeners 之前就已经更新了
    final apiKey = _settingsProvider.apiKey; // 同步获取
    final serviceType = _settingsProvider.serviceType; // 同步获取

    print(
        "Initializing services. API Key: ${apiKey.isNotEmpty ? 'Set' : 'Empty'}, Service Type: $serviceType"); // Debug print

    if (apiKey.isNotEmpty) {
      // 检查同步获取的 apiKey
      switch (serviceType) {
        case 'openai':
          _activeAIService = OpenAIService(apiKey: apiKey);
          break;
        case 'deepseek':
          _activeAIService = DeepSeekService(apiKey: apiKey);
          break;
        case 'qwen':
          // 注意: getSecretKeyForService 仍然是异步的，如果它依赖于存储，可能也需要类似处理
          // 但如果 SettingsProvider 也有 secretKeys 的内存缓存，也可以改为同步获取
          final secret = await _settingsProvider
              .getSecretKeyForService('qwen'); // 这里可能仍需异步
          if (secret != null && secret.isNotEmpty) {
            _activeAIService = QwenService(apiKey: apiKey, secretKey: secret);
          } else {
            print("Qwen requires a secret key. Please configure it.");
            _activeAIService = null; // Or fall back to another service
          }
          break;
        // Add other cases...
        default:
          _activeAIService = OpenAIService(apiKey: apiKey);
      }
    } else {
      _activeAIService = null;
    }
    print(
        "Active AI Service after init: ${_activeAIService != null ? _activeAIService.runtimeType.toString() : 'null'}"); // Debug print
    // notifyListeners(); // 这个通知现在由 _onSettingsChanged 负责，或者在 init 时首次调用
  }

  // 新增：设置当前语言并刷新单词列表
  Future<void> setCurrentLanguage(String languageCode) async {
    if (_currentLanguage != languageCode) {
      _currentLanguage = languageCode;
      if (_prefs != null) {
        await _prefs!.setString(_lastSelectedLanguageKey, languageCode);
        print(
            "Saved language to SharedPreferences: $languageCode"); // Debug print
      } else {
        print("Warning: SharedPreferences not available to save language.");
      }
      // 加载对应语言的单词
      await loadWordsByLanguage(languageCode);
      notifyListeners(); // 通知 UI 更新
    }
  }

  // 新增：根据语言代码从数据库加载单词
  Future<void> loadWordsByLanguage(String languageCode) async {
    if (_isar == null) return;
    try {
      _allWords =
          await _isar!.words.filter().languageEqualTo(languageCode).findAll();
      print("Loaded ${_allWords.length} words for language: $languageCode");
    } catch (e) {
      print("Error loading words for language '$languageCode': $e");
      _allWords = []; // 确保列表清空以防显示旧数据
    }
    notifyListeners(); // 通知 UI 重建，因为 _allWords 可能已更改
  }

  Future<void> setLanguage(String languageCode) async {
    _currentLanguage = languageCode;
    notifyListeners();
  }

  Future<List<Word>> getWordsForReview(String languageCode) async {
    if (_isar == null) return [];

    final now = DateTime.now();
    print(
        "Looking for words due for review in '$languageCode' up to ${now.toIso8601String()}"); // Debug print

    try {
      // 使用 .lessThan() 和 .equalTo() 组合来实现 <=
      final wordsToReview = await _isar!.words
          .filter()
          .languageEqualTo(languageCode)
          .and()
          .nextReviewAtLessThan(now) // 找到 nextReviewAt < now 的单词
          .or() // 或者
          .nextReviewAtEqualTo(now) // 找到 nextReviewAt == now 的单词
          .findAll(); // 获取所有符合条件的单词

      print(
          "Found ${wordsToReview.length} words due for review before/including now."); // Debug print

      // 按照 nextReviewAt 升序排列，优先复习最早到期的
      wordsToReview.sort((a, b) => a.nextReviewAt!.compareTo(b.nextReviewAt!));

      return wordsToReview;
    } catch (e) {
      print("Error fetching words for review: $e"); // Debug print for errors
      return [];
    }
  }

  // --- 新增：更新单词复习状态 ---
  Future<bool> updateReviewStatus(int wordId, ReviewQuality quality) async {
    if (_isar == null) return false;

    try {
      final word = await _isar!.words.get(wordId);
      if (word == null) {
        print(
            "Error: Word with id $wordId not found for review status update.");
        return false;
      }

      final now = DateTime.now();
      var newRepetitionCount = word.repetitionCount;
      var newEaseFactor = word.easeFactor;
      var newInterval = word.interval;

      switch (quality) {
        case ReviewQuality.again: // 忘记
          newRepetitionCount = 0;
          // EF 可能略微降低
          newEaseFactor = (newEaseFactor - 0.15).clamp(1.3, double.infinity);
          newInterval = 0; // 下次复习间隔为 0，意味着尽快复习
          break;
        case ReviewQuality.hard: // 模糊记得
          // EF 略微降低
          newEaseFactor = (newEaseFactor - 0.15).clamp(1.3, double.infinity);
          if (newRepetitionCount == 0) {
            newInterval = 1; // 第一次复习，1天后
          } else if (newRepetitionCount == 1) {
            newInterval = 3; // 第二次复习，3天后 (示例)
          } else {
            newInterval = newInterval * 1.2; // 间隔增长较慢
          }
          newRepetitionCount += 1;
          break;
        case ReviewQuality.good: // 记得
          // EF 保持不变
          if (newRepetitionCount == 0) {
            newInterval = 3; // 第一次复习，3天后
          } else if (newRepetitionCount == 1) {
            newInterval = 6; // 第二次复习，6天后 (示例)
          } else {
            // SM-2 算法: interval = interval * EF
            newInterval = newInterval * newEaseFactor;
          }
          newRepetitionCount += 1;
          break;
        case ReviewQuality.easy: // 轻松记得
          // EF 增加
          newEaseFactor = newEaseFactor + 0.15;
          if (newRepetitionCount == 0) {
            newInterval = 4; // 第一次复习，4天后
          } else if (newRepetitionCount == 1) {
            newInterval = 7; // 第二次复习，7天后 (示例)
          } else {
            // SM-2 算法: interval = interval * EF * 1.3 (增加更多)
            newInterval = newInterval * newEaseFactor * 1.3;
          }
          newRepetitionCount += 1;
          break;
      }

      // 计算下次复习时间
      final newNextReviewAt = now.add(Duration(days: newInterval.floor()));

      // 创建更新后的单词对象
      final updatedWord = word.copyWith(
        repetitionCount: newRepetitionCount,
        easeFactor: newEaseFactor,
        interval: newInterval,
        lastReviewedAt: now,
        nextReviewAt: newNextReviewAt,
      );

      // 保存到数据库
      await _isar!.writeTxn(() async {
        await _isar!.words.put(updatedWord);
      });

      // 更新内存中的 _allWords 列表
      int index = _allWords.indexWhere((w) => w.id == wordId);
      if (index != -1) {
        _allWords[index] = updatedWord;
        notifyListeners(); // 通知 UI 更新
      }

      print(
          "Updated review status for word '${updatedWord.text}'. Next review: ${updatedWord.nextReviewAt}");
      return true;
    } catch (e) {
      print("Error updating review status for word id $wordId: $e");
      return false;
    }
  }
  // --- END 新增方法 ---

// 修改：检查单词是否已存在
  Future<bool> checkIfWordExists(String text, String language) async {
    if (_isar == null) return false;
    try {
      // 使用 filter 查询是否存在相同 text 和 language 的单词
      final existingWord = await _isar!.words
          .filter()
          .textEqualTo(text)
          .and()
          .languageEqualTo(language)
          .findFirst(); // findFirst 返回第一个匹配项或 null

      return existingWord != null; // 如果找到了，说明存在，返回 true
    } catch (e) {
      print("Error checking if word exists: $e");
      return false; // 发生错误时，假设不存在，返回 false
    }
  }

  Future<bool> updateWord(Word word) async {
    if (_isar == null) return false;
    // 确保 word.id 不为 null
    if (word.id == null) {
      print("Error: Cannot delete Word with null id: ${word.text}");
      return false;
    }
    try {
      await _isar!.writeTxn(() async {
        // put 操作会根据 word.id 更新数据库中的记录
        await _isar!.words.put(word);
      });
      // 更新内存中的 _allWords 列表
      int index = _allWords.indexWhere((w) => w.id == word.id);
      if (index != -1) {
        _allWords[index] = word;
        notifyListeners(); // 通知 UI 更新
      }
      return true;
    } catch (e) {
      print("Error updating word in DB: $e");
      return false;
    }
  }

  // 修改 addWordWithDefinitions 以设置 createdAt
  Future<bool> addWordWithDefinitions(
      String text, String? enDef, String? zhDef) async {
    final newWord = Word(
      text: text,
      definitionEn: enDef,
      definitionZh: zhDef,
      language: _currentLanguage, // 使用当前设置的语言
      createdAt: DateTime.now(), // 设置创建时间
      // Note: The Word constructor will automatically initialize
      // lastReviewedAt, interval, easeFactor, repetitionCount, and nextReviewAt
      // based on the logic defined in its constructor.
    );

    return await _saveWord(newWord);
  }

  Future<bool> addWord(String text) async {
    // 检查 activeAIService 是否存在
    if (activeAIService == null) {
      print(
          "Cannot add word. No active AI service. API Key Configured: ${_settingsProvider.isAIConfigured}, Active Service: ${activeAIService?.runtimeType}");
      return false; // 或者抛出异常
    }
    Map<String, String?>? definitions =
        await activeAIService?.fetchDefinitions(text);
    return addWordWithDefinitions(text, definitions?['en'], definitions?['zh']);
  }

  Future<bool> _saveWord(Word word) async {
    if (_isar == null) return false;
    try {
      await _isar!.writeTxn(() async {
        await _isar!.words.put(word);
      });
      // 注意：这里也需要更新 _allWords 列表，否则 UI 不会立即看到新单词
      // 如果当前添加的语言与显示的语言相同，则添加到列表
      if (word.language == _currentLanguage) {
        _allWords.add(word);
        notifyListeners(); // 通知 UI 更新
      }
      return true;
    } catch (e) {
      print("Error saving word to DB: $e");
      return false;
    }
  }

  Future<bool> deleteWord(Word word) async {
    if (_isar == null) return false;
    // 确保 word.id 不为 null
    if (word.id == null) {
      print("Error: Cannot update Word with null id: ${word.text}");
      return false;
    }
    try {
      // 必须在 writeTxn 事务中执行删除操作
      final success = await _isar!.writeTxn(() async {
        // 使用 word.id 进行删除，返回 bool 值
        return await _isar!.words.delete(word.id!);
      });

      // success 为 true 表示数据库删除成功，false 表示未找到记录
      if (success) {
        // 如果数据库删除成功，同步更新内存中的列表
        _allWords.remove(word);
        notifyListeners(); // 通知 UI 更新
        print(
            "Successfully deleted word with id ${word.id} from DB and UI list."); // 调试日志
      } else {
        print(
            "Warning: deleteWord found no record with id ${word.id} in DB. Attempting to remove from UI list anyway.");
        // 即使数据库没有找到记录，也尝试从内存中移除（以防万一内存列表和数据库不一致）
        _allWords.remove(word);
        notifyListeners(); // 通知 UI 更新
      }

      return success;
    } catch (e) {
      print("Error deleting word from DB: $e"); // 打印错误日志
      return false; // 返回 false 表示操作失败
    }
  }

  @override
  void dispose() {
    _settingsProvider.removeListener(_onSettingsChanged);
    _isar?.close();
    super.dispose();
  }
}
