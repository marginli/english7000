import 'package:flutter/material.dart';

class Achievement {
  final String id;
  final String name;
  final String description;
  final IconData iconData;
  DateTime? unlockedAt;

  Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.iconData,
    this.unlockedAt,
  });

  bool get isUnlocked => unlockedAt != null;

  Achievement copyWithUnlocked(DateTime when) => Achievement(
        id: id,
        name: name,
        description: description,
        iconData: iconData,
        unlockedAt: when,
      );
}

final allAchievements = <Achievement>[
  // 基礎成就
  Achievement(id: 'first_quiz', name: '初學者', description: '完成第一次測驗', iconData: Icons.quiz),
  Achievement(id: 'streak_3', name: '三日不輟', description: '連續學習 3 天', iconData: Icons.local_fire_department),
  Achievement(id: 'streak_7', name: '一週達人', description: '連續學習 7 天', iconData: Icons.whatshot),
  Achievement(id: 'streak_30', name: '月功不懈', description: '連續學習 30 天', iconData: Icons.military_tech),
  Achievement(id: 'perfect_quiz', name: '完美測驗', description: '單次測驗全對（≥10 題）', iconData: Icons.verified),
  Achievement(id: 'bookmark_50', name: '書籤達人', description: '書籤收藏 50 個單字', iconData: Icons.bookmark),
  Achievement(id: 'cross_level', name: '跨級挑戰者', description: '完成首次跨 Level 挑戰', iconData: Icons.swap_horiz),

  // 熟練數里程碑
  Achievement(id: 'mastered_10', name: '初窺門徑', description: '熟練 10 個單字', iconData: Icons.star),
  Achievement(id: 'mastered_100', name: '百字達人', description: '熟練 100 個單字', iconData: Icons.stars),
  Achievement(id: 'mastered_500', name: '五百字達人', description: '熟練 500 個單字', iconData: Icons.emoji_events),
  Achievement(id: 'mastered_1000', name: '千字菁英', description: '熟練 1000 個單字', iconData: Icons.workspace_premium),
  Achievement(id: 'mastered_3500', name: '半程英雄', description: '熟練 3500 個單字', iconData: Icons.shield),
  Achievement(id: 'mastered_7000', name: '詞彙宗師', description: '熟練全部 7000 個單字', iconData: Icons.auto_awesome),

  // Level 通關成就
  Achievement(id: 'level1_clear', name: 'Level 1 征服者', description: 'Level 1 全部單字熟練', iconData: Icons.looks_one),
  Achievement(id: 'level2_clear', name: 'Level 2 征服者', description: 'Level 2 全部單字熟練', iconData: Icons.looks_two),
  Achievement(id: 'level3_clear', name: 'Level 3 征服者', description: 'Level 3 全部單字熟練', iconData: Icons.looks_3),
  Achievement(id: 'level4_clear', name: 'Level 4 征服者', description: 'Level 4 全部單字熟練', iconData: Icons.looks_4),
  Achievement(id: 'level5_clear', name: 'Level 5 征服者', description: 'Level 5 全部單字熟練', iconData: Icons.looks_5),
  Achievement(id: 'level6_clear', name: 'Level 6 征服者', description: 'Level 6 全部單字熟練', iconData: Icons.looks_6),
  Achievement(id: 'all_clear', name: '英語達人', description: '六個 Level 全部通關！', iconData: Icons.workspace_premium),
];
