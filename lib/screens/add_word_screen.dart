// lib/screens/add_word_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/words_provider.dart';

class AddWordScreen extends StatefulWidget {
  @override
  _AddWordScreenState createState() => _AddWordScreenState();
}

class _AddWordScreenState extends State<AddWordScreen> {
  final TextEditingController _wordController = TextEditingController();
  final TextEditingController _enDefController = TextEditingController();
  final TextEditingController _zhDefController = TextEditingController();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final wordsProvider = context.watch<WordsProvider>();
    final aiIsReady = wordsProvider.activeAIService?.isReady ?? false;

    return Scaffold(
      appBar: AppBar(title: Text('Add New Word')),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _wordController,
              decoration: InputDecoration(
                labelText: 'Enter Word',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              controller: _enDefController,
              decoration: InputDecoration(
                labelText: 'English Definition (Manual)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            SizedBox(height: 16),
            TextField(
              controller: _zhDefController,
              decoration: InputDecoration(
                labelText: 'Chinese/Japanese Definition (Manual)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: aiIsReady && !_isLoading
                  ? _fetchDefinitions
                  : null, // AI 未准备好或加载中时禁用
              child: _isLoading
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('Fetch Definitions (AI)'),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: _addWordManually,
              child: Text('Add Word (Manual)'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _fetchDefinitions() async {
    final wordText = _wordController.text.trim();
    final wordsProvider = context.read<WordsProvider>(); // 获取 provider 实例

    if (wordText.isEmpty) {
      _showSnackBar('Please enter a word.');
      return;
    }

    // --- 新增: 检查单词是否已存在 ---
    final exists = await wordsProvider.checkIfWordExists(
        wordText, wordsProvider.currentLanguage);
    if (exists) {
      _showSnackBar(
          'Word "$wordText" already exists in the current language (${wordsProvider.currentLanguage}).');
      return; // 提前返回，不执行后续逻辑
    }
    // --- 新增结束 ---

    setState(() {
      _isLoading = true;
      _enDefController.clear();
      _zhDefController.clear();
    });

    try {
      final definitions =
          await wordsProvider.activeAIService?.fetchDefinitions(wordText);

      if (mounted) {
        // <--- 关键：检查 mounted
        // 检查 widget 是否还在 UI 树中
        if (definitions != null) {
          _enDefController.text = definitions['en'] ?? '';
          _zhDefController.text = definitions['zh'] ?? '';
        } else {
          _showSnackBar('Failed to fetch definitions.');
        }
      }
    } catch (e) {
      if (mounted) {
        // <--- 关键：检查 mounted
        _showSnackBar('Error fetching definitions: $e');
      }
    } finally {
      if (mounted) {
        // <--- 关键：检查 mounted
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _addWordManually() async {
    // 改为 async
    final wordText = _wordController.text.trim();
    final enDef = _enDefController.text.trim();
    final zhDef = _zhDefController.text.trim();
    final wordsProvider = context.read<WordsProvider>(); // 获取 provider 实例

    if (wordText.isEmpty) {
      _showSnackBar('Please enter a word.');
      return;
    }
    if (enDef.isEmpty && zhDef.isEmpty) {
      _showSnackBar('Please provide at least one definition.');
      return;
    }

    // --- 新增: 检查单词是否已存在 ---
    final exists = await wordsProvider.checkIfWordExists(
        wordText, wordsProvider.currentLanguage);
    if (exists) {
      _showSnackBar(
          'Word "$wordText" already exists in the current language (${wordsProvider.currentLanguage}).');
      return; // 提前返回，不执行后续逻辑
    }
    // --- 新增结束 ---

    // 调用 WordsProvider 添加单词，使用当前语言
    final success = await wordsProvider.addWordWithDefinitions(
      wordText,
      enDef.isEmpty ? null : enDef,
      zhDef.isEmpty ? null : zhDef,
    );

    if (mounted) {
      // <--- 关键：检查 mounted
      if (success) {
        _showSnackBar('Word added successfully!');
        // 只有在 mounted 为 true 且成功时才尝试返回
        if (mounted) {
          // 再次检查，确保 pop 时也安全
          Navigator.pop(context);
        }
      } else {
        _showSnackBar('Failed to add word to database.');
      }
    }
  }

  void _showSnackBar(String message) {
    // 检查 mounted before showing snackbar
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  void dispose() {
    _wordController.dispose();
    _enDefController.dispose();
    _zhDefController.dispose();
    super.dispose();
  }
}
