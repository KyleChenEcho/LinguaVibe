// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'lib/providers/settings_provider.dart';
import 'lib/providers/words_provider.dart';
import 'lib/screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settingsProvider = SettingsProvider();
  await settingsProvider.init();

  final wordsProvider = WordsProvider(settingsProvider);
  await wordsProvider.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsProvider),
        ChangeNotifierProvider.value(value: wordsProvider),
      ],
      child: const MyApp(), // 修复 prefer_const_constructors
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key}); // 添加 {super.key} 参数

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LinguaVibe',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const HomeScreen(), // 修复 prefer_const_constructors
    );
  }
}
