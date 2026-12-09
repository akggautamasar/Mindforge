import 'dart:math';
import 'package:flutter/material.dart';
import 'core.dart';
import 'games.dart';
import 'games2.dart';
import 'games3.dart';
import 'study.dart';
import 'seniors.dart';

class GameInfo {
  final String id, name, tag;
  final Domain dom;
  final IconData icon;
  final int target;
  final Widget Function() build;
  GameInfo(this.id, this.name, this.tag, this.dom, this.icon, this.target, this.build);
}

final catalog = <GameInfo>[
  GameInfo('twin', 'Twin Flip', 'Match the hidden pairs', Domain.memory, Icons.grid_view_rounded, 80, () => const TwinFlip()),
  GameInfo('digit', 'Digit Echo', 'Hold and replay number strings', Domain.memory, Icons.pin_outlined, 10, () => const DigitEcho()),
  GameInfo('glow', 'Glow Grid', 'Replay the lighting sequence', Domain.memory, Icons.apps_rounded, 10, () => const GlowGrid()),
  GameInfo('vanish', 'Vanish', 'Spot what disappeared', Domain.memory, Icons.visibility_off_outlined, 8, () => const Vanish()),
  GameInfo('intent', 'Bell & Errand', 'Hold an intention through distraction', Domain.memory, Icons.notifications_active_outlined, 90, () => const IntentHold()),
  GameInfo('track', 'Back Track', 'Two-back letter matching', Domain.focus, Icons.repeat_rounded, 40, () => const BackTrack()),
  GameInfo('ink', 'Ink Clash', 'Name the ink, ignore the word', Domain.focus, Icons.palette_outlined, 25, () => const InkClash()),
  GameInfo('spark', 'Spark Reflex', 'Tap the instant it turns green', Domain.speed, Icons.bolt_rounded, 700, () => const SparkReflex()),
  GameInfo('odd', 'Odd Tile', 'Find the different shade', Domain.speed, Icons.blur_on_rounded, 15, () => const OddTile()),
  GameInfo('dual', 'Split Focus', 'Center + outer UFOV speed drill', Domain.speed, Icons.center_focus_strong_rounded, 96, () => const DualSpot()),
  GameInfo('rule', 'Rule Shift', 'Switch rules on the fly', Domain.agility, Icons.swap_horiz_rounded, 25, () => const RuleShift()),
  GameInfo('blitz', 'Blitz Sums', 'Fast mental arithmetic', Domain.numbers, Icons.calculate_outlined, 25, () => const BlitzSums()),
];

final tools = <GameInfo>[
  GameInfo('boxes', 'Recall Boxes', 'Spaced-repetition flashcards', Domain.memory, Icons.style_outlined, 1, () => const RecallBoxes()),
  GameInfo('dump', 'Brain Dump', 'Write what you remember, then check', Domain.focus, Icons.edit_note_rounded, 1, () => const BrainDump()),
  GameInfo('ifthen', 'If-Then Anchor', 'Spoken cue-action habit builder', Domain.memory, Icons.link_rounded, 1, () => const IfThenCoach()),
];

double domainValue(Domain d) {
  final gs = catalog.where((g) => g.dom == d).toList();
  if (gs.isEmpty) return 0;
  return gs.map((g) => min(1.0, (Store.i.best[g.id] ?? 0) / g.target)).reduce((a, b) => a + b) / gs.length;
}

void open(BuildContext c, GameInfo g) => Navigator.push(c, MaterialPageRoute(builder: (_) => g.build()));

Widget gameTile(BuildContext c, GameInfo g, {bool done = false}) => Card(
      color: Pal.card,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: domainColor[g.dom], child: Icon(g.icon, color: Colors.white)),
        title: Text(g.name),
        subtitle: Text(g.tag),
        trailing: done ? const Icon(Icons.check_circle, color: Pal.accent) : const Icon(Icons.play_arrow_rounded),
        onTap: () => open(c, g),
      ),
    );

Widget gameCard(BuildContext c, GameInfo g) {
  final col = domainColor[g.dom]!;
  final b = Store.i.best[g.id];
  return InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () => open(c, g),
    child: Ink(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(colors: [col, col.withOpacity(.45)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(g.icon, size: 30, color: Colors.white),
        const Spacer(),
        Text(g.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
        Text(b == null ? domainName[g.dom]! : 'Best $b', style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]),
    ),
  );
}

// ---------------- Today ----------------
class TodayPage extends StatelessWidget {
  TodayPage({super.key});
  @override
  Widget build(BuildContext c) {
    final s = Store.i;
    final pick = ([...catalog]..shuffle(Random(s.today))).take(3).toList();
    final done = pick.where((g) => s.doneToday.contains(g.id)).length;
    final dv = {for (final d in Domain.values) d: domainValue(d)};
    final weak = dv.entries.reduce((a, b) => a.value <= b.value ? a : b).key;
    final weakGame = catalog.firstWhere((g) => g.dom == weak);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Text('Mindforge', style: Theme.of(c).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
        const Spacer(),
        Chip(avatar: const Icon(Icons.local_fire_department, color: Pal.gold), label: Text('${s.streak} day streak')),
      ]),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Pal.card, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Level ${s.level}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: s.levelProgress, minHeight: 8, borderRadius: BorderRadius.circular(8)),
          const SizedBox(height: 6),
          Text('${s.xp} XP total', style: const TextStyle(color: Colors.white60)),
        ]),
      ),
      const SizedBox(height: 20),
      Text('Daily trio · $done/3', style: Theme.of(c).textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final g in pick) gameTile(c, g, done: s.doneToday.contains(g.id)),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Pal.card, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.best.isEmpty ? 'Play your first game to map your strengths.' : 'Growth area: ${domainName[weak]}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          FilledButton.tonal(onPressed: () => open(c, weakGame), child: Text('Try ${weakGame.name}')),
        ]),
      ),
    ]);
  }
}

// ---------------- Train ----------------
class TrainPage extends StatelessWidget {
  TrainPage({super.key});
  @override
  Widget build(BuildContext c) => ListView(padding: const EdgeInsets.all(16), children: [
        Text('Train', style: Theme.of(c).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.15,
          children: [for (final g in catalog) gameCard(c, g)],
        ),
        const SizedBox(height: 20),
        Text('Study tools', style: Theme.of(c).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final g in tools) gameTile(c, g, done: Store.i.doneToday.contains(g.id)),
      ]);
}

// ---------------- Progress ----------------
class ProgressPage extends StatelessWidget {
  ProgressPage({super.key});
  @override
  Widget build(BuildContext c) => ListView(padding: const EdgeInsets.all(16), children: [
        Text('Progress', style: Theme.of(c).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
        SizedBox(
          height: 300,
          child: CustomPaint(
            painter: RadarPainter([for (final d in Domain.values) domainName[d]!], [for (final d in Domain.values) domainValue(d)]),
            size: Size.infinite,
          ),
        ),
        for (final g in catalog)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(g.name),
                const Spacer(),
                Text('Best ${Store.i.best[g.id] ?? '-'} · ${Store.i.plays[g.id] ?? 0} plays', style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ]),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: min(1.0, (Store.i.best[g.id] ?? 0) / g.target),
                color: domainColor[g.dom],
                minHeight: 6,
                borderRadius: BorderRadius.circular(6),
              ),
            ]),
          ),
      ]);
}

class RadarPainter extends CustomPainter {
  RadarPainter(this.labels, this.vals);
  final List<String> labels;
  final List<double> vals;

  @override
  void paint(Canvas cv, Size sz) {
    final c = sz.center(Offset.zero);
    final R = min(sz.width, sz.height) / 2 - 36;
    final n = labels.length;
    Offset pt(int i, double f) {
      final a = -pi / 2 + 2 * pi * i / n;
      return c + Offset(cos(a), sin(a)) * (R * f);
    }

    final grid = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke;
    for (final f in [.25, .5, .75, 1.0]) {
      final p = Path()..moveTo(pt(0, f).dx, pt(0, f).dy);
      for (var i = 1; i < n; i++) {
        p.lineTo(pt(i, f).dx, pt(i, f).dy);
      }
      p.close();
      cv.drawPath(p, grid);
    }
    for (var i = 0; i < n; i++) {
      cv.drawLine(c, pt(i, 1), grid);
    }
    final v = Path();
    for (var i = 0; i < n; i++) {
      final o = pt(i, max(.04, vals[i]));
      if (i == 0) {
        v.moveTo(o.dx, o.dy);
      } else {
        v.lineTo(o.dx, o.dy);
      }
    }
    v.close();
    cv.drawPath(v, Paint()..color = Pal.accent.withOpacity(.35));
    cv.drawPath(
        v,
        Paint()
          ..color = Pal.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
    for (var i = 0; i < n; i++) {
      final tp = TextPainter(
          text: TextSpan(text: labels[i], style: const TextStyle(color: Colors.white70, fontSize: 12)), textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(cv, pt(i, 1.18) - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant RadarPainter old) => true;
}
