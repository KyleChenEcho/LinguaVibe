// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/words_provider.dart';
import 'settings_screen.dart'; // 假设你有这个屏幕
import 'edit_word_screen.dart'; // 新增：导入编辑页面
import 'review_screen.dart'; // 新增：导入复习页面

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settingsProvider = context.watch<SettingsProvider>();
    final wordsProvider = context.watch<WordsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('LinguaVibe'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.language),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'en',
                child: const Text('English'),
              ),
              PopupMenuItem(
                value: 'ja',
                child: const Text('日本語'),
              ),
              // Add more languages as needed
            ],
            onSelected: (languageCode) {
              wordsProvider.setCurrentLanguage(languageCode);
            },
          ),
          // --- 添加复习按钮 ---
          IconButton(
            icon: const Icon(Icons.replay), // 选择一个合适的图标
            onPressed: () {
              // 导航到 ReviewScreen
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ReviewScreen()),
              );
              // 或者使用命名路由 (如果你设置了)
              // Navigator.pushNamed(context, ReviewScreen.routeName);
            },
            tooltip: 'Review Words', // 可选：添加工具提示
          ),
          // --- 按钮添加结束 ---
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => SettingsScreen()),
              );
            },
          ),
        ],
      ),
      // ... (body 和 floatingActionButton 保持不变)
      body: Column(
        children: [
          ListTile(
            title: const Text('AI Status'),
            subtitle: Text(settingsProvider.isAIConfigured
                ? 'Configured'
                : 'Not Configured'),
          ),
          ListTile(
            title: const Text('Current Language'),
            subtitle: Text(wordsProvider.currentLanguage),
          ),
          Expanded(
            child: Consumer<WordsProvider>(
              builder: (context, wordsProvider, child) {
                if (wordsProvider.words.isEmpty) {
                  return const Center(child: Text('No words yet.'));
                }
                return ListView.builder(
                  itemCount: wordsProvider.words.length,
                  itemBuilder: (context, index) {
                    final word = wordsProvider.words[index];
                    return Card(
                      child: ListTile(
                        leading: IconButton(
                          // 新增：编辑按钮
                          icon: const Icon(Icons.edit),
                          onPressed: () {
                            // 导航到编辑页面，传递当前单词对象
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    EditWordScreen(word: word),
                              ),
                            );
                          },
                        ),
                        title: Text(word.text),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (word.definitionEn != null)
                              Text('EN: ${word.definitionEn!}'),
                            if (word.definitionZh != null)
                              Text('ZH: ${word.definitionZh!}'),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () async {
                            final success =
                                await wordsProvider.deleteWord(word);
                            if (!success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Failed to delete word.')),
                              );
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: settingsProvider.isAIConfigured
          ? FloatingActionButton(
              onPressed: () async {
                _showAddWordDialog(context);
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Future<void> _showAddWordDialog(BuildContext context) async {
    final TextEditingController controller = TextEditingController();
    final wordsProvider = context.read<WordsProvider>();
    final settingsProvider = context.read<SettingsProvider>();

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Add New Word'),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(hintText: "Enter word..."),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Add'),
              onPressed: () async {
                String wordText = controller.text.trim();
                if (wordText.isNotEmpty) {
                  final aiService = wordsProvider.activeAIService;
                  if (aiService == null || !settingsProvider.isAIConfigured) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Please configure AI first.')),
                    );
                    return;
                  }

                  final exists = await wordsProvider.checkIfWordExists(
                      wordText, wordsProvider.currentLanguage);
                  if (exists) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              'Word "$wordText" already exists in this language.')),
                    );
                    return;
                  }

                  final success = await wordsProvider.addWord(wordText);
                  if (success) {
                    // Optional: Show success message
                    // ScaffoldMessenger.of(context).showSnackBar(
                    //   SnackBar(content: Text('Word added successfully!')),
                    // );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              'Failed to add word. Check configuration or network.')),
                    );
                  }
                }
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}
