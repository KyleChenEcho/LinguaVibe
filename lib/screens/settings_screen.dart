// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends StatefulWidget {
  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _secretKeyController =
      TextEditingController(); // 新增 secret key 控制器
  String _selectedService = 'openai'; // 默认值

  @override
  void initState() {
    super.initState();
    // 初始化控制器和下拉菜单
    _loadCurrentSettings();
  }

  Future<void> _loadCurrentSettings() async {
    final settingsProvider = context.read<SettingsProvider>();
    final apiKey = await settingsProvider.getApiKey();
    final serviceType = await settingsProvider.getServiceType();
    // 加载 Qwen 的 secret key
    final secretKey = await settingsProvider.getSecretKeyForService('qwen');

    if (mounted) {
      // 确保 widget 仍在 UI 树中
      setState(() {
        _apiKeyController.text = apiKey ?? '';
        _selectedService = serviceType ?? 'openai';
        // 如果服务是 Qwen，则加载对应的 secret key
        if (_selectedService == 'qwen' && secretKey != null) {
          _secretKeyController.text = secretKey;
        } else {
          _secretKeyController.text = ''; // 清空，避免残留
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsProvider = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: Text('Settings')),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'API Configuration',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedService,
              decoration: InputDecoration(labelText: 'AI Service Provider'),
              items: [
                DropdownMenuItem(child: Text('OpenAI'), value: 'openai'),
                DropdownMenuItem(child: Text('Qwen'), value: 'qwen'),
                // DropdownMenuItem(child: Text('Claude Proxy'), value: 'claude'),
                // Add more services here
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedService = value;
                    // 如果切换到非 Qwen 服务，清空 secret key 输入框
                    if (value != 'qwen') {
                      _secretKeyController.clear();
                    }
                  });
                }
              },
            ),
            SizedBox(height: 16),
            TextField(
              controller: _apiKeyController,
              decoration: InputDecoration(
                labelText: 'API Key',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            // 新增: 根据服务类型显示 Secret Key 输入框
            Visibility(
              visible: _selectedService == 'qwen',
              child: Column(
                children: [
                  SizedBox(height: 16), // 为新增的输入框添加间距
                  TextField(
                    controller: _secretKeyController,
                    decoration: InputDecoration(
                      labelText: 'Secret Key (for Qwen)', // 标签明确指出用途
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true, // 通常密钥也需要隐藏
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                final apiKey = _apiKeyController.text.trim();
                if (apiKey.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Please enter an API key.')),
                  );
                  return;
                }

                // 检查 Qwen 服务是否需要 Secret Key
                if (_selectedService == 'qwen') {
                  final secretKey = _secretKeyController.text.trim();
                  if (secretKey.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('Please enter a Secret Key for Qwen.')),
                    );
                    return;
                  }
                  // 保存 Qwen 的 API Key 和 Secret Key
                  await context.read<SettingsProvider>().saveApiKey(apiKey);
                  await context
                      .read<SettingsProvider>()
                      .saveSecretKeyForService('qwen', secretKey);
                } else {
                  // 保存其他服务的 API Key
                  await context.read<SettingsProvider>().saveApiKey(apiKey);
                  // 可选：如果切换服务类型，清除旧的特定密钥
                  // await context.read<SettingsProvider>().removeSecretKeyForService('qwen'); // 如果有移除方法
                }

                await context
                    .read<SettingsProvider>()
                    .saveServiceType(_selectedService);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Settings saved!')),
                );
              },
              child: Text('Save Settings'),
            ),
            SizedBox(height: 20),
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Status:',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                        'AI Configured: ${settingsProvider.isAIConfigured ? "Yes" : "No"}'),
                    Text(
                        'Current Service: ${settingsProvider.serviceType ?? "Not Set"}'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _secretKeyController.dispose(); // 新增: 释放 secret key 控制器
    super.dispose();
  }
}
