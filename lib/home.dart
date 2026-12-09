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
  GameInfo('twin', 'Twin Flip', 'Match the hidden pairs', Domain.memory, Icons.grid_view_rounded, 200, () => const TwinFlip()),
  GameInfo('digit', 'Digit Echo', 'Hold and replay number strings', Domain.memory, Icons.pin_outlined, 240, () => const DigitEcho()),
  GameInfo('glow', 'Glow Grid', 'Replay the lighting sequence', Domain.memory, Icons.apps_rounded, 260, () => const GlowGrid()),
  GameInfo('vanish', 'Vanish', 'Memorise & recall objects', Domain.memory, Icons.visibility_off_outlined, 260, () => const Vanish()),
  GameInfo('intent', 'Bell & Errand', 'Hold an intention through distraction', Domain.memory, Icons.notifications_active_outlined, 90, () => const IntentHold()),
  GameInfo('track', 'Back Track', 'Two-back letter matching', Domain.focus, Icons.repeat_rounded, 220, () => const BackTrack()),
  GameInfo('ink', 'Ink Clash', 'Name the ink, ignore the word', Domain.focus, Icons.palette_outlined, 320, () => const InkClash()),
  GameInfo('spark', 'Spark Reflex', '5-round reaction & consistency', Domain.speed, Icons.bolt_rounded, 480, () => const SparkReflex()),
  GameInfo('odd', 'Odd Tile', 'Find the different shade', Domain.speed, Icons.blur_on_rounded, 320, () => const OddTile()),
  GameInfo('dual', 'Split Focus', 'Center + outer UFOV speed drill', Domain.speed, Icons.center_focus_strong_rounded, 96, () => const DualSpot()),
  GameInfo('rule', 'Rule Shift', 'Switch rules on the fly', Domain.agility, Icons.swap_horiz_rounded, 320, () => const RuleShift()),
  GameInfo('blitz', 'Blitz Sums', 'Fast mental arithmetic', Domain.numbers, Icons.calculate_outlined, 320, () => const BlitzSums()),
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

Widget gameTile(BuildContext c, GameInfo g, {bool done = false}) {
  final grd = Store.i.bestGrade[g.id];
  return Card(
    color: Pal.card,
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: domainColor[g.dom], child: Icon(g.icon, color: Colors.white)),
      title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(g.tag),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (grd != null)
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: gradeColor(grd).withOpacity(.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: gradeColor(grd)),
            ),
            child: Text(grd, style: TextStyle(color: gradeColor(grd), fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        done ? const Icon(Icons.check_circle, color: Pal.accent) : const Icon(Icons.play_arrow_rounded),
      ]),
      onTap: () => open(c, g),
    ),
  );
}

Widget gameCard(BuildContext c, GameInfo g) {
  final col = domainColor[g.dom]!;
  final b = Store.i.best[g.id];
  final grd = Store.i.bestGrade[g.id];
  final acc = Store.i.bestAcc[g.id];
  return InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () => open(c, g),
    child: Ink(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(colors: [col, col.withOpacity(.42)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(g.icon, size: 28, color: Colors.white),
          const Spacer(),
          if (grd != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(10)),
              child: Text(grd, style: TextStyle(color: gradeColor(grd), fontWeight: FontWeight.w900, fontSize: 12)),
            ),
        ]),
        const Spacer(),
        Text(g.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
        Text(
          b == null
              ? domainName[g.dom]!
              : acc == null
                  ? 'Best $b'
                  : 'Best $b · $acc% acc',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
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
          Row(children: [
            Text('Level ${s.level}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Spacer(),
            if (s.streak >= 3)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Pal.gold.withOpacity(.2), borderRadius: BorderRadius.circular(10)),
                child: const Text('+20% XP Streak', style: TextStyle(color: Pal.gold, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
          ]),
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
  Widget build(BuildContext c) {
    final s = Store.i;
    final totalPlays = s.plays.values.fold<int>(0, (a, b) => a + b);
    final accVals = s.bestAcc.values.toList();
    final avgBestAcc = accVals.isEmpty ? 0 : (accVals.reduce((a, b) => a + b) / accVals.length).round();
    final aOrAbove = s.bestGrade.values.where((g) => gradeRank(g) >= 4).length;

    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Progress', style: Theme.of(c).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Row(children: [
        _miniStat('Total Runs', '$totalPlays', Pal.accent),
        const SizedBox(width: 8),
        _miniStat('Avg Best Acc', accVals.isEmpty ? '-' : '$avgBestAcc%', Pal.good),
        const SizedBox(width: 8),
        _miniStat('A / S Grades', '$aOrAbove', Pal.gold),
      ]),
      SizedBox(
        height: 270,
        child: CustomPaint(
          painter: RadarPainter([for (final d in Domain.values) domainName[d]!], [for (final d in Domain.values) domainValue(d)]),
          size: Size.infinite,
        ),
      ),
      Text('Game Breakdown', style: Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      for (final g in catalog) _gameStatRow(g),
      if (s.history.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text('Recent Sessions', style: Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        for (final h in s.history.take(10))
          Card(
            color: Pal.card,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              dense: true,
              leading: CircleAvatar(
                radius: 18,
                backgroundColor: gradeColor('${h['grade']}').withOpacity(.2),
                child: Text('${h['grade']}',
                    style: TextStyle(color: gradeColor('${h['grade']}'), fontWeight: FontWeight.bold, fontSize: 13)),
              ),
              title: Text('${h['title']}', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('Score ${h['score']} · ${h['acc']}% accuracy'),
              trailing: Text('+${h['xp']} XP', style: const TextStyle(color: Pal.accent, fontWeight: FontWeight.bold)),
            ),
          ),
      ],
    ]);
  }

  Widget _miniStat(String label, String val, Color col) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: Pal.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(children: [
            Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: col)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.white54)),
          ]),
        ),
      );

  Widget _gameStatRow(GameInfo g) {
    final s = Store.i;
    final best = s.best[g.id];
    final plays = s.plays[g.id] ?? 0;
    final avg = s.avgScore(g.id);
    final acc = s.bestAcc[g.id];
    final grd = s.bestGrade[g.id];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Pal.card, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(g.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (grd != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: gradeColor(grd).withOpacity(.18),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(grd, style: TextStyle(color: gradeColor(grd), fontWeight: FontWeight.bold, fontSize: 11)),
            ),
          ],
          const Spacer(),
          Text(
            best == null
                ? 'Not played yet'
                : 'Best $best · Avg $avg${acc != null ? " · $acc% acc" : ""} · ${plays}×',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: min(1.0, (best ?? 0) / g.target),
            color: domainColor[g.dom],
            backgroundColor: Colors.white10,
            minHeight: 6,
          ),
        ),
      ]),
    );
  }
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
