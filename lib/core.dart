import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Pal {
  static const bg = Color(0xFF0B1020),
      card = Color(0xFF151B30),
      cardHi = Color(0xFF1D2542),
      accent = Color(0xFF2DD4BF),
      gold = Color(0xFFFBBF24),
      good = Color(0xFF22C55E),
      bad = Color(0xFFEF4444);
}

enum Domain { memory, focus, speed, agility, numbers }

const domainName = {
  Domain.memory: 'Memory',
  Domain.focus: 'Focus',
  Domain.speed: 'Speed',
  Domain.agility: 'Agility',
  Domain.numbers: 'Numbers',
};

const domainColor = {
  Domain.memory: Color(0xFF8B5CF6),
  Domain.focus: Color(0xFF38BDF8),
  Domain.speed: Color(0xFFF97316),
  Domain.agility: Color(0xFFEC4899),
  Domain.numbers: Color(0xFF22C55E),
};

/// Detailed breakdown of a single completed game session.
class RunResult {
  final String id;
  final String title;
  final int score;
  final int baseScore;
  final int speedBonus;
  final int streakBonus;
  final int accuracyPct;
  final int bestStreak;
  final int correct;
  final int wrong;
  final int durationSec;
  final String extraLabel;
  final String extraValue;
  final String grade;
  final bool isNewBest;
  final int prevBest;
  final int xpEarned;
  final Map<String, int> xpParts;

  const RunResult({
    required this.id,
    required this.title,
    required this.score,
    required this.baseScore,
    required this.speedBonus,
    required this.streakBonus,
    required this.accuracyPct,
    required this.bestStreak,
    required this.correct,
    required this.wrong,
    required this.durationSec,
    required this.extraLabel,
    required this.extraValue,
    required this.grade,
    required this.isNewBest,
    required this.prevBest,
    required this.xpEarned,
    required this.xpParts,
  });
}

String computeGrade(int score, int target, int accuracyPct) {
  final ratio = target <= 0 ? 1.0 : score / target;
  final blend = ratio * 0.72 + (accuracyPct / 100.0) * 0.28;
  if (blend >= 1.05 && accuracyPct >= 90) return 'S';
  if (blend >= 0.90) return 'A+';
  if (blend >= 0.76) return 'A';
  if (blend >= 0.60) return 'B';
  if (blend >= 0.42) return 'C';
  return 'D';
}

int gradeRank(String g) => const {'S': 6, 'A+': 5, 'A': 4, 'B': 3, 'C': 2, 'D': 1}[g] ?? 0;

Color gradeColor(String g) {
  switch (g) {
    case 'S':
      return Pal.gold;
    case 'A+':
    case 'A':
      return Pal.accent;
    case 'B':
      return const Color(0xFF38BDF8);
    case 'C':
      return const Color(0xFFF97316);
    default:
      return const Color(0xFF94A3B8);
  }
}

/// Local progress store: best scores, averages, grades, run history, XP, streak, daily completions.
class Store extends ChangeNotifier {
  static final i = Store._();
  Store._();

  final best = <String, int>{}, plays = <String, int>{};
  final totalScore = <String, int>{}, bestAcc = <String, int>{};
  final bestGrade = <String, String>{};
  final doneToday = <String>{};
  final history = <Map<String, dynamic>>[];
  int xp = 0, streak = 0, lastDay = 0, doneDay = 0;
  bool largeText = false;

  int get today => DateTime.now().millisecondsSinceEpoch ~/ 86400000;
  int get level => xp ~/ 150 + 1;
  double get levelProgress => (xp % 150) / 150;

  int avgScore(String id) {
    final p = plays[id] ?? 0;
    if (p == 0) return 0;
    return (totalScore[id] ?? (best[id] ?? 0)) ~/ p;
  }

  Future<void> load() async {
    final s = (await SharedPreferences.getInstance()).getString('mindforge');
    if (s != null) {
      final m = jsonDecode(s);
      best.addAll(Map<String, int>.from(m['best'] ?? {}));
      plays.addAll(Map<String, int>.from(m['plays'] ?? {}));
      totalScore.addAll(Map<String, int>.from(m['tot'] ?? {}));
      bestAcc.addAll(Map<String, int>.from(m['acc'] ?? {}));
      bestGrade.addAll(Map<String, String>.from(m['grd'] ?? {}));
      doneToday.addAll(List<String>.from(m['done'] ?? []));
      if (m['hist'] is List) {
        history.addAll((m['hist'] as List).map((e) => Map<String, dynamic>.from(e)));
      }
      xp = m['xp'] ?? 0;
      streak = m['streak'] ?? 0;
      lastDay = m['last'] ?? 0;
      doneDay = m['dd'] ?? 0;
      largeText = m['large'] == true;
    }
    if (doneDay != today) {
      doneToday.clear();
      doneDay = today;
    }
    if (lastDay < today - 1) streak = 0;
    notifyListeners();
  }

  void _touch(String id) {
    final t = today;
    if (doneDay != t) {
      doneToday.clear();
      doneDay = t;
    }
    if (lastDay != t) {
      streak = lastDay == t - 1 ? streak + 1 : 1;
      lastDay = t;
    }
    plays[id] = (plays[id] ?? 0) + 1;
    doneToday.add(id);
  }

  /// Legacy simple record (used by seniors.dart drills).
  void record(String id, int score) {
    _touch(id);
    if (score > (best[id] ?? -1)) best[id] = score;
    totalScore[id] = (totalScore[id] ?? 0) + score;
    xp += 10 + min(score, 100) ~/ 5;
    _save();
  }

  /// Elaborated session recorder returning a complete RunResult with XP breakdown & grade.
  RunResult recordRun({
    required String id,
    required String title,
    required int target,
    required int baseScore,
    required int speedBonus,
    required int streakBonus,
    required int accuracyPct,
    required int bestStreak,
    required int correct,
    required int wrong,
    required int durationSec,
    required String extraLabel,
    required String extraValue,
  }) {
    final total = max(0, baseScore + speedBonus + streakBonus);
    final prevBest = best[id] ?? 0;
    final hadPrior = best.containsKey(id);
    final isNewBest = !hadPrior || total > prevBest;
    final grade = computeGrade(total, target, accuracyPct);

    _touch(id);
    if (isNewBest) best[id] = total;
    totalScore[id] = (totalScore[id] ?? 0) + total;
    if (accuracyPct > (bestAcc[id] ?? -1)) bestAcc[id] = accuracyPct;
    if (gradeRank(grade) > gradeRank(bestGrade[id] ?? '')) bestGrade[id] = grade;

    final xpBase = 12;
    final xpPerf = target <= 0 ? 10 : min(30, (total * 30) ~/ target);
    final xpAcc = accuracyPct >= 95
        ? 10
        : accuracyPct >= 85
            ? 6
            : accuracyPct >= 70
                ? 3
                : 0;
    final xpStreak = min(15, bestStreak * 2);
    final xpRecord = (isNewBest && hadPrior) ? 15 : 0;
    final rawXp = xpBase + xpPerf + xpAcc + xpStreak + xpRecord;
    final streakMultBonus = streak >= 3 ? (rawXp * 0.2).round() : 0;
    final xpEarned = rawXp + streakMultBonus;

    final parts = <String, int>{
      'Completion': xpBase,
      'Performance': xpPerf,
      if (xpAcc > 0) 'Accuracy ($accuracyPct%)': xpAcc,
      if (xpStreak > 0) 'Best Streak (${bestStreak}×)': xpStreak,
      if (xpRecord > 0) 'New Personal Best': xpRecord,
      if (streakMultBonus > 0) '${streak}-Day Streak (+20%)': streakMultBonus,
    };

    xp += xpEarned;
    history.insert(0, {
      'id': id,
      'title': title,
      'score': total,
      'grade': grade,
      'acc': accuracyPct,
      'xp': xpEarned,
      'ts': DateTime.now().millisecondsSinceEpoch,
    });
    if (history.length > 30) history.removeRange(30, history.length);
    _save();

    return RunResult(
      id: id,
      title: title,
      score: total,
      baseScore: baseScore,
      speedBonus: speedBonus,
      streakBonus: streakBonus,
      accuracyPct: accuracyPct,
      bestStreak: bestStreak,
      correct: correct,
      wrong: wrong,
      durationSec: durationSec,
      extraLabel: extraLabel,
      extraValue: extraValue,
      grade: grade,
      isNewBest: isNewBest && hadPrior,
      prevBest: prevBest,
      xpEarned: xpEarned,
      xpParts: parts,
    );
  }

  void tool(String id, int pts) {
    _touch(id);
    xp += pts;
    _save();
  }

  void toggleRoutine(String id, int pts) {
    final t = today;
    if (doneDay != t) {
      doneToday.clear();
      doneDay = t;
    }
    if (doneToday.contains(id)) {
      doneToday.remove(id);
    } else {
      _touch(id);
      xp += pts;
    }
    _save();
  }

  void toggleLargeText() {
    largeText = !largeText;
    _save();
  }

  void _save() {
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString(
        'mindforge',
        jsonEncode({
          'best': best,
          'plays': plays,
          'tot': totalScore,
          'acc': bestAcc,
          'grd': bestGrade,
          'done': doneToday.toList(),
          'hist': history,
          'xp': xp,
          'streak': streak,
          'last': lastDay,
          'dd': doneDay,
          'large': largeText,
        })));
  }
}
