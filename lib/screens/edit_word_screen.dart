// lib/screens/edit_word_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/word.dart'; // 确保导入 Word 模型
import '../providers/words_provider.dart';

class EditWordScreen extends StatefulWidget {
  final Word word; // 接收待编辑的单词对象

  const EditWordScreen({Key? key, required this.word}) : super(key: key);

  @override
  _EditWordScreenState createState() => _EditWordScreenState();
}

class _EditWordScreenState extends State<EditWordScreen> {
  late TextEditingController _wordController;
  late TextEditingController _enDefController;
  late TextEditingController _zhDefController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // 初始化控制器，填入当前单词的信息
    _wordController = TextEditingController(text: widget.word.text);
    _enDefController =
        TextEditingController(text: widget.word.definitionEn ?? '');
    _zhDefController =
        TextEditingController(text: widget.word.definitionZh ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Word'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isLoading ? null : _saveChanges, // 保存时禁用按钮
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _wordController,
              decoration: InputDecoration(
                labelText: 'Word Text',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              controller: _enDefController,
              decoration: InputDecoration(
                labelText: 'English Definition',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            SizedBox(height: 16),
            TextField(
              controller: _zhDefController,
              decoration: InputDecoration(
                labelText: 'Chinese/Japanese Definition',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            if (_isLoading) // 显示加载指示器
              Padding(
                padding: EdgeInsets.only(top: 20),
                child: LinearProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveChanges() async {
    final newWordText = _wordController.text.trim();
    final newEnDef = _enDefController.text.trim();
    final newZhDef = _zhDefController.text.trim();

    if (newWordText.isEmpty) {
      _showSnackBar('Please enter a word.');
      return;
    }
    // 定义更新后的单词对象
    final updatedWord = widget.word.copyWith(
      text: newWordText,
      definitionEn: newEnDef.isEmpty ? null : newEnDef,
      definitionZh: newZhDef.isEmpty ? null : newZhDef,
      // language 通常不应在此处修改，除非有特殊需求
      // language: widget.word.language,
    );

    final wordsProvider = context.read<WordsProvider>();

    // 检查修改后的单词是否与其他单词冲突（如果文本被修改了）
    if (newWordText.toLowerCase() != widget.word.text.toLowerCase()) {
      final exists = await wordsProvider.checkIfWordExists(
          newWordText, widget.word.language);
      if (exists) {
        _showSnackBar('A word "$newWordText" already exists in this language.');
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await wordsProvider.updateWord(updatedWord);
      if (mounted) {
        // <--- 关键：检查 mounted
        if (success) {
          _showSnackBar('Word updated successfully!');
          // 可选：延迟后返回，让用户看到成功消息
          // await Future.delayed(Duration(seconds: 1));
          // 只有在 mounted 为 true 且成功时才尝试返回
          if (mounted) {
            // 再次检查，确保 pop 时也安全
            Navigator.pop(context); // 保存成功后返回
          }
        } else {
          _showSnackBar('Failed to save changes.');
        }
      }
    } catch (e) {
      if (mounted) {
        // <--- 关键：检查 mounted
        _showSnackBar('Error saving changes: $e');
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
