// lib/widgets/review_card.dart
import 'package:flutter/material.dart';
import '../models/word.dart';
import '../models/review_quality.dart';

class ReviewCard extends StatefulWidget {
  final Word word;
  // 新增回调，用于传递用户的选择
  final Function(ReviewQuality)? onQualitySelect;
  // 可选回调，用于通知父组件继续下一个单词
  final VoidCallback? onNext;
  // 新增回调，用于通知父组件返回上一个单词
  final VoidCallback? onPrevious;

  const ReviewCard({
    Key? key,
    required this.word,
    this.onQualitySelect,
    this.onNext,
    this.onPrevious, // 添加 onPrevious 回调
  }) : super(key: key);

  @override
  State<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<ReviewCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _frontRotation;
  late Animation<double> _backRotation;
  bool _isFlipped = false;
  // 添加一个标志，表示用户是否已做出选择
  bool _hasSelection = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 500), // 翻转动画持续时间
      vsync: this,
    );

    // 前面旋转动画 (0度 -> -180度)
    _frontRotation = TweenSequence([
      TweenSequenceItem(
        tween:
            Tween(begin: 0.0, end: 0.5).chain(CurveTween(curve: Curves.easeIn)),
        weight: 50.0,
      ),
      TweenSequenceItem(
        tween: ConstantTween(0.5),
        weight: 50.0,
      ),
    ]).animate(_controller);

    // 背面旋转动画 (-180度 -> -360度) - 这里我们简化为 -180度 -> 0度
    _backRotation = TweenSequence([
      TweenSequenceItem(
        tween: ConstantTween(-0.5), // 初始状态 -180度
        weight: 50.0,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -0.5, end: -1.0).chain(
            CurveTween(curve: Curves.easeOut)), // -180度 -> -360度 (相当于 0度)
        weight: 50.0,
      ),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _flipCard() {
    // 只有在未选择且是正面时才能翻转
    if (!_hasSelection && mounted) {
      setState(() {
        _isFlipped = !_isFlipped;
      });
      if (_isFlipped) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  // 处理用户选择
  void _handleQualitySelect(ReviewQuality quality) {
    // 防止重复选择
    if (!_hasSelection && mounted) {
      // 1. 先调用 setState 更新 _hasSelection，触发 _buildCardContent 的重建，显示 "Processing..." 界面
      setState(() {
        _hasSelection = true; // 锁定选择
      });

      // 2. 然后在下一帧执行 onNext，确保当前卡片的状态更新完成后再切换页面
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // 在下一帧开始前再次检查 mounted，确保组件仍然存在
        if (mounted) {
          widget.onNext?.call(); // 通知父组件切换到下一页
        }
        // 注意：这里不再需要调用 widget.onQualitySelect，因为它通常用来更新单词的学习状态，
        // 这个操作应该在 ReviewScreen 接收到 onNext 事件后，根据 _hasSelection 的状态来决定是否处理。
        // 如果必须在这里调用，也要确保它在 mounted 检查之后。
        widget.onQualitySelect?.call(quality);
      });

      // 3. (可选) 如果 onQualitySelect 需要在状态更新后立即执行（例如，更新数据库），可以放在这里
      // 但通常建议在父组件 (ReviewScreen) 中根据用户选择更新数据
      // widget.onQualitySelect?.call(quality);
    }
  }

  // 处理“上一个”按钮
  void _handlePrevious() {
    if (mounted) {
      // 添加 mounted 检查
      widget.onPrevious?.call(); // 通知父组件切换到上一页
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          if (!mounted) {
            return Container();
          }

          return Container(
            // height: 250, // 移除固定高度，让内容决定卡片大小
            child: Stack(
              fit: StackFit.expand,
              children: [
                Transform(
                  transform: Matrix4.rotationY(_frontRotation.value * 3.14159),
                  alignment: Alignment.center,
                  child: Visibility(
                    visible: _frontRotation.value <= 0.5,
                    maintainState: true,
                    maintainAnimation: true,
                    child: _buildCardContent(true), // 正面内容
                  ),
                ),
                Transform(
                  transform: Matrix4.rotationY(_backRotation.value * 3.14159),
                  alignment: Alignment.center,
                  child: Visibility(
                    visible: _backRotation.value <= -0.5,
                    maintainState: true,
                    maintainAnimation: true,
                    // 关键修改：对反面内容进行额外的水平翻转
                    child: Transform.flip(
                      flipX: true, // 水平翻转
                      flipY: false, // 不垂直翻转
                      child: _buildCardContent(false), // 反面内容
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCardContent(bool isFront) {
    if (isFront) {
      // 正面：显示单词和音标（如果有）
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _flipCard, // 点击卡片翻转
        child: Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColorLight, // 使用主题色
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.word.text,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColorDark,
                    ),
                textAlign: TextAlign.center,
              ),
              if (widget.word.definitionEn != null &&
                  widget.word.definitionEn!.contains('[')) // 简单判断是否包含音标
                Text(
                  widget.word.definitionEn!.substring(
                      widget.word.definitionEn!.indexOf('['),
                      widget.word.definitionEn!.indexOf(']') + 1),
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: Colors.grey[600],
                      ),
                ),
              Spacer(),
              Text(
                'Tap to see meaning & select difficulty',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[500],
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    } else {
      // 反面：根据是否已选择显示不同内容
      if (_hasSelection) {
        // 已选择，显示空内容或占位符，等待 PageView 切换
        // 这个状态现在只是瞬间存在，因为 _handleQualitySelect 会立即触发 onNext
        return Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white, // 白色背景
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            // 可以选择显示一个加载指示器或什么都不显示
            child: Text("Processing...",
                style: Theme.of(context).textTheme.bodyMedium),
          ),
        );
      } else {
        // 未选择，显示释义、返回按钮和记忆质量选择按钮
        return Container(
          padding: EdgeInsets.all(16), // 调整 padding
          decoration: BoxDecoration(
            color: Colors.white, // 白色背景
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // "Previous" 按钮行，放在最上面
              Padding(
                padding: EdgeInsets.only(bottom: 8), // 与下方内容的间距
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _handlePrevious, // 绑定 _handlePrevious
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceVariant, // 使用表面变体色
                          foregroundColor:
                              Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        child: Text('Previous'), // 不再使用 FittedBox，保持正常字体大小
                      ),
                    ),
                  ],
                ),
              ),
              // 释义和问题部分
              Expanded(
                flex: 2, // 给释义部分分配更多空间
                child: SingleChildScrollView(
                  // 允许释义区域滚动
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.word.definitionEn != null)
                        RichText(
                          text: TextSpan(
                            style: DefaultTextStyle.of(context)
                                .style
                                .copyWith(fontSize: 16),
                            children: <TextSpan>[
                              TextSpan(
                                  text: 'English: ',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              TextSpan(text: widget.word.definitionEn),
                            ],
                          ),
                        ),
                      if (widget.word.definitionZh != null) ...[
                        SizedBox(height: 8),
                        RichText(
                          text: TextSpan(
                            style: DefaultTextStyle.of(context)
                                .style
                                .copyWith(fontSize: 16),
                            children: <TextSpan>[
                              TextSpan(
                                  text: '中文释义: ',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              TextSpan(text: widget.word.definitionZh),
                            ],
                          ),
                        ),
                      ],
                      SizedBox(height: 8), // 释义与问题之间的间距
                      Text(
                        'How well did you remember this word?',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: Theme.of(context).primaryColor),
                      ),
                    ],
                  ),
                ),
              ),
              // 第一行按钮 (Again, Hard)
              Padding(
                padding: EdgeInsets.only(top: 8), // 与上方释义的间距
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: 4), // 右侧间距
                        child: ElevatedButton(
                          onPressed: () =>
                              _handleQualitySelect(ReviewQuality.again),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red),
                          child: Text('Again'),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: 4), // 左侧间距
                        child: ElevatedButton(
                          onPressed: () =>
                              _handleQualitySelect(ReviewQuality.hard),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange),
                          child: Text('Hard'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 第二行按钮 (Good, Easy)
              Padding(
                padding: EdgeInsets.only(top: 4), // 与上方按钮的间距
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: 4), // 右侧间距
                        child: ElevatedButton(
                          onPressed: () =>
                              _handleQualitySelect(ReviewQuality.good),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green),
                          child: Text('Good'),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: 4), // 左侧间距
                        child: ElevatedButton(
                          onPressed: () =>
                              _handleQualitySelect(ReviewQuality.easy),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue),
                          child: Text('Easy'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 添加提示文字
              Padding(
                padding: EdgeInsets.only(top: 8), // 顶部间距
                child: Text(
                  'Added: ${widget.word.createdAt.toString().split(' ').first}',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ],
          ),
        );
      }
    }
  }
}
