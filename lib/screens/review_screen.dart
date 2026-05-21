// lib/screens/review_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/words_provider.dart';
import '../models/word.dart';
import '../widgets/review_card.dart';
import '../models/review_quality.dart';

class ReviewScreen extends StatefulWidget {
  static const routeName = '/review';

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late Future<List<Word>> _wordsToReviewFuture;
  late PageController _pageController;
  int _currentPageIndex = 0;
  bool _isCompleted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wordsProvider = Provider.of<WordsProvider>(context, listen: false);
    _wordsToReviewFuture =
        wordsProvider.getWordsForReview(wordsProvider.currentLanguage);
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentPageIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handleQualitySelect(ReviewQuality quality) async {
    // 检查当前索引是否有效，并且 _fetchedWords 列表不为空
    if (_currentPageIndex >= 0 &&
        _currentPageIndex < _fetchedWords.length &&
        _fetchedWords.isNotEmpty) {
      final currentWord = _fetchedWords[_currentPageIndex];
      final wordsProvider = Provider.of<WordsProvider>(context, listen: false);

      print(
          "DEBUG: _handleQualitySelect called for word: ${currentWord.text}, quality: $quality, id: ${currentWord.id}"); // Debug log

      // 确保 word.id 不为 null
      if (currentWord.id != null) {
        // 调用 WordsProvider 更新单词状态
        bool success =
            await wordsProvider.updateReviewStatus(currentWord.id!, quality);

        if (success) {
          print(
              "DEBUG: Successfully updated review status for word: ${currentWord.text}, Quality: $quality");
          // Optional: Update the local _fetchedWords list if necessary, though the provider should notify listeners
          // and rebuild dependent widgets.
        } else {
          print(
              "ERROR: Failed to update review status for word: ${currentWord.text}, Quality: $quality, ID: ${currentWord.id}");
        }
      } else {
        print(
            "ERROR: Attempting to update review status for word with null ID: ${currentWord.text}");
      }
    } else {
      print(
          "WARNING: _handleQualitySelect called with invalid index ($_currentPageIndex) or empty list.");
    }
  }

  void _moveToNextCard() {
    // 检查列表长度和索引是否有效，防止越界
    if (_fetchedWords.isNotEmpty &&
        _currentPageIndex < _fetchedWords.length - 1) {
      // 1. 先更新状态（索引）
      setState(() {
        _currentPageIndex++;
        _isCompleted = false; // 确保完成状态被重置
      });

      // 2. 使用 addPostFrameCallback 确保在下一帧安全地执行动画
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        // 3. 在回调中再次检查 mounted，确保 State 仍然活跃
        if (mounted) {
          try {
            // 4. 执行页面切换动画
            _pageController.animateToPage(
              _currentPageIndex,
              duration: Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          } catch (e) {
            // 5. 添加异常捕获，以防万一
            debugPrint("Error during animateToPage in _moveToNextCard: $e");
          }
        }
      });
    } else if (_fetchedWords.isNotEmpty &&
        _currentPageIndex >= _fetchedWords.length - 1) {
      // 确保是在列表不为空且确实到达末尾时才标记完成
      setState(() {
        _isCompleted = true;
      });
    }
    // 如果 _fetchedWords 为空，则什么都不做
  }

  void _moveToPreviousCard() {
    if (_currentPageIndex > 0) {
      // 检查索引有效性
      // 1. 先更新状态（索引）
      setState(() {
        _currentPageIndex--;
        _isCompleted = false; // 确保完成状态被重置
      });

      // 2. 使用 addPostFrameCallback 确保在下一帧安全地执行动画
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        // 3. 在回调中再次检查 mounted，确保 State 仍然活跃
        if (mounted) {
          try {
            // 4. 执行页面切换动画
            _pageController.animateToPage(
              _currentPageIndex,
              duration: Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          } catch (e) {
            // 5. 添加异常捕获，以防万一
            debugPrint("Error during animateToPage in _moveToPreviousCard: $e");
          }
        }
      });
    }
  }

  List<Word> _fetchedWords = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<List<Word>>(
          future: _wordsToReviewFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Text('Review Words');
            } else if (snapshot.hasError) {
              return Text('Review Words (Error)');
            } else {
              final words = snapshot.data ?? [];
              _fetchedWords = words;

              if (words.isNotEmpty) {
                // 检查当前索引是否超出新列表的范围
                if (_currentPageIndex >= words.length) {
                  WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                    if (mounted) {
                      setState(() {
                        // 修正索引，例如跳转到最后一个有效单词
                        _currentPageIndex = words.length - 1;
                        // 不重置 _isCompleted，因为它与当前加载的数据批次相关
                        // _isCompleted = false; // 移除这行
                      });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && words.isNotEmpty) {
                          try {
                            // 确保 PageView 已经有机会重建
                            _pageController.jumpToPage(_currentPageIndex);
                            debugPrint(
                                "Jumped to corrected page index $_currentPageIndex after data change.");
                          } catch (e) {
                            debugPrint(
                                "Error jumping to corrected page after data change: $e");
                          }
                        }
                      });
                    }
                  });
                }
              } else {
                // ... 原有的 words.isEmpty 的处理逻辑 ...
                WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                  if (mounted) {
                    // 确保在更新状态时组件仍然挂载
                    setState(() {
                      _currentPageIndex = 0;
                      _isCompleted = false;
                      // 注意：这里也不应该调用 _pageController.jumpToPage，因为 words.isEmpty 时 PageView 不在树中
                      // _pageController.jumpToPage(0);
                    });
                  }
                });
              }

              return Text('Review Words (${words.length})');
            }
          },
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {
              final wordsProvider =
                  Provider.of<WordsProvider>(context, listen: false);
              // 调用 setState 触发重建，获取新的 Future
              setState(() {
                _wordsToReviewFuture = wordsProvider
                    .getWordsForReview(wordsProvider.currentLanguage);
                // 不在此处重置状态，由 FutureBuilder 完成后处理
              });
            },
          )
        ],
      ),
      body: FutureBuilder<List<Word>>(
        future: _wordsToReviewFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
                child: Text('Error loading words: ${snapshot.error}'));
          } else {
            final words = snapshot.data ?? [];
            _fetchedWords = words;

            if (words.isNotEmpty && _isCompleted) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, size: 100, color: Colors.green),
                    SizedBox(height: 20),
                    Text(
                      'Congratulations!',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(color: Colors.green),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      'You have reviewed all the words for now.',
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Go Back'),
                    ),
                  ],
                ),
              );
            }

            if (words.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_outline,
                        size: 100, color: Colors.green),
                    SizedBox(height: 20),
                    Text(
                      'No words to review for this language today!',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    Text('Great job! Come back tomorrow.'),
                    SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Go Back And Add Words To Review'),
                    ),
                  ],
                ),
              );
            }

            // 确保在 words 不为空时才渲染 PageView
            assert(words.isNotEmpty, "Words list should not be empty here");
            assert(_currentPageIndex >= 0 && _currentPageIndex < words.length,
                "CurrentPageIndex ($_currentPageIndex) must be valid for words length (${words.length})");

            return PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                // 监听滑动导致的页面变化
                // 确保在未完成状态下才更新索引
                // 直接在 onPageChanged 回调中更新状态通常是安全的
                if (!_isCompleted && mounted) {
                  // 添加 mounted 检查，双重保险
                  setState(() {
                    _currentPageIndex = index;
                  });
                }
              },
              itemCount: words.length,
              itemBuilder: (context, index) {
                if (index < 0 || index >= words.length) {
                  debugPrint(
                      "ERROR: Index $index is out of bounds for list length ${words.length}");
                  return Container(
                    child: Center(child: Text("Data Error")),
                  );
                }
                final word = words[index];
                return ReviewCard(
                  key: ValueKey(word.id),
                  word: word,
                  onNext: _moveToNextCard,
                  onPrevious: _moveToPreviousCard,
                  onQualitySelect: _handleQualitySelect,
                );
              },
            );
          }
        },
      ),
    );
  }
}
