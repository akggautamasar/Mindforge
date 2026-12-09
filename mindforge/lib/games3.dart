import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'core.dart';

// ---------- Rule Shift (cognitive flexibility) ----------
class RuleShift extends StatefulWidget {
  const RuleShift({super.key});
  @override
  State<RuleShift> createState() => _RS();
}

class _RS extends State<RuleShift> {
  static const cols = [Color(0xFFEF4444), Color(0xFF3B82F6)];
  final r = Random();
  int rule = 0, col = 0, shp = 0, run = 4, score = 0, left = 30;
  bool over = false;
  Timer? t;

  @override
  void initState() {
    super.initState();
    start();
  }

  void next() {
    if (--run <= 0) {
      rule = 1 - rule;
      run = 3 + r.nextInt(3);
    }
    col = r.nextInt(2);
    shp = r.nextInt(2);
  }

  void start() {
    score = 0;
    left = 30;
    over = false;
    rule = r.nextInt(2);
    run = 4;
    col = r.nextInt(2);
    shp = r.nextInt(2);
    t?.cancel();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (--left <= 0) {
          over = true;
          t?.cancel();
          Store.i.record('rule', max(0, score));
        }
      });
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  void ans(int v) => setState(() {
        score += v == (rule == 0 ? col : shp) ? 1 : -1;
        next();
      });

  @override
  Widget build(BuildContext c) {
    final labels = rule == 0 ? ['Red', 'Blue'] : ['Circle', 'Square'];
    return Scaffold(
      appBar: AppBar(title: Text('Rule Shift · ${left}s · $score')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: over
            ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('Score: $score', style: Theme.of(c).textTheme.headlineMedium),
                const SizedBox(height: 16),
                FilledButton(onPressed: () => setState(start), child: const Text('Again')),
              ])
            : Column(children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: rule == 0 ? Pal.gold.withOpacity(.2) : Colors.purple.withOpacity(.25),
                      borderRadius: BorderRadius.circular(14)),
                  child: Text(rule == 0 ? 'Rule: match the COLOUR' : 'Rule: match the SHAPE',
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                const Spacer(),
                Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                      color: cols[col],
                      shape: shp == 0 ? BoxShape.circle : BoxShape.rectangle,
                      borderRadius: shp == 1 ? BorderRadius.circular(14) : null),
                ),
                const Spacer(),
                Row(children: [
                  for (var i = 0; i < 2; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: SizedBox(
                            height: 60,
                            child: FilledButton.tonal(onPressed: () => ans(i), child: Text(labels[i], style: const TextStyle(fontSize: 18)))),
                      ),
                    ),
                ]),
                const SizedBox(height: 24),
              ]),
      ),
    );
  }
}

// ---------- Odd Tile (visual search) ----------
class OddTile extends StatefulWidget {
  const OddTile({super.key});
  @override
  State<OddTile> createState() => _OT();
}

class _OT extends State<OddTile> {
  final r = Random();
  int level = 1, score = 0, left = 30, odd = 0;
  double hue = 0;
  bool over = false;
  Timer? t;

  int get n => min(6, 3 + level ~/ 3);
  double get diff => max(.04, .2 - level * .012);

  @override
  void initState() {
    super.initState();
    start();
  }

  void gen() {
    hue = r.nextDouble() * 360;
    odd = r.nextInt(n * n);
  }

  void start() {
    level = 1;
    score = 0;
    left = 30;
    over = false;
    gen();
    t?.cancel();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (--left <= 0) {
          over = true;
          t?.cancel();
          Store.i.record('odd', score);
        }
      });
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  void tap(int i) => setState(() {
        if (i == odd) {
          score++;
          level++;
        } else {
          level = max(1, level - 1);
        }
        gen();
      });

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text('Odd Tile · ${left}s · $score')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: over
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('Found: $score', style: Theme.of(c).textTheme.headlineMedium),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () => setState(start), child: const Text('Again')),
                ])
              : Column(children: [
                  const Text('Tap the tile with a different shade'),
                  const SizedBox(height: 12),
                  AspectRatio(
                    aspectRatio: 1,
                    child: GridView.count(
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: n,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      children: [
                        for (var i = 0; i < n * n; i++)
                          GestureDetector(
                            onTap: () => tap(i),
                            child: Container(
                              decoration: BoxDecoration(
                                color: HSLColor.fromAHSL(1, hue, .6, i == odd ? .5 + diff : .5).toColor(),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ]),
        ),
      );
}
