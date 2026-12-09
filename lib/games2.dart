import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'core.dart';

// ---------- InkClash (attention / flexibility) ----------
class InkClash extends StatefulWidget {
  const InkClash({super.key});
  @override
  State<InkClash> createState() => _InkClash();
}

class _InkClash extends State<InkClash> {
  static const names = ['RED', 'BLUE', 'GREEN', 'YELLOW'];
  static const cols = [Colors.red, Colors.blue, Colors.green, Colors.amber];
  final r = Random();
  int word = 0, ink = 0, score = 0, left = 30;
  bool over = false;
  Timer? t;

  @override
  void initState() {
    super.initState();
    start();
  }

  void next() {
    word = r.nextInt(4);
    ink = r.nextInt(4);
  }

  void start() {
    score = 0;
    left = 30;
    over = false;
    next();
    t?.cancel();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (--left <= 0) {
          over = true;
          t?.cancel();
          Store.i.record('ink', max(0, score));
        }
      });
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text('Ink Clash · ${left}s · $score')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: over
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('Final score: $score', style: Theme.of(c).textTheme.headlineMedium),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () => setState(start), child: const Text('Again')),
                ])
              : Column(children: [
                  const Spacer(),
                  const Text('Tap the COLOUR of the ink, not the word'),
                  const SizedBox(height: 16),
                  Text(names[word], style: TextStyle(fontSize: 64, fontWeight: FontWeight.bold, color: cols[ink])),
                  const Spacer(),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    for (var i = 0; i < 4; i++)
                      SizedBox(
                        width: 150,
                        height: 56,
                        child: FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: cols[i]),
                          onPressed: () => setState(() {
                            score += i == ink ? 1 : -1;
                            next();
                          }),
                          child: Text(names[i]),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 24),
                ]),
        ),
      );
}

// ---------- 2-Back (working memory) ----------
class BackTrack extends StatefulWidget {
  const BackTrack({super.key});
  @override
  State<BackTrack> createState() => _NB();
}

class _NB extends State<BackTrack> {
  static const n = 2, total = 20, letters = 'BCDFGHKLMNPRST';
  final r = Random();
  final seq = <String>[];
  int idx = -1, hits = 0, miss = 0, fa = 0;
  bool pressed = false, over = false;
  Timer? t;

  @override
  void initState() {
    super.initState();
    tick();
    t = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      if (mounted) setState(tick);
    });
  }

  bool isMatch(int i) => i >= n && seq[i] == seq[i - n];

  void tick() {
    if (idx >= 0) {
      final m = isMatch(idx);
      if (m && pressed) hits++;
      if (m && !pressed) miss++;
      if (!m && pressed) fa++;
    }
    if (idx + 1 >= total) {
      over = true;
      t?.cancel();
      Store.i.record('track', max(0, hits * 10 - fa * 5 - miss * 3));
      return;
    }
    idx++;
    pressed = false;
    seq.add(idx >= n && r.nextDouble() < 0.3 ? seq[idx - n] : letters[r.nextInt(letters.length)]);
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text('Back Track · ${min(idx + 1, total)}/$total')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: over
              ? Center(
                  child: Text('Hits $hits · Missed $miss · False alarms $fa',
                      textAlign: TextAlign.center, style: Theme.of(c).textTheme.headlineSmall))
              : Column(children: [
                  const Text('Press MATCH if this letter equals the one two steps ago'),
                  const Spacer(),
                  Text(seq[idx], style: const TextStyle(fontSize: 120, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 64,
                    child: FilledButton(
                      onPressed: pressed ? null : () => setState(() => pressed = true),
                      child: const Text('MATCH'),
                    ),
                  ),
                ]),
        ),
      );
}

// ---------- GlowGrid blocks (spatial memory) ----------
class GlowGrid extends StatefulWidget {
  const GlowGrid({super.key});
  @override
  State<GlowGrid> createState() => _GlowGrid();
}

class _GlowGrid extends State<GlowGrid> {
  final r = Random();
  int level = 1, pos = 0;
  List<int> seq = [];
  int? lit;
  bool watching = true;
  String msg = '';

  @override
  void initState() {
    super.initState();
    play();
  }

  Future<void> play() async {
    seq = List.generate(level + 2, (_) => r.nextInt(9));
    pos = 0;
    msg = '';
    watching = true;
    await Future.delayed(const Duration(milliseconds: 600));
    for (final s in seq) {
      if (!mounted) return;
      setState(() => lit = s);
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      setState(() => lit = null);
      await Future.delayed(const Duration(milliseconds: 250));
    }
    if (mounted) setState(() => watching = false);
  }

  void tap(int i) {
    if (watching) return;
    setState(() {
      if (seq[pos] == i) {
        if (++pos == seq.length) {
          level++;
          Store.i.record('glow', level);
          msg = 'Nice!';
          watching = true;
          Future.delayed(const Duration(milliseconds: 800), () {
            if (mounted) play();
          });
        }
      } else {
        level = max(1, level - 1);
        msg = 'Missed';
        watching = true;
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) play();
        });
      }
    });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text('Glow Grid · Lv $level')),
        body: Column(children: [
          Padding(padding: const EdgeInsets.all(16), child: Text(msg.isNotEmpty ? msg : watching ? 'Watch…' : 'Repeat the pattern')),
          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              padding: const EdgeInsets.all(16),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                for (var i = 0; i < 9; i++)
                  GestureDetector(
                    onTap: () => tap(i),
                    child: Container(
                      decoration: BoxDecoration(
                        color: lit == i ? Colors.amber : Pal.accent.withOpacity(.55),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ]),
      );
}

// ---------- Quick Math (processing speed) ----------
class BlitzSums extends StatefulWidget {
  const BlitzSums({super.key});
  @override
  State<BlitzSums> createState() => _QM();
}

class _QM extends State<BlitzSums> {
  final r = Random();
  String q = '';
  int ans = 0, score = 0, left = 45;
  List<int> opts = [];
  bool over = false;
  Timer? t;

  @override
  void initState() {
    super.initState();
    start();
  }

  void next() {
    final a = r.nextInt(12) + 2, b = r.nextInt(12) + 2;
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
        q = '$a × $b';
        ans = a * b;
    }
    final s = {ans};
    while (s.length < 4) {
      s.add(ans + r.nextInt(11) - 5);
    }
    opts = s.toList()..shuffle();
  }

  void start() {
    score = 0;
    left = 45;
    over = false;
    next();
    t?.cancel();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (--left <= 0) {
          over = true;
          t?.cancel();
          Store.i.record('blitz', max(0, score));
        }
      });
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text('Blitz Sums · ${left}s · $score')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: over
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('Solved: $score', style: Theme.of(c).textTheme.headlineMedium),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () => setState(start), child: const Text('Again')),
                ])
              : Column(children: [
                  const Spacer(),
                  Text(q, style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    for (final o in opts)
                      SizedBox(
                        width: 150,
                        height: 60,
                        child: OutlinedButton(
                          onPressed: () => setState(() {
                            score += o == ans ? 1 : 0;
                            next();
                          }),
                          child: Text('$o', style: const TextStyle(fontSize: 22)),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 24),
                ]),
        ),
      );
}
