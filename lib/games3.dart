import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'core.dart';
import 'game_ui.dart';

// =============================================================================
// 8. RULE SHIFT — Cognitive Flexibility with Switch-Trial Tracking & Alerts
// =============================================================================
class RuleShift extends StatefulWidget {
  const RuleShift({super.key});
  @override
  State<RuleShift> createState() => _RuleShiftState();
}

class _RuleShiftState extends State<RuleShift> {
  static const cols = [Color(0xFFEF4444), Color(0xFF3B82F6)];
  static const totalSec = 30;
  final r = Random();
  int rule = 0, col = 0, shp = 0, run = 4, left = totalSec;
  int baseScore = 0, speedBonus = 0, streakBonus = 0;
  int streak = 0, bestStreak = 0, correct = 0, wrong = 0;
  int switchTrials = 0, switchCorrect = 0;
  bool justSwitched = false;
  String fb = '';
  Color fbCol = Pal.accent;
  Color? flashBorder;
  DateTime? shownAt;
  Timer? t;
  RunResult? result;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  void _next() {
    justSwitched = false;
    if (--run <= 0) {
      rule = 1 - rule;
      run = 3 + r.nextInt(3);
      justSwitched = true;
      fb = 'RULE SWITCHED → ${rule == 0 ? "COLOUR" : "SHAPE"}!';
      fbCol = Pal.gold;
      tapBad();
    }
    col = r.nextInt(2);
    shp = r.nextInt(2);
    shownAt = DateTime.now();
  }

  void _start() {
    t?.cancel();
    left = totalSec;
    baseScore = 0;
    speedBonus = 0;
    streakBonus = 0;
    streak = 0;
    bestStreak = 0;
    correct = 0;
    wrong = 0;
    switchTrials = 0;
    switchCorrect = 0;
    justSwitched = false;
    rule = r.nextInt(2);
    run = 4;
    col = r.nextInt(2);
    shp = r.nextInt(2);
    fb = 'Follow the active rule banner';
    fbCol = Pal.accent;
    flashBorder = null;
    result = null;
    shownAt = DateTime.now();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (--left <= 0) {
          t?.cancel();
          _finish();
        }
      });
    });
  }

  void _ans(int v) {
    if (result != null) return;
    final ms = shownAt == null ? 900 : DateTime.now().difference(shownAt!).inMilliseconds;
    final targetVal = rule == 0 ? col : shp;
    final wasSwitch = justSwitched;
    if (wasSwitch) switchTrials++;

    if (v == targetVal) {
      tapGood();
      correct++;
      if (wasSwitch) switchCorrect++;
      streak++;
      if (streak > bestStreak) bestStreak = streak;
      final pts = wasSwitch ? 14 : 10;
      final fast = ms < 750 ? 4 : ms < 1100 ? 2 : 0;
      final sBonus = streak >= 3 ? min(10, (streak - 2) * 2) : 0;
      baseScore += pts;
      speedBonus += fast;
      streakBonus += sBonus;
      fb = wasSwitch ? 'Clean switch! +$pts' : '+${pts + fast + sBonus}';
      fbCol = Pal.good;
      flashBorder = Pal.good;
    } else {
      tapBad();
      wrong++;
      streak = 0;
      fb = 'Check the rule: ${rule == 0 ? "COLOUR" : "SHAPE"}';
      fbCol = Pal.bad;
      flashBorder = Pal.bad;
    }
    _next();
    setState(() {});
    Future.delayed(const Duration(milliseconds: 220), () {
      if (mounted) setState(() => flashBorder = null);
    });
  }

  void _finish() {
    tapWin();
    final tot = correct + wrong;
    final acc = tot == 0 ? 0 : (correct * 100 / tot).round();
    final swAcc = switchTrials == 0 ? acc : (switchCorrect * 100 / switchTrials).round();
    result = Store.i.recordRun(
      id: 'rule',
      title: 'Rule Shift',
      target: 320,
      baseScore: baseScore,
      speedBonus: speedBonus,
      streakBonus: streakBonus,
      accuracyPct: acc,
      bestStreak: bestStreak,
      correct: correct,
      wrong: wrong,
      durationSec: totalSec,
      extraLabel: 'Switch Acc',
      extraValue: '$swAcc%',
    );
  }

  @override
  Widget build(BuildContext c) {
    final labels = rule == 0 ? ['Red', 'Blue'] : ['Circle', 'Square'];
    final ruleCol = rule == 0 ? Pal.gold : const Color(0xFFA855F7);
    return Scaffold(
      appBar: AppBar(title: const Text('Rule Shift')),
      body: result != null
          ? GameResultView(result: result!, onReplay: () => setState(_start))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                GameHud(
                  score: baseScore + speedBonus + streakBonus,
                  streak: streak,
                  progress: left / totalSec,
                  timeLabel: '${left}s',
                ),
                const SizedBox(height: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  decoration: BoxDecoration(
                    color: ruleCol.withOpacity(.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: ruleCol, width: justSwitched ? 2.5 : 1.2),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(rule == 0 ? Icons.palette_rounded : Icons.category_rounded, color: ruleCol),
                    const SizedBox(width: 8),
                    Text(
                      rule == 0 ? 'RULE: MATCH COLOUR' : 'RULE: MATCH SHAPE',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: ruleCol, letterSpacing: .6),
                    ),
                  ]),
                ),
                const SizedBox(height: 10),
                FeedbackPill(text: fb, color: fbCol),
                const Spacer(),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Pal.card,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: flashBorder ?? Colors.white12, width: flashBorder == null ? 1 : 2.5),
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      color: cols[col],
                      shape: shp == 0 ? BoxShape.circle : BoxShape.rectangle,
                      borderRadius: shp == 1 ? BorderRadius.circular(18) : null,
                      boxShadow: [BoxShadow(color: cols[col].withOpacity(.4), blurRadius: 18)],
                    ),
                  ),
                ),
                const Spacer(),
                Row(children: [
                  for (var i = 0; i < 2; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: SizedBox(
                          height: 62,
                          child: FilledButton.tonal(
                            style: FilledButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                            onPressed: () => _ans(i),
                            child: Text(labels[i], style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                    ),
                ]),
                const SizedBox(height: 12),
              ]),
            ),
    );
  }
}

// =============================================================================
// 9. ODD TILE — Visual Search with Difficulty Scaling, Hint Highlight & Combos
// =============================================================================
class OddTile extends StatefulWidget {
  const OddTile({super.key});
  @override
  State<OddTile> createState() => _OddTileState();
}

class _OddTileState extends State<OddTile> {
  static const totalSec = 30;
  final r = Random();
  int level = 1, maxLevel = 1, left = totalSec, odd = 0;
  int baseScore = 0, speedBonus = 0, streakBonus = 0;
  int streak = 0, bestStreak = 0, correct = 0, wrong = 0;
  double hue = 0;
  int? revealOdd;
  String fb = '';
  Color fbCol = Pal.accent;
  DateTime? boardShown;
  Timer? t;
  RunResult? result;

  int get n => min(6, 3 + level ~/ 3);
  double get diff => max(.042, .20 - level * .011);

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  void _gen() {
    hue = r.nextDouble() * 360;
    odd = r.nextInt(n * n);
    revealOdd = null;
    boardShown = DateTime.now();
  }

  void _start() {
    t?.cancel();
    level = 1;
    maxLevel = 1;
    left = totalSec;
    baseScore = 0;
    speedBonus = 0;
    streakBonus = 0;
    streak = 0;
    bestStreak = 0;
    correct = 0;
    wrong = 0;
    fb = 'Spot the slightly lighter shade';
    fbCol = Pal.accent;
    result = null;
    _gen();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (--left <= 0) {
          t?.cancel();
          _finish();
        }
      });
    });
  }

  void _tap(int i) {
    if (result != null || revealOdd != null) return;
    final ms = boardShown == null ? 2000 : DateTime.now().difference(boardShown!).inMilliseconds;
    if (i == odd) {
      tapGood();
      correct++;
      streak++;
      if (streak > bestStreak) bestStreak = streak;
      final pts = 10 + level * 2;
      final fast = ms < 1300 ? 6 : ms < 2200 ? 3 : 0;
      final sBonus = streak >= 3 ? min(12, (streak - 2) * 2) : 0;
      baseScore += pts;
      speedBonus += fast;
      streakBonus += sBonus;
      level++;
      if (level > maxLevel) maxLevel = level;
      fb = '+${pts + fast + sBonus} · Lv $level';
      fbCol = Pal.good;
      _gen();
      setState(() {});
    } else {
      tapBad();
      wrong++;
      streak = 0;
      revealOdd = odd;
      fb = 'Missed! Highlighted the odd tile';
      fbCol = Pal.bad;
      setState(() {});
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!mounted || result != null) return;
        level = max(1, level - 1);
        _gen();
        setState(() {});
      });
    }
  }

  void _finish() {
    tapWin();
    final tot = correct + wrong;
    final acc = tot == 0 ? 0 : (correct * 100 / tot).round();
    result = Store.i.recordRun(
      id: 'odd',
      title: 'Odd Tile',
      target: 320,
      baseScore: baseScore,
      speedBonus: speedBonus,
      streakBonus: streakBonus,
      accuracyPct: acc,
      bestStreak: bestStreak,
      correct: correct,
      wrong: wrong,
      durationSec: totalSec,
      extraLabel: 'Peak Level',
      extraValue: 'Lv $maxLevel (${min(6, 3 + maxLevel ~/ 3)}×${min(6, 3 + maxLevel ~/ 3)})',
    );
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text('Odd Tile · Lv $level')),
        body: result != null
            ? GameResultView(result: result!, onReplay: () => setState(_start))
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  GameHud(
                    score: baseScore + speedBonus + streakBonus,
                    streak: streak,
                    progress: left / totalSec,
                    timeLabel: '${left}s',
                    badgeText: '${n}×$n grid',
                  ),
                  const SizedBox(height: 10),
                  FeedbackPill(text: fb, color: fbCol),
                  const SizedBox(height: 14),
                  Expanded(
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: GridView.count(
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: n,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                          children: [
                            for (var i = 0; i < n * n; i++)
                              GestureDetector(
                                onTap: () => _tap(i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  decoration: BoxDecoration(
                                    color: HSLColor.fromAHSL(1, hue, .62, i == odd ? .5 + diff : .5).toColor(),
                                    borderRadius: BorderRadius.circular(10),
                                    border: revealOdd == i ? Border.all(color: Colors.white, width: 3) : null,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
      );
}
