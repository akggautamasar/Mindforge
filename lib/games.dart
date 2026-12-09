import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'core.dart';

// ---------- Memory Match ----------
class TwinFlip extends StatefulWidget {
  const TwinFlip({super.key});
  @override
  State<TwinFlip> createState() => _MM();
}

class _MM extends State<TwinFlip> {
  static const em = ['🍎', '🚀', '🐱', '⚽', '🎸', '🌵', '🍕', '💎'];
  late List<String> cards;
  List<int> open = [];
  Set<int> done = {};
  int moves = 0;
  bool lock = false;

  @override
  void initState() {
    super.initState();
    reset();
  }

  void reset() {
    cards = [...em, ...em]..shuffle();
    open = [];
    done = {};
    moves = 0;
    lock = false;
  }

  void tap(int i) {
    if (lock || open.contains(i) || done.contains(i)) return;
    setState(() => open.add(i));
    if (open.length == 2) {
      moves++;
      if (cards[open[0]] == cards[open[1]]) {
        setState(() {
          done.addAll(open);
          open = [];
        });
        if (done.length == cards.length) Store.i.record('twin', max(0, 100 - moves * 4));
      } else {
        lock = true;
        Future.delayed(const Duration(milliseconds: 700), () {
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
  Widget build(BuildContext c) {
    final won = done.length == cards.length;
    return Scaffold(
      appBar: AppBar(title: Text(won ? 'Done in $moves moves!' : 'Moves: $moves'), actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: () => setState(reset)),
      ]),
      body: GridView.count(
        crossAxisCount: 4,
        padding: const EdgeInsets.all(12),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (var i = 0; i < cards.length; i++)
            GestureDetector(
              onTap: () => tap(i),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done.contains(i)
                      ? Colors.green.shade100
                      : open.contains(i)
                          ? Colors.white
                          : Pal.accent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Pal.accent),
                ),
                child: Text(open.contains(i) || done.contains(i) ? cards[i] : '',
                    style: const TextStyle(fontSize: 32)),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------- Sequence Recall ----------
class DigitEcho extends StatefulWidget {
  const DigitEcho({super.key});
  @override
  State<DigitEcho> createState() => _Seq();
}

class _Seq extends State<DigitEcho> {
  int level = 1;
  String seq = '', input = '', msg = '';
  bool showing = true, done = false;

  @override
  void initState() {
    super.initState();
    start();
  }

  void start() {
    final r = Random();
    seq = List.generate(level + 2, (_) => r.nextInt(10)).join();
    input = '';
    msg = '';
    showing = true;
    done = false;
    Future.delayed(Duration(milliseconds: 800 + seq.length * 600), () {
      if (mounted) setState(() => showing = false);
    });
  }

  void press(int d) {
    if (showing || done) return;
    setState(() {
      input += '$d';
      if (input.length == seq.length) {
        done = true;
        if (input == seq) {
          msg = 'Correct!';
          level++;
          Store.i.record('digit', level);
        } else {
          msg = 'It was $seq';
          level = max(1, level - 1);
        }
      }
    });
  }

  @override
  Widget build(BuildContext c) {
    final big = Theme.of(c).textTheme.displayMedium;
    return Scaffold(
      appBar: AppBar(title: Text('Digit Echo · Lv $level')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Spacer(),
          Text(showing ? seq : '•' * input.length, style: big),
          const SizedBox(height: 12),
          Text(showing ? 'Memorise…' : done ? msg : 'Type it in'),
          const Spacer(),
          if (done)
            FilledButton(onPressed: () => setState(start), child: const Text('Next'))
          else
            Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
              for (var d = 0; d < 10; d++)
                SizedBox(
                    width: 64,
                    height: 56,
                    child: OutlinedButton(onPressed: () => press(d), child: Text('$d'))),
            ]),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}

// ---------- Reaction Tap ----------
class SparkReflex extends StatefulWidget {
  const SparkReflex({super.key});
  @override
  State<SparkReflex> createState() => _RT();
}

class _RT extends State<SparkReflex> {
  String state = 'idle';
  DateTime? t0;
  int? last, best;
  Timer? tm;

  @override
  void dispose() {
    tm?.cancel();
    super.dispose();
  }

  void tap() {
    if (state == 'idle' || state == 'early') {
      state = 'wait';
      tm = Timer(Duration(milliseconds: 1000 + Random().nextInt(3000)), () {
        if (!mounted) return;
        setState(() {
          state = 'go';
          t0 = DateTime.now();
        });
      });
    } else if (state == 'wait') {
      tm?.cancel();
      state = 'early';
    } else {
      last = DateTime.now().difference(t0!).inMilliseconds;
      best = best == null ? last : min(best!, last!);
      Store.i.record('spark', max(0, 1000 - last!));
      state = 'idle';
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext c) {
    final colors = {'idle': Pal.accent, 'wait': Colors.red, 'go': Colors.green, 'early': Colors.orange};
    final text = {
      'idle': last == null ? 'Tap to start' : '$last ms\nTap to go again',
      'wait': 'Wait for green…',
      'go': 'TAP!',
      'early': 'Too soon!\nTap to retry',
    };
    return Scaffold(
      appBar: AppBar(title: Text(best == null ? 'Spark Reflex' : 'Best: $best ms')),
      body: GestureDetector(
        onTapDown: (_) => tap(),
        child: Container(
          color: colors[state],
          alignment: Alignment.center,
          child: Text(text[state]!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 36, color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
