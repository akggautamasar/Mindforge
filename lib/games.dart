import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'core.dart';
import 'game_ui.dart';

// =============================================================================
// 1. TWIN FLIP — Memory Match with Streak Combos, Timer & Animated Tiles
// =============================================================================
class TwinFlip extends StatefulWidget {
  const TwinFlip({super.key});
  @override
  State<TwinFlip> createState() => _TwinFlipState();
}

class _TwinFlipState extends State<TwinFlip> {
  static const em = ['🍎', '🚀', '🐱', '⚽', '🎸', '🌵', '🍕', '💎'];
  late List<String> cards;
  List<int> open = [];
  Set<int> done = {};
  int moves = 0, streak = 0, bestStreak = 0, elapsed = 0;
  int baseScore = 0, streakBonus = 0;
  bool lock = false;
  String fb = '';
  Color fbCol = Pal.accent;
  Timer? tm;
  RunResult? result;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void dispose() {
    tm?.cancel();
    super.dispose();
  }

  void _reset() {
    tm?.cancel();
    cards = [...em, ...em]..shuffle();
    open = [];
    done = {};
    moves = 0;
    streak = 0;
    bestStreak = 0;
    elapsed = 0;
    baseScore = 0;
    streakBonus = 0;
    lock = false;
    fb = '';
    result = null;
    tm = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && result == null) setState(() => elapsed++);
    });
  }

  void _tap(int i) {
    if (lock || open.contains(i) || done.contains(i) || result != null) return;
    tapGood();
    setState(() => open.add(i));
    if (open.length == 2) {
      moves++;
      if (cards[open[0]] == cards[open[1]]) {
        streak++;
        if (streak > bestStreak) bestStreak = streak;
        final pts = 15;
        final bonus = streak >= 2 ? (streak - 1) * 8 : 0;
        baseScore += pts;
        streakBonus += bonus;
        fb = bonus > 0 ? 'Match! +$pts (+$bonus combo)' : 'Match! +$pts';
        fbCol = Pal.good;
        setState(() {
          done.addAll(open);
          open = [];
        });
        if (done.length == cards.length) {
          tm?.cancel();
          tapWin();
          final speedBonus = max(0, (55 - elapsed) * 2);
          final acc = min(100, (em.length * 100 / max(1, moves)).round());
          final wrong = max(0, moves - em.length);
          result = Store.i.recordRun(
            id: 'twin',
            title: 'Twin Flip',
            target: 200,
            baseScore: baseScore,
            speedBonus: speedBonus,
            streakBonus: streakBonus,
            accuracyPct: acc,
            bestStreak: bestStreak,
            correct: em.length,
            wrong: wrong,
            durationSec: elapsed,
            extraLabel: 'Moves',
            extraValue: '$moves',
          );
          setState(() {});
        }
      } else {
        tapBad();
        streak = 0;
        fb = 'Not a pair';
        fbCol = Pal.bad;
        lock = true;
        Future.delayed(const Duration(milliseconds: 650), () {
          if (!mounted) return;
          setState(() {
            open = [];
            lock = false;
          });
        });
      }
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(
          title: const Text('Twin Flip'),
          actions: [
            IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: () => setState(_reset)),
          ],
        ),
        body: result != null
            ? GameResultView(result: result!, onReplay: () => setState(_reset))
            : Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  GameHud(
                    score: baseScore + streakBonus,
                    streak: streak,
                    progress: done.length / cards.length,
                    timeLabel: '${elapsed}s',
                    badgeText: '${done.length ~/ 2}/${em.length} pairs',
                  ),
                  const SizedBox(height: 10),
                  FeedbackPill(text: fb, color: fbCol),
                  const SizedBox(height: 10),
                  Expanded(
                    child: GridView.count(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      children: [
                        for (var i = 0; i < cards.length; i++) _cardTile(i),
                      ],
                    ),
                  ),
                ]),
              ),
      );

  Widget _cardTile(int i) {
    final isDone = done.contains(i);
    final isOpen = open.contains(i);
    final shown = isDone || isOpen;
    return GestureDetector(
      onTap: () => _tap(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isDone
              ? Pal.good.withOpacity(.22)
              : isOpen
                  ? Pal.cardHi
                  : Pal.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDone
                ? Pal.good
                : isOpen
                    ? Pal.accent
                    : Colors.white12,
            width: shown ? 2 : 1,
          ),
          boxShadow: isOpen ? [BoxShadow(color: Pal.accent.withOpacity(.28), blurRadius: 10)] : null,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
          child: shown
              ? Text(cards[i], key: ValueKey('o$i'), style: const TextStyle(fontSize: 34))
              : Icon(Icons.auto_awesome_rounded, key: ValueKey('c$i'), color: Pal.accent.withOpacity(.4), size: 24),
        ),
      ),
    );
  }
}

// =============================================================================
// 2. DIGIT ECHO — Sequence Recall with 3 Lives, Countdown Bar & Backspace
// =============================================================================
class DigitEcho extends StatefulWidget {
  const DigitEcho({super.key});
  @override
  State<DigitEcho> createState() => _DigitEchoState();
}

class _DigitEchoState extends State<DigitEcho> {
  final r = Random();
  int level = 1, maxSpan = 3, lives = 3;
  int streak = 0, bestStreak = 0, correct = 0, wrong = 0;
  int baseScore = 0, speedBonus = 0, streakBonus = 0;
  String seq = '', input = '', fb = '';
  Color fbCol = Pal.accent;
  bool showing = true, roundDone = false;
  double showProgress = 1.0;
  DateTime? sessionStart, inputStart;
  Timer? tm;
  RunResult? result;

  @override
  void initState() {
    super.initState();
    _resetSession();
  }

  @override
  void dispose() {
    tm?.cancel();
    super.dispose();
  }

  void _resetSession() {
    tm?.cancel();
    level = 1;
    maxSpan = 3;
    lives = 3;
    streak = 0;
    bestStreak = 0;
    correct = 0;
    wrong = 0;
    baseScore = 0;
    speedBonus = 0;
    streakBonus = 0;
    fb = '';
    result = null;
    sessionStart = DateTime.now();
    _startRound();
  }

  void _startRound() {
    tm?.cancel();
    final len = level + 2;
    seq = List.generate(len, (_) => r.nextInt(10)).join();
    input = '';
    showing = true;
    roundDone = false;
    showProgress = 1.0;
    fb = 'Memorise $len digits';
    fbCol = Pal.gold;

    final totalMs = 900 + len * 580;
    const stepMs = 50;
    var elapsedMs = 0;
    tm = Timer.periodic(const Duration(milliseconds: stepMs), (_) {
      if (!mounted) return;
      elapsedMs += stepMs;
      if (elapsedMs >= totalMs) {
        tm?.cancel();
        setState(() {
          showing = false;
          showProgress = 0;
          fb = 'Enter the sequence';
          fbCol = Pal.accent;
          inputStart = DateTime.now();
        });
      } else {
        setState(() => showProgress = 1 - elapsedMs / totalMs);
      }
    });
  }

  void _press(int d) {
    if (showing || roundDone || result != null) return;
    tapGood();
    setState(() {
      input += '$d';
      if (input.length == seq.length) _evaluate();
    });
  }

  void _backspace() {
    if (showing || roundDone || input.isEmpty) return;
    tapGood();
    setState(() => input = input.substring(0, input.length - 1));
  }

  void _evaluate() {
    roundDone = true;
    if (input == seq) {
      correct++;
      streak++;
      if (streak > bestStreak) bestStreak = streak;
      if (seq.length > maxSpan) maxSpan = seq.length;
      final pts = seq.length * 10;
      final sBonus = streak >= 2 ? streak * 6 : 0;
      final elapsedMs = inputStart == null ? 4000 : DateTime.now().difference(inputStart!).inMilliseconds;
      final fast = max(0, (seq.length * 900 - elapsedMs) ~/ 180);
      baseScore += pts;
      streakBonus += sBonus;
      speedBonus += fast;
      fb = 'Exact! +$pts${sBonus > 0 ? " (+$sBonus streak)" : ""}';
      fbCol = Pal.good;
      level++;
      tapGood();
      Future.delayed(const Duration(milliseconds: 950), () {
        if (mounted && result == null) setState(_startRound);
      });
    } else {
      wrong++;
      streak = 0;
      lives--;
      fb = 'Missed — it was $seq';
      fbCol = Pal.bad;
      tapBad();
      if (lives <= 0) {
        Future.delayed(const Duration(milliseconds: 900), () {
          if (!mounted) return;
          _finish();
        });
      } else {
        level = max(1, level - 1);
        Future.delayed(const Duration(milliseconds: 1200), () {
          if (mounted && result == null) setState(_startRound);
        });
      }
    }
  }

  void _finish() {
    tm?.cancel();
    tapWin();
    final dur = max(1, DateTime.now().difference(sessionStart ?? DateTime.now()).inSeconds);
    final tot = correct + wrong;
    final acc = tot == 0 ? 0 : (correct * 100 / tot).round();
    result = Store.i.recordRun(
      id: 'digit',
      title: 'Digit Echo',
      target: 240,
      baseScore: baseScore,
      speedBonus: speedBonus,
      streakBonus: streakBonus,
      accuracyPct: acc,
      bestStreak: bestStreak,
      correct: correct,
      wrong: wrong,
      durationSec: dur,
      extraLabel: 'Max Span',
      extraValue: '$maxSpan digits',
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text('Digit Echo · Lv $level')),
        body: result != null
            ? GameResultView(result: result!, onReplay: () => setState(_resetSession))
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  GameHud(
                    score: baseScore + speedBonus + streakBonus,
                    streak: streak,
                    lives: lives,
                    progress: showing ? showProgress : null,
                    badgeText: '${seq.length} digits',
                  ),
                  const SizedBox(height: 12),
                  FeedbackPill(text: fb, color: fbCol),
                  const Spacer(),
                  if (showing)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
                      decoration: BoxDecoration(
                        color: Pal.cardHi,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Pal.accent.withOpacity(.5)),
                      ),
                      child: Text(
                        seq.split('').join(' '),
                        style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, letterSpacing: 4),
                      ),
                    )
                  else
                    Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                      for (var i = 0; i < seq.length; i++)
                        Container(
                          width: 44,
                          height: 54,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Pal.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: roundDone
                                  ? (i < input.length && input[i] == seq[i] ? Pal.good : Pal.bad)
                                  : (i == input.length ? Pal.accent : Colors.white24),
                              width: 2,
                            ),
                          ),
                          child: Text(
                            i < input.length ? input[i] : '',
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                          ),
                        ),
                    ]),
                  const Spacer(),
                  IgnorePointer(
                    ignoring: showing || roundDone,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: (showing || roundDone) ? 0.35 : 1.0,
                      child: Column(children: [
                        for (final row in const [
                          [1, 2, 3],
                          [4, 5, 6],
                          [7, 8, 9],
                        ])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              for (final d in row)
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  child: SizedBox(
                                    width: 78,
                                    height: 54,
                                    child: FilledButton.tonal(
                                      onPressed: () => _press(d),
                                      child: Text('$d', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ),
                            ]),
                          ),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const SizedBox(width: 90),
                          SizedBox(
                            width: 78,
                            height: 54,
                            child: FilledButton.tonal(
                              onPressed: () => _press(0),
                              child: const Text('0', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 78,
                            height: 54,
                            child: OutlinedButton(
                              onPressed: _backspace,
                              child: const Icon(Icons.backspace_outlined),
                            ),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 12),
                ]),
              ),
      );
}

// =============================================================================
// 3. SPARK REFLEX — 5-Round Reaction & Consistency Test
// =============================================================================
class SparkReflex extends StatefulWidget {
  const SparkReflex({super.key});
  @override
  State<SparkReflex> createState() => _SparkReflexState();
}

class _SparkReflexState extends State<SparkReflex> {
  static const totalRounds = 5;
  final r = Random();
  String state = 'idle'; // idle, wait, go, early
  DateTime? t0, sessionStart;
  List<int> times = [];
  int earlyTaps = 0, streak = 0, bestStreak = 0;
  Timer? tm;
  RunResult? result;

  @override
  void dispose() {
    tm?.cancel();
    super.dispose();
  }

  void _reset() {
    tm?.cancel();
    state = 'idle';
    times = [];
    earlyTaps = 0;
    streak = 0;
    bestStreak = 0;
    result = null;
    sessionStart = null;
  }

  void _tap() {
    if (result != null) return;
    sessionStart ??= DateTime.now();
    if (state == 'idle' || state == 'early') {
      state = 'wait';
      tm = Timer(Duration(milliseconds: 1100 + r.nextInt(2600)), () {
        if (!mounted) return;
        setState(() {
          state = 'go';
          t0 = DateTime.now();
        });
      });
    } else if (state == 'wait') {
      tm?.cancel();
      tapBad();
      earlyTaps++;
      streak = 0;
      state = 'early';
    } else {
      final ms = DateTime.now().difference(t0!).inMilliseconds;
      tapGood();
      times.add(ms);
      streak++;
      if (streak > bestStreak) bestStreak = streak;
      state = 'idle';
      if (times.length >= totalRounds) {
        _finish();
        return;
      }
    }
    setState(() {});
  }

  void _finish() {
    tm?.cancel();
    tapWin();
    final avg = (times.reduce((a, b) => a + b) / times.length).round();
    final fastest = times.reduce(min);
    final spread = times.reduce(max) - fastest;
    final baseScore = max(0, (650 - avg)); // e.g., 250ms => 400 pts
    final speedBonus = max(0, (360 - fastest) ~/ 2);
    final consistencyBonus = max(0, (180 - spread) ~/ 2);
    final acc = ((times.length * 100) / (times.length + earlyTaps)).round();
    final dur = max(1, DateTime.now().difference(sessionStart ?? DateTime.now()).inSeconds);

    result = Store.i.recordRun(
      id: 'spark',
      title: 'Spark Reflex',
      target: 480,
      baseScore: baseScore,
      speedBonus: speedBonus,
      streakBonus: consistencyBonus,
      accuracyPct: acc,
      bestStreak: bestStreak,
      correct: times.length,
      wrong: earlyTaps,
      durationSec: dur,
      extraLabel: 'Avg / Best',
      extraValue: '${avg}ms / ${fastest}ms',
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext c) {
    final bg = {
      'idle': Pal.card,
      'wait': const Color(0xFFB91C1C),
      'go': const Color(0xFF15803D),
      'early': const Color(0xFFD97706),
    }[state]!;
    final title = {
      'idle': times.isEmpty ? 'Tap anywhere to begin' : '${times.last} ms!\nTap for round ${times.length + 1}/$totalRounds',
      'wait': 'Wait for GREEN…',
      'go': 'TAP NOW!',
      'early': 'Too early!\nTap to retry round',
    }[state]!;

    return Scaffold(
      appBar: AppBar(title: Text('Spark Reflex · ${times.length}/$totalRounds')),
      body: result != null
          ? GameResultView(result: result!, onReplay: () => setState(_reset))
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < totalRounds; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: i < times.length ? Pal.accent.withOpacity(.2) : Pal.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: i < times.length ? Pal.accent : Colors.white12),
                      ),
                      child: Text(
                        i < times.length ? '${times[i]}ms' : '#${i + 1}',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: i < times.length ? Pal.accent : Colors.white54),
                      ),
                    ),
                ]),
              ),
              Expanded(
                child: GestureDetector(
                  onTapDown: (_) => _tap(),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white24),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold, height: 1.3),
                    ),
                  ),
                ),
              ),
            ]),
    );
  }
}
