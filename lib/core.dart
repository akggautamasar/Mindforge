import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Pal {
  static const bg = Color(0xFF0B1020), card = Color(0xFF151B30), accent = Color(0xFF2DD4BF), gold = Color(0xFFFBBF24);
}

enum Domain { memory, focus, speed, agility, numbers }

const domainName = {
  Domain.memory: 'Memory', Domain.focus: 'Focus', Domain.speed: 'Speed', Domain.agility: 'Agility', Domain.numbers: 'Numbers',
};
const domainColor = {
  Domain.memory: Color(0xFF8B5CF6), Domain.focus: Color(0xFF38BDF8), Domain.speed: Color(0xFFF97316),
  Domain.agility: Color(0xFFEC4899), Domain.numbers: Color(0xFF22C55E),
};

/// Local progress store: best scores, plays, XP, streak, daily completions, comfort settings.
class Store extends ChangeNotifier {
  static final i = Store._();
  Store._();

  final best = <String, int>{}, plays = <String, int>{};
  final doneToday = <String>{};
  int xp = 0, streak = 0, lastDay = 0, doneDay = 0;
  bool largeText = false;

  int get today => DateTime.now().millisecondsSinceEpoch ~/ 86400000;
  int get level => xp ~/ 120 + 1;
  double get levelProgress => (xp % 120) / 120;

  Future<void> load() async {
    final s = (await SharedPreferences.getInstance()).getString('mindforge');
    if (s != null) {
      final m = jsonDecode(s);
      best.addAll(Map<String, int>.from(m['best'] ?? {}));
      plays.addAll(Map<String, int>.from(m['plays'] ?? {}));
      doneToday.addAll(List<String>.from(m['done'] ?? []));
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

  void record(String id, int score) {
    _touch(id);
    if (score > (best[id] ?? -1)) best[id] = score;
    xp += 10 + min(score, 100) ~/ 5;
    _save();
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
          'done': doneToday.toList(),
          'xp': xp,
          'streak': streak,
          'last': lastDay,
          'dd': doneDay,
          'large': largeText,
        })));
  }
}
