import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core.dart';
import 'game_ui.dart';

// =============================================================================
// 10. VANISH (Kim's Game) — Visual Object Recall with 3 Lives, Countdown & Combos
// =============================================================================
class Vanish extends StatefulWidget {
  const Vanish({super.key});
  @override
  State<Vanish> createState() => _VanishState();
}

class _VanishState extends State<Vanish> {
  static const pool = [
    '🍎', '🚀', '🐱', '⚽', '🎸', '🌵', '🍕', '💎', '🔑', '📖', '🎩', '🕰️',
    '🍄', '🧲', '🪁', '🦉', '🧸', '☂️', '🔔', '🍋', '🎲', '🪙', '🧭', '🦊'
  ];
  int level = 1, maxObjs = 4, lives = 3;
  int streak = 0, bestStreak = 0, totalHit = 0, totalWrong = 0;
  int baseScore = 0, speedBonus = 0, streakBonus = 0;
  List<String> items = [], options = [];
  Set<String> picked = {};
  String phase = 'show', fb = '';
  Color fbCol = Pal.gold;
  double showProgress = 1.0;
  DateTime? sessionStart, pickStart;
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
    maxObjs = 4;
    lives = 3;
    streak = 0;
    bestStreak = 0;
    totalHit = 0;
    totalWrong = 0;
    baseScore = 0;
    speedBonus = 0;
    streakBonus = 0;
    result = null;
    sessionStart = DateTime.now();
    _startRound();
  }

  void _startRound() {
    tm?.cancel();
    final p = [...pool]..shuffle();
    final n = min(10, 3 + level);
    items = p.take(n).toList();
    options = [...items, ...p.skip(n).take(n)]..shuffle();
    picked = {};
    phase = 'show';
    showProgress = 1.0;
    fb = 'Memorise all $n objects';
    fbCol = Pal.gold;

    final totalMs = 2600 + n * 750;
    const stepMs = 50;
    var el = 0;
    tm = Timer.periodic(const Duration(milliseconds: stepMs), (_) {
      if (!mounted) return;
      el += stepMs;
      if (el >= totalMs) {
        _goPick();
      } else {
        setState(() => showProgress = 1 - el / totalMs);
      }
    });
  }

  void _goPick() {
    tm?.cancel();
    pickStart = DateTime.now();
    setState(() {
      phase = 'pick';
      showProgress = 0;
      fb = 'Select the ${items.length} objects you saw';
      fbCol = Pal.accent;
    });
  }

  void _check() {
    final targetSet = items.toSet();
    final hit = picked.intersection(targetSet).length;
    final wrongPick = picked.length - hit;
    final missed = items.length - hit;
    final perfect = wrongPick == 0 && missed == 0;

    totalHit += hit;
    totalWrong += wrongPick + missed;

    if (perfect) {
      tapGood();
      streak++;
      if (streak > bestStreak) bestStreak = streak;
      if (items.length > maxObjs) maxObjs = items.length;
      final pts = items.length * 12;
      final sBonus = streak >= 2 ? streak * 8 : 0;
      final ms = pickStart == null ? 8000 : DateTime.now().difference(pickStart!).inMilliseconds;
      final fast = max(0, (items.length * 1400 - ms) ~/ 220);
      baseScore += pts;
      streakBonus += sBonus;
      speedBonus += fast;
      fb = 'Perfect $hit/${items.length}! +${pts + sBonus + fast}';
      fbCol = Pal.good;
      level++;
    } else {
      tapBad();
      streak = 0;
      lives--;
      baseScore += max(0, hit * 5 - wrongPick * 3);
      fb = '$hit right · $wrongPick wrong · $missed missed';
      fbCol = Pal.bad;
      level = max(1, level - 1);
    }

    setState(() => phase = 'review');
  }

  void _nextOrFinish() {
    if (lives <= 0) {
      tapWin();
      final dur = max(1, DateTime.now().difference(sessionStart ?? DateTime.now()).inSeconds);
      final tot = totalHit + totalWrong;
      final acc = tot == 0 ? 0 : (totalHit * 100 / tot).round();
      result = Store.i.recordRun(
        id: 'vanish',
        title: 'Vanish',
        target: 260,
        baseScore: baseScore,
        speedBonus: speedBonus,
        streakBonus: streakBonus,
        accuracyPct: acc,
        bestStreak: bestStreak,
        correct: totalHit,
        wrong: totalWrong,
        durationSec: dur,
        extraLabel: 'Peak Set',
        extraValue: '$maxObjs items',
      );
      setState(() {});
    } else {
      setState(_startRound);
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text('Vanish · Lv $level')),
        body: result != null
            ? GameResultView(result: result!, onReplay: () => setState(_resetSession))
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  GameHud(
                    score: baseScore + speedBonus + streakBonus,
                    streak: streak,
                    lives: lives,
                    progress: phase == 'show' ? showProgress : picked.length / max(1, items.length),
                    badgeText: '${items.length} items',
                  ),
                  const SizedBox(height: 10),
                  FeedbackPill(text: fb, color: fbCol),
                  const SizedBox(height: 14),
                  Expanded(
                    child: phase == 'show'
                        ? Center(
                            child: Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
                              for (final e in items)
                                Container(
                                  width: 74,
                                  height: 74,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: Pal.cardHi,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: Pal.accent.withOpacity(.45)),
                                  ),
                                  child: Text(e, style: const TextStyle(fontSize: 40)),
                                ),
                            ]),
                          )
                        : SingleChildScrollView(
                            child: Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
                              for (final e in options) _optionTile(e),
                            ]),
                          ),
                  ),
                  const SizedBox(height: 12),
                  if (phase == 'show')
                    SizedBox(
                      height: 52,
                      child: OutlinedButton(onPressed: _goPick, child: const Text('I\'m ready — Hide now')),
                    )
                  else if (phase == 'pick')
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: picked.isEmpty ? null : _check,
                        child: Text('Check (${picked.length}/${items.length} selected)'),
                      ),
                    )
                  else
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: _nextOrFinish,
                        child: Text(lives <= 0 ? 'See Full Score Breakdown' : 'Next Round'),
                      ),
                    ),
                ]),
              ),
      );

  Widget _optionTile(String e) {
    final isSel = picked.contains(e);
    final isTarget = items.contains(e);
    Color bg = Pal.card;
    Color border = Colors.white12;
    if (phase == 'pick' && isSel) {
      bg = Pal.accent.withOpacity(.24);
      border = Pal.accent;
    } else if (phase == 'review') {
      if (isSel && isTarget) {
        bg = Pal.good.withOpacity(.26);
        border = Pal.good;
      } else if (isSel && !isTarget) {
        bg = Pal.bad.withOpacity(.26);
        border = Pal.bad;
      } else if (!isSel && isTarget) {
        bg = Pal.gold.withOpacity(.22);
        border = Pal.gold;
      }
    }

    return GestureDetector(
      onTap: phase == 'pick'
          ? () {
              tapGood();
              setState(() => isSel ? picked.remove(e) : picked.add(e));
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 68,
        height: 68,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border, width: (isSel || (phase == 'review' && isTarget)) ? 2 : 1),
        ),
        child: Text(e, style: const TextStyle(fontSize: 34)),
      ),
    );
  }
}

// ---------- RecallBoxes System ----------
class RecallBoxes extends StatefulWidget {
  const RecallBoxes({super.key});
  @override
  State<RecallBoxes> createState() => _Lei();
}

class _Lei extends State<RecallBoxes> {
  static const gaps = [1, 2, 4, 8, 16]; // days between reviews per box
  List<Map<String, dynamic>> cards = [];
  List<int> queue = [];
  bool reveal = false;

  int get today => DateTime.now().millisecondsSinceEpoch ~/ 86400000;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = (await SharedPreferences.getInstance()).getString('leitner');
    if (s != null) setState(() => cards = (jsonDecode(s) as List).cast<Map<String, dynamic>>());
  }

  Future<void> save() async => (await SharedPreferences.getInstance()).setString('leitner', jsonEncode(cards));

  void startReview() => setState(() {
        queue = [for (var i = 0; i < cards.length; i++) if (cards[i]['due'] <= today) i]..shuffle();
        reveal = false;
      });

  void answer(bool ok) {
    final card = cards[queue.removeAt(0)];
    card['box'] = ok ? min<int>(5, (card['box'] as int) + 1) : 1;
    card['due'] = today + (ok ? gaps[card['box'] - 1] : 0);
    save();
    if (ok) Store.i.tool('boxes', 6);
    setState(() => reveal = false);
  }

  Future<void> add() async {
    final q = TextEditingController(), a = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('New card'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: q, decoration: const InputDecoration(labelText: 'Question')),
          TextField(controller: a, decoration: const InputDecoration(labelText: 'Answer')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Add')),
        ],
      ),
    );
    if (ok == true && q.text.trim().isNotEmpty) {
      cards.add({'q': q.text.trim(), 'a': a.text.trim(), 'box': 1, 'due': today});
      save();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext c) {
    final due = cards.where((x) => x['due'] <= today).length;
    Widget body;
    if (queue.isNotEmpty) {
      final card = cards[queue.first];
      body = Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Text('Box ${card['box']} · ${queue.length} left'),
          const Spacer(),
          Text(card['q'], textAlign: TextAlign.center, style: Theme.of(c).textTheme.headlineMedium),
          const SizedBox(height: 24),
          if (reveal) Text(card['a'], textAlign: TextAlign.center, style: Theme.of(c).textTheme.titleLarge),
          const Spacer(),
          if (!reveal)
            FilledButton(onPressed: () => setState(() => reveal = true), child: const Text('Show answer'))
          else
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => answer(false), child: const Text('Missed'))),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(onPressed: () => answer(true), child: const Text('Got it'))),
            ]),
        ]),
      );
    } else {
      body = Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(spacing: 8, children: [
            for (var b = 1; b <= 5; b++) Chip(label: Text('Box $b: ${cards.where((x) => x['box'] == b).length}')),
          ]),
        ),
        FilledButton(onPressed: due == 0 ? null : startReview, child: Text('Review $due due')),
        Expanded(
          child: ListView(children: [
            for (final x in cards) ListTile(title: Text(x['q']), subtitle: Text(x['a']), trailing: Text('Box ${x['box']}')),
          ]),
        ),
      ]);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Recall Boxes')),
      body: body,
      floatingActionButton: queue.isEmpty ? FloatingActionButton(onPressed: add, child: const Icon(Icons.add)) : null,
    );
  }
}

// ---------- BrainDump Method ----------
class BrainDump extends StatefulWidget {
  const BrainDump({super.key});
  @override
  State<BrainDump> createState() => _Blur();
}

class _Blur extends State<BrainDump> {
  final notes = TextEditingController(), blurt = TextEditingController();
  int phase = 0; // 0 paste notes, 1 study, 2 blurt, 3 result

  Set<String> words(String s) =>
      RegExp(r"[a-zA-Z0-9']{4,}").allMatches(s.toLowerCase()).map((m) => m.group(0)!).toSet();

  Widget field(TextEditingController ctl, String hint) => Expanded(
        child: TextField(
          controller: ctl,
          maxLines: null,
          expands: true,
          textAlignVertical: TextAlignVertical.top,
          decoration: InputDecoration(border: const OutlineInputBorder(), hintText: hint),
        ),
      );

  @override
  Widget build(BuildContext c) {
    final List<Widget> kids;
    if (phase == 0) {
      kids = [
        field(notes, 'Paste or type the notes you want to learn'),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => setState(() => phase = 1), child: const Text('Start studying')),
      ];
    } else if (phase == 1) {
      kids = [
        Expanded(child: SingleChildScrollView(child: Text(notes.text, style: const TextStyle(fontSize: 18)))),
        const SizedBox(height: 12),
        FilledButton(
            onPressed: () => setState(() {
                  blurt.clear();
                  phase = 2;
                }),
            child: const Text('Hide notes & blurt')),
      ];
    } else if (phase == 2) {
      kids = [
        field(blurt, 'Write everything you remember…'),
        const SizedBox(height: 12),
        FilledButton(
            onPressed: () {
              final n = words(notes.text), b = words(blurt.text);
              final pct = n.isEmpty ? 0 : (n.intersection(b).length * 100 / n.length).round();
              Store.i.tool('dump', 10 + pct ~/ 4);
              setState(() => phase = 3);
            },
            child: const Text('Check')),
      ];
    } else {
      final n = words(notes.text), b = words(blurt.text);
      final missed = n.difference(b);
      final pct = n.isEmpty ? 0 : ((n.length - missed.length) * 100 / n.length).round();
      kids = [
        Text('Recalled $pct% of key words', style: Theme.of(c).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('Missed words:'),
        Expanded(
          child: SingleChildScrollView(
            child: Wrap(spacing: 6, runSpacing: 6, children: [for (final w in missed) Chip(label: Text(w))]),
          ),
        ),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => setState(() => phase = 1), child: const Text('Re-study'))),
          const SizedBox(width: 12),
          Expanded(
              child: FilledButton(
                  onPressed: () => setState(() {
                        notes.clear();
                        phase = 0;
                      }),
                  child: const Text('New topic'))),
        ]),
      ];
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Brain Dump')),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids)),
    );
  }
}
