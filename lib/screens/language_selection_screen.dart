// lib/screens/language_selection_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/words_provider.dart';

class LanguageSelectionScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Select Language'),
        automaticallyImplyLeading: false, // 防止出现返回箭头
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Choose the language you want to study:',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: () {
                context.read<WordsProvider>().setLanguage('en');
                Navigator.pushReplacementNamed(context, '/home');
              },
              icon: Icon(Icons.flag),
              label: Text('English'),
              style: ElevatedButton.styleFrom(minimumSize: Size(200, 50)),
            ),
            SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                context.read<WordsProvider>().setLanguage('ja'); // 假设支持日语
                Navigator.pushReplacementNamed(context, '/home');
              },
              icon: Icon(Icons.flag),
              label: Text('日本語 (Japanese)'),
              style: ElevatedButton.styleFrom(minimumSize: Size(200, 50)),
            ),
            // 可以继续添加更多语言按钮
          ],
        ),
      ),
    );
  }
}
