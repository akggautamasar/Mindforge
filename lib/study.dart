import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core.dart';

// ---------- Kim's Game ----------
class Vanish extends StatefulWidget {
  const Vanish({super.key});
  @override
  State<Vanish> createState() => _Kim();
}

class _Kim extends State<Vanish> {
  static const pool = ['🍎', '🚀', '🐱', '⚽', '🎸', '🌵', '🍕', '💎', '🔑', '📖', '🎩', '🕰️', '🍄', '🧲', '🪁', '🦉', '🧸', '☂️', '🔔', '🍋', '🎲', '🪙', '🧭', '🦊'];
  int level = 1;
  List<String> items = [], options = [];
  Set<String> picked = {};
  String phase = 'show', msg = '';

  @override
  void initState() {
    super.initState();
    start();
  }

  void start() {
    final p = [...pool]..shuffle();
    final n = 3 + level;
    items = p.take(n).toList();
    options = [...items, ...p.skip(n).take(n)]..shuffle();
    picked = {};
    phase = 'show';
    msg = '';
    Future.delayed(Duration(milliseconds: 3000 + n * 900), () {
      if (mounted && phase == 'show') setState(() => phase = 'pick');
    });
  }

  void check() {
    final hit = picked.intersection(items.toSet()).length;
    final wrong = picked.length - hit;
    final missed = items.length - hit;
    final perfect = wrong == 0 && missed == 0;
    setState(() {
      phase = 'result';
      msg = perfect ? 'Perfect! Level up.' : '$hit right, $wrong wrong, $missed missed.\nAnswer: ${items.join(' ')}';
      if (perfect) {
        level++;
        Store.i.record('vanish', level);
      }
    });
  }

  @override
  Widget build(BuildContext c) {
    Widget body;
    if (phase == 'show') {
      body = Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('Memorise these objects'),
        const SizedBox(height: 16),
        Wrap(spacing: 14, runSpacing: 14, alignment: WrapAlignment.center, children: [
          for (final e in items) Text(e, style: const TextStyle(fontSize: 48)),
        ]),
      ]);
    } else if (phase == 'pick') {
      body = Column(children: [
        const Text('Which ones did you see?'),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          for (final e in options)
            FilterChip(
              label: Text(e, style: const TextStyle(fontSize: 30)),
              selected: picked.contains(e),
              onSelected: (v) => setState(() => v ? picked.add(e) : picked.remove(e)),
            ),
        ]),
        const Spacer(),
        FilledButton(onPressed: check, child: const Text('Check')),
      ]);
    } else {
      body = Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(msg, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => setState(start), child: const Text('Next round')),
      ]);
    }
    return Scaffold(
      appBar: AppBar(title: Text('Vanish · Lv $level')),
      body: Padding(padding: const EdgeInsets.all(20), child: body),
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
