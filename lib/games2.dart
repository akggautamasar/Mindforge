import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'core.dart';
import 'game_ui.dart';

// =============================================================================
// 4. INK CLASH — Stroop Test with Combo Multipliers, Flash Feedback & Avg Speed
// =============================================================================
class InkClash extends StatefulWidget {
  const InkClash({super.key});
  @override
  State<InkClash> createState() => _InkClashState();
}

class _InkClashState extends State<InkClash> {
  static const names = ['RED', 'BLUE', 'GREEN', 'YELLOW'];
  static const cols = [Color(0xFFEF4444), Color(0xFF3B82F6), Color(0xFF22C55E), Color(0xFFF59E0B)];
  static const totalSec = 30;
  final r = Random();
  int word = 0, ink = 0, left = totalSec;
  int baseScore = 0, speedBonus = 0, streakBonus = 0;
  int streak = 0, bestStreak = 0, correct = 0, wrong = 0, totalMs = 0;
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
    word = r.nextInt(4);
    // 75% incongruent (harder Stroop interference)
    if (r.nextDouble() < 0.75) {
      ink = (word + 1 + r.nextInt(3)) % 4;
    } else {
      ink = word;
    }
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
    totalMs = 0;
    fb = 'Tap the INK colour, ignore the word';
    fbCol = Pal.accent;
    flashBorder = null;
    result = null;
    _next();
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

  void _answer(int i) {
    if (result != null) return;
    final ms = shownAt == null ? 900 : DateTime.now().difference(shownAt!).inMilliseconds;
    if (i == ink) {
      tapGood();
      correct++;
      totalMs += ms;
      streak++;
      if (streak > bestStreak) bestStreak = streak;
      final fast = ms < 750 ? 4 : ms < 1100 ? 2 : 0;
      final sBonus = streak >= 3 ? min(10, (streak - 2) * 2) : 0;
      baseScore += 10;
      speedBonus += fast;
      streakBonus += sBonus;
      fb = '+${10 + fast + sBonus}${streak >= 3 ? " · ${streak}× Streak!" : ""}';
      fbCol = Pal.good;
      flashBorder = Pal.good;
    } else {
      tapBad();
      wrong++;
      streak = 0;
      fb = 'Ink was ${names[ink]}';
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
    final avgMs = correct == 0 ? 0 : totalMs ~/ correct;
    result = Store.i.recordRun(
      id: 'ink',
      title: 'Ink Clash',
      target: 320,
      baseScore: baseScore,
      speedBonus: speedBonus,
      streakBonus: streakBonus,
      accuracyPct: acc,
      bestStreak: bestStreak,
      correct: correct,
      wrong: wrong,
      durationSec: totalSec,
      extraLabel: 'Avg Pace',
      extraValue: avgMs == 0 ? '-' : '${avgMs}ms',
    );
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Ink Clash')),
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
                  FeedbackPill(text: fb, color: fbCol),
                  const Spacer(),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 34),
                    decoration: BoxDecoration(
                      color: Pal.card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: flashBorder ?? Colors.white12, width: flashBorder == null ? 1 : 2.5),
                    ),
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 120),
                      child: Text(
                        names[word],
                        key: ValueKey('$correct-$wrong-$word-$ink'),
                        style: TextStyle(fontSize: 60, fontWeight: FontWeight.w900, color: cols[ink], letterSpacing: 2),
                      ),
                    ),
                  ),
                  const Spacer(),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.5,
                    children: [
                      for (var i = 0; i < 4; i++)
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: cols[i],
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () => _answer(i),
                          child: Text(names[i],
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ]),
              ),
      );
}

// =============================================================================
// 5. BACK TRACK — 2-Back Working Memory with Ready Screen, Live Feedback & Replay
// =============================================================================
class BackTrack extends StatefulWidget {
  const BackTrack({super.key});
  @override
  State<BackTrack> createState() => _BackTrackState();
}

class _BackTrackState extends State<BackTrack> {
  static const n = 2, total = 20, stepMs = 2300, letters = 'BCDFGHKLMNPRST';
  final r = Random();
  final seq = <String>[];
  int idx = -1, hits = 0, miss = 0, fa = 0, correctReject = 0;
  int streak = 0, bestStreak = 0, baseScore = 0, streakBonus = 0;
  bool started = false, pressed = false;
  double stepProgress = 1.0;
  String fb = '';
  Color fbCol = Pal.accent;
  Timer? tickTm, barTm;
  RunResult? result;

  @override
  void dispose() {
    tickTm?.cancel();
    barTm?.cancel();
    super.dispose();
  }

  bool _isMatch(int i) => i >= n && seq[i] == seq[i - n];

  void _start() {
    tickTm?.cancel();
    barTm?.cancel();
    seq.clear();
    idx = -1;
    hits = 0;
    miss = 0;
    fa = 0;
    correctReject = 0;
    streak = 0;
    bestStreak = 0;
    baseScore = 0;
    streakBonus = 0;
    started = true;
    pressed = false;
    fb = 'Watch the first two letters…';
    fbCol = Pal.accent;
    result = null;
    _advance();
    tickTm = Timer.periodic(const Duration(milliseconds: stepMs), (_) {
      if (mounted) setState(_advance);
    });
  }

  void _startBar() {
    barTm?.cancel();
    stepProgress = 1.0;
    const dt = 60;
    var el = 0;
    barTm = Timer.periodic(const Duration(milliseconds: dt), (_) {
      if (!mounted) return;
      el += dt;
      setState(() => stepProgress = max(0.0, 1 - el / stepMs));
    });
  }

  void _advance() {
    if (idx >= n) {
      final m = _isMatch(idx);
      if (m && !pressed) {
        miss++;
        streak = 0;
        fb = 'Missed a 2-back match!';
        fbCol = Pal.gold;
      } else if (!m && !pressed) {
        correctReject++;
        baseScore += 5;
      }
    }
    if (idx + 1 >= total) {
      tickTm?.cancel();
      barTm?.cancel();
      _finish();
      return;
    }
    idx++;
    pressed = false;
    seq.add(idx >= n && r.nextDouble() < 0.34 ? seq[idx - n] : letters[r.nextInt(letters.length)]);
    _startBar();
  }

  void _pressMatch() {
    if (pressed || idx < n || result != null) return;
    pressed = true;
    if (_isMatch(idx)) {
      tapGood();
      hits++;
      streak++;
      if (streak > bestStreak) bestStreak = streak;
      final sBonus = streak >= 2 ? streak * 6 : 0;
      baseScore += 22;
      streakBonus += sBonus;
      fb = '2-Back Hit! +22${sBonus > 0 ? " (+$sBonus streak)" : ""}';
      fbCol = Pal.good;
    } else {
      tapBad();
      fa++;
      streak = 0;
      fb = 'False alarm — 2 back was ${seq[idx - n]}';
      fbCol = Pal.bad;
    }
    setState(() {});
  }

  void _finish() {
    tapWin();
    final evalTrials = max(1, total - n);
    final good = hits + correctReject;
    final bad = miss + fa;
    final acc = ((good * 100) / evalTrials).round();
    final speedBonus = max(0, (hits * 5) - (fa * 4));
    result = Store.i.recordRun(
      id: 'track',
      title: 'Back Track',
      target: 220,
      baseScore: baseScore,
      speedBonus: speedBonus,
      streakBonus: streakBonus,
      accuracyPct: acc,
      bestStreak: bestStreak,
      correct: good,
      wrong: bad,
      durationSec: (total * stepMs) ~/ 1000,
      extraLabel: 'Hits / FA',
      extraValue: '$hits / $fa',
    );
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(started ? 'Back Track · ${min(idx + 1, total)}/$total' : 'Back Track')),
        body: result != null
            ? GameResultView(result: result!, onReplay: () => setState(_start))
            : !started
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Icon(Icons.repeat_rounded, size: 64, color: Pal.accent),
                      const SizedBox(height: 14),
                      Text('2-Back Working Memory',
                          textAlign: TextAlign.center,
                          style: Theme.of(c).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      const Text(
                        'Letters appear one by one.\nTap MATCH whenever the current letter equals the one shown TWO steps earlier.\n\nExample: B → K → B (MATCH!)',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, height: 1.45),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(height: 54, child: FilledButton(onPressed: () => setState(_start), child: const Text('Start 2-Back'))),
                    ]),
                  )
                : Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      GameHud(
                        score: baseScore + streakBonus,
                        streak: streak,
                        progress: stepProgress,
                        badgeText: 'Hits $hits · Miss $miss · FA $fa',
                      ),
                      const SizedBox(height: 10),
                      FeedbackPill(text: fb, color: fbCol),
                      const Spacer(),
                      Container(
                        width: 170,
                        height: 170,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Pal.cardHi,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                              color: pressed ? (_isMatch(idx) ? Pal.good : Pal.bad) : Pal.accent.withOpacity(.5),
                              width: 2.5),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 160),
                          child: Text(
                            seq[idx],
                            key: ValueKey(idx),
                            style: const TextStyle(fontSize: 96, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        height: 62,
                        child: FilledButton(
                          onPressed: (pressed || idx < n) ? null : _pressMatch,
                          child: Text(idx < n ? 'Memorising first 2…' : 'MATCH (2 steps back)',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ]),
                  ),
      );
}

// =============================================================================
// 6. GLOW GRID — Corsi Spatial Sequence with Bloom, 3 Lives & Tap Highlight
// =============================================================================
class GlowGrid extends StatefulWidget {
  const GlowGrid({super.key});
  @override
  State<GlowGrid> createState() => _GlowGridState();
}

class _GlowGridState extends State<GlowGrid> {
  final r = Random();
  int level = 1, maxLen = 3, pos = 0, lives = 3;
  int streak = 0, bestStreak = 0, correct = 0, wrong = 0;
  int baseScore = 0, speedBonus = 0, streakBonus = 0;
  List<int> seq = [];
  int? lit, tapped;
  bool watching = true;
  String fb = 'Watch the pattern…';
  Color fbCol = Pal.gold;
  DateTime? sessionStart, turnStart;
  RunResult? result;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    level = 1;
    maxLen = 3;
    lives = 3;
    streak = 0;
    bestStreak = 0;
    correct = 0;
    wrong = 0;
    baseScore = 0;
    speedBonus = 0;
    streakBonus = 0;
    result = null;
    sessionStart = DateTime.now();
    _play();
  }

  Future<void> _play() async {
    seq = List.generate(level + 2, (_) => r.nextInt(9));
    pos = 0;
    watching = true;
    tapped = null;
    fb = 'Watch ${seq.length} tiles…';
    fbCol = Pal.gold;
    if (mounted) setState(() {});
    await Future.delayed(const Duration(milliseconds: 550));
    for (final s in seq) {
      if (!mounted || result != null) return;
      setState(() => lit = s);
      await Future.delayed(const Duration(milliseconds: 460));
      if (!mounted || result != null) return;
      setState(() => lit = null);
      await Future.delayed(const Duration(milliseconds: 200));
    }
    if (mounted && result == null) {
      turnStart = DateTime.now();
      setState(() {
        watching = false;
        fb = 'Repeat the sequence (1/${seq.length})';
        fbCol = Pal.accent;
      });
    }
  }

  void _tap(int i) {
    if (watching || result != null) return;
    setState(() => tapped = i);
    Future.delayed(const Duration(milliseconds: 170), () {
      if (mounted && tapped == i) setState(() => tapped = null);
    });

    if (seq[pos] == i) {
      tapGood();
      pos++;
      if (pos == seq.length) {
        correct++;
        streak++;
        if (streak > bestStreak) bestStreak = streak;
        if (seq.length > maxLen) maxLen = seq.length;
        final pts = seq.length * 12;
        final sBonus = streak >= 2 ? streak * 7 : 0;
        final ms = turnStart == null ? 5000 : DateTime.now().difference(turnStart!).inMilliseconds;
        final fast = max(0, (seq.length * 900 - ms) ~/ 180);
        baseScore += pts;
        streakBonus += sBonus;
        speedBonus += fast;
        level++;
        watching = true;
        fb = 'Pattern cleared! +$pts';
        fbCol = Pal.good;
        setState(() {});
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted && result == null) _play();
        });
      } else {
        setState(() => fb = 'Step ${pos + 1}/${seq.length}');
      }
    } else {
      tapBad();
      wrong++;
      streak = 0;
      lives--;
      watching = true;
      fb = lives <= 0 ? 'Out of lives!' : 'Wrong tile — retrying';
      fbCol = Pal.bad;
      setState(() {});
      if (lives <= 0) {
        Future.delayed(const Duration(milliseconds: 700), () {
          if (mounted) _finish();
        });
      } else {
        level = max(1, level - 1);
        Future.delayed(const Duration(milliseconds: 850), () {
          if (mounted && result == null) _play();
        });
      }
    }
  }

  void _finish() {
    tapWin();
    final dur = max(1, DateTime.now().difference(sessionStart ?? DateTime.now()).inSeconds);
    final tot = correct + wrong;
    final acc = tot == 0 ? 0 : (correct * 100 / tot).round();
    result = Store.i.recordRun(
      id: 'glow',
      title: 'Glow Grid',
      target: 260,
      baseScore: baseScore,
      speedBonus: speedBonus,
      streakBonus: streakBonus,
      accuracyPct: acc,
      bestStreak: bestStreak,
      correct: correct,
      wrong: wrong,
      durationSec: dur,
      extraLabel: 'Max Pattern',
      extraValue: '$maxLen tiles',
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text('Glow Grid · Lv $level')),
        body: result != null
            ? GameResultView(result: result!, onReplay: () => setState(_reset))
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  GameHud(
                    score: baseScore + speedBonus + streakBonus,
                    streak: streak,
                    lives: lives,
                    progress: watching ? null : pos / max(1, seq.length),
                    badgeText: '${seq.length} tiles',
                  ),
                  const SizedBox(height: 10),
                  FeedbackPill(text: fb, color: fbCol),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: GridView.count(
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 3,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          children: [
                            for (var i = 0; i < 9; i++)
                              GestureDetector(
                                onTap: () => _tap(i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  decoration: BoxDecoration(
                                    color: lit == i
                                        ? Pal.gold
                                        : tapped == i
                                            ? Pal.accent
                                            : Pal.cardHi,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: lit == i
                                          ? Colors.white
                                          : tapped == i
                                              ? Pal.accent
                                              : Colors.white12,
                                      width: (lit == i || tapped == i) ? 2.5 : 1,
                                    ),
                                    boxShadow: lit == i
                                        ? [BoxShadow(color: Pal.gold.withOpacity(.6), blurRadius: 18)]
                                        : tapped == i
                                            ? [BoxShadow(color: Pal.accent.withOpacity(.5), blurRadius: 14)]
                                            : null,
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

// =============================================================================
// 7. BLITZ SUMS — Adaptive Mental Arithmetic with Combo & Pace Tracking
// =============================================================================
class BlitzSums extends StatefulWidget {
  const BlitzSums({super.key});
  @override
  State<BlitzSums> createState() => _BlitzSumsState();
}

class _BlitzSumsState extends State<BlitzSums> {
  static const totalSec = 45;
  final r = Random();
  String q = '', fb = '';
  Color fbCol = Pal.accent;
  int ans = 0, left = totalSec;
  int baseScore = 0, speedBonus = 0, streakBonus = 0;
  int streak = 0, bestStreak = 0, correct = 0, wrong = 0;
  List<int> opts = [];
  DateTime? qShown;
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
    final tier = min(8, correct ~/ 4);
    final a = r.nextInt(10 + tier * 2) + 2;
    final b = r.nextInt(9 + tier) + 2;
    switch (r.nextInt(3)) {
      case 0:
        q = '$a + $b';
        ans = a + b;
        break;
      case 1:
        q = '${a + b} − $b';
        ans = a;
        break;
      default:
        final m1 = r.nextInt(10 + tier) + 2, m2 = r.nextInt(9) + 2;
        q = '$m1 × $m2';
        ans = m1 * m2;
    }
    final s = {ans};
    while (s.length < 4) {
      final delta = r.nextInt(11) - 5;
      if (ans + delta >= 0) s.add(ans + delta);
    }
    opts = s.toList()..shuffle(r);
    qShown = DateTime.now();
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
    fb = 'Solve as fast & accurately as you can';
    fbCol = Pal.accent;
    result = null;
    _next();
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

  void _pick(int o) {
    if (result != null) return;
    final ms = qShown == null ? 2000 : DateTime.now().difference(qShown!).inMilliseconds;
    if (o == ans) {
      tapGood();
      correct++;
      streak++;
      if (streak > bestStreak) bestStreak = streak;
      final fast = ms < 1400 ? 5 : ms < 2400 ? 2 : 0;
      final sBonus = streak >= 3 ? min(12, (streak - 2) * 2) : 0;
      baseScore += 10;
      speedBonus += fast;
      streakBonus += sBonus;
      fb = '+${10 + fast + sBonus}${streak >= 3 ? " · ${streak}× Combo" : ""}';
      fbCol = Pal.good;
    } else {
      tapBad();
      wrong++;
      streak = 0;
      fb = 'Answer was $ans';
      fbCol = Pal.bad;
    }
    _next();
    setState(() {});
  }

  void _finish() {
    tapWin();
    final tot = correct + wrong;
    final acc = tot == 0 ? 0 : (correct * 100 / tot).round();
    final ppm = (correct * 60 / totalSec).round();
    result = Store.i.recordRun(
      id: 'blitz',
      title: 'Blitz Sums',
      target: 320,
      baseScore: baseScore,
      speedBonus: speedBonus,
      streakBonus: streakBonus,
      accuracyPct: acc,
      bestStreak: bestStreak,
      correct: correct,
      wrong: wrong,
      durationSec: totalSec,
      extraLabel: 'Rate',
      extraValue: '$ppm / min',
    );
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Blitz Sums')),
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
                  FeedbackPill(text: fb, color: fbCol),
                  const Spacer(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 34),
                    decoration: BoxDecoration(
                      color: Pal.card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: Colors.white12),
                    ),
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 120),
                      child: Text(q,
                          key: ValueKey('$correct-$wrong-$q'),
                          style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const Spacer(),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.3,
                    children: [
                      for (final o in opts)
                        FilledButton.tonal(
                          style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          onPressed: () => _pick(o),
                          child: Text('$o', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ]),
              ),
      );
}
