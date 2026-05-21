// lib/models/word.dart
import 'package:isar/isar.dart';

part 'word.g.dart';

@collection
class Word {
  Id? id;

  @Index(unique: true, replace: true)
  late String text;

  String? definitionEn;
  String? definitionZh;

  @Index()
  late String language;

  // --- 新增：学习状态相关字段 ---
  // 记录单词的创建时间
  DateTime? createdAt;
  // 记录上次学习/复习的时间
  DateTime? lastReviewedAt;

  // 记录当前的复习间隔（单位：天）
  double interval;

  // 记录难度系数 (SM-2 算法中的 Ease Factor)
  double easeFactor;

  // 记录复习次数
  int repetitionCount;

  // 记录下次复习的时间
  @Index(type: IndexType.value)
  DateTime? nextReviewAt;

  // --- END 新增字段 ---

  // 构造函数：创建新单词时初始化状态
  Word({
    this.id,
    required this.text,
    this.definitionEn,
    this.definitionZh,
    required this.language,
    DateTime? createdAt,
    // 初始化复习状态字段
    DateTime? lastReviewedAt,
    double interval = 0.0,
    double easeFactor = 2.5,
    int repetitionCount = 0,
    DateTime? nextReviewAt,
  })  : this.createdAt = createdAt ?? DateTime.now(),
        this.interval = interval,
        this.easeFactor = easeFactor,
        this.repetitionCount = repetitionCount,
        this.lastReviewedAt = lastReviewedAt ?? DateTime.now(), // 新单词视为刚复习过
        this.nextReviewAt = nextReviewAt ?? DateTime.now(); // 新单词默认今天需要复习

  // copyWith 方法：用于更新单词及其复习状态
  Word copyWith({
    Id? id,
    String? text,
    String? definitionEn,
    String? definitionZh,
    String? language,
    DateTime? createdAt,
    // 复习状态字段的更新
    DateTime? lastReviewedAt,
    double? interval,
    double? easeFactor,
    int? repetitionCount,
    DateTime? nextReviewAt,
  }) {
    return Word(
      id: id ?? this.id,
      text: text ?? this.text,
      definitionEn: definitionEn ?? this.definitionEn,
      definitionZh: definitionZh ?? this.definitionZh,
      language: language ?? this.language,
      createdAt: createdAt ?? this.createdAt,
      // 更新复习状态
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      interval: interval ?? this.interval,
      easeFactor: easeFactor ?? this.easeFactor,
      repetitionCount: repetitionCount ?? this.repetitionCount,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
    );
  }
}
