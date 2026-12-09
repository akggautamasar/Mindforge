import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core.dart';

/// Tactile feedback helpers.
void tapGood() => HapticFeedback.lightImpact();
void tapBad() => HapticFeedback.mediumImpact();
void tapWin() => HapticFeedback.heavyImpact();

/// Shared top HUD for active games: Score, Combo Streak, Lives, and Progress/Timer bar.
class GameHud extends StatelessWidget {
  final int score;
  final int streak;
  final double? progress; // 0..1 (e.g. time left or round progress)
  final String? timeLabel;
  final int? lives;
  final int maxLives;
  final String? badgeText;

  const GameHud({
    super.key,
    required this.score,
    this.streak = 0,
    this.progress,
    this.timeLabel,
    this.lives,
    this.maxLives = 3,
    this.badgeText,
  });

  @override
  Widget build(BuildContext c) {
    final p = progress?.clamp(0.0, 1.0);
    final barColor = p == null
        ? Pal.accent
        : p < 0.22
            ? Pal.bad
            : p < 0.45
                ? Pal.gold
                : Pal.accent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Pal.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('SCORE', style: TextStyle(fontSize: 10, letterSpacing: 1.1, color: Colors.white54)),
            Text('$score', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(width: 12),
          if (streak >= 2)
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: (streak >= 4 ? Pal.gold : Pal.accent).withOpacity(.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: streak >= 4 ? Pal.gold : Pal.accent),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.local_fire_department_rounded,
                    size: 16, color: streak >= 4 ? Pal.gold : Pal.accent),
                const SizedBox(width: 4),
                Text('${streak}×',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: streak >= 4 ? Pal.gold : Pal.accent)),
              ]),
            ),
          if (badgeText != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10)),
              child: Text(badgeText!, style: const TextStyle(fontSize: 12, color: Colors.white70)),
            ),
          ],
          const Spacer(),
          if (lives != null)
            Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < maxLives; i++)
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(
                    i < lives! ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: 20,
                    color: i < lives! ? const Color(0xFFFB7185) : Colors.white24,
                  ),
                ),
            ]),
          if (timeLabel != null) ...[
            if (lives != null) const SizedBox(width: 10),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.timer_outlined, size: 16, color: barColor),
              const SizedBox(width: 4),
              Text(timeLabel!,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: barColor)),
            ]),
          ],
        ]),
        if (p != null) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: p,
              minHeight: 6,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation(barColor),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Animated inline feedback pill for hits, misses, or streak milestones.
class FeedbackPill extends StatelessWidget {
  final String text;
  final Color color;
  const FeedbackPill({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext c) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: text.isEmpty
            ? const SizedBox(height: 28, key: ValueKey('empty'))
            : Container(
                key: ValueKey(text),
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withOpacity(.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withOpacity(.6)),
                ),
                child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
              ),
      );
}

/// Elaborated end-of-game report card with Grade, Score Breakdown, Metrics, and XP Breakdown.
class GameResultView extends StatelessWidget {
  final RunResult result;
  final VoidCallback onReplay;

  const GameResultView({super.key, required this.result, required this.onReplay});

  @override
  Widget build(BuildContext c) {
    final gCol = gradeColor(result.grade);
    final diff = result.score - result.prevBest;
    final s = Store.i;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero Grade + Score Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              colors: [Pal.cardHi, gCol.withOpacity(.16)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: gCol.withOpacity(.5), width: 1.5),
          ),
          child: Column(children: [
            if (result.isNewBest)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Pal.gold.withOpacity(.22),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Pal.gold),
                ),
                child: const Text('NEW PERSONAL BEST',
                    style: TextStyle(color: Pal.gold, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1)),
              ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: gCol.withOpacity(.18),
                  border: Border.all(color: gCol, width: 3),
                  boxShadow: [BoxShadow(color: gCol.withOpacity(.32), blurRadius: 16)],
                ),
                child: Text(result.grade,
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: gCol)),
              ),
              const SizedBox(width: 20),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('TOTAL SCORE',
                    style: TextStyle(fontSize: 11, letterSpacing: 1.1, color: Colors.white54)),
                Text('${result.score}',
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, height: 1.05)),
                Text(
                  result.prevBest == 0
                      ? 'First recorded run!'
                      : diff > 0
                          ? '+$diff above previous best (${result.prevBest})'
                          : diff == 0
                              ? 'Matched personal best (${result.prevBest})'
                              : '${-diff} away from best (${result.prevBest})',
                  style: TextStyle(
                      fontSize: 12,
                      color: diff > 0 ? Pal.gold : Colors.white60,
                      fontWeight: diff > 0 ? FontWeight.w600 : FontWeight.normal),
                ),
              ]),
            ]),
          ]),
        ),
        const SizedBox(height: 14),

        // Quick 3-stat Strip
        Row(children: [
          _statBox('Accuracy', '${result.accuracyPct}%',
              result.accuracyPct >= 85 ? Pal.good : result.accuracyPct >= 65 ? Pal.gold : Pal.bad),
          const SizedBox(width: 8),
          _statBox('Best Streak', '${result.bestStreak}×', Pal.gold),
          const SizedBox(width: 8),
          _statBox(result.extraLabel, result.extraValue, Pal.accent),
        ]),
        const SizedBox(height: 14),

        // Elaborated Score Breakdown
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Pal.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Score Breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 10),
            _line('Base Points', '+${result.baseScore}', Colors.white),
            _line('Speed / Pace Bonus', '+${result.speedBonus}', const Color(0xFF38BDF8)),
            _line('Combo Streak Bonus', '+${result.streakBonus}', Pal.gold),
            const Divider(color: Colors.white12, height: 18),
            _line('Correct / Wrong', '${result.correct} right · ${result.wrong} wrong', Colors.white70),
            _line('Session Time', '${result.durationSec}s', Colors.white70),
          ]),
        ),
        const SizedBox(height: 14),

        // Elaborated XP Breakdown
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Pal.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Text('XP Earned', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const Spacer(),
              Text('+${result.xpEarned} XP',
                  style: const TextStyle(color: Pal.accent, fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
            const SizedBox(height: 8),
            for (final e in result.xpParts.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Text(e.key, style: const TextStyle(color: Colors.white60, fontSize: 13)),
                  const Spacer(),
                  Text('+${e.value}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ]),
              ),
            const SizedBox(height: 10),
            Row(children: [
              Text('Level ${s.level}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
              const Spacer(),
              Text('${s.xp} XP total', style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ]),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: s.levelProgress, minHeight: 7, backgroundColor: Colors.white10),
            ),
          ]),
        ),
        const SizedBox(height: 18),

        // Actions
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Done'),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: onReplay,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Play Again'),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _statBox(String label, String value, Color col) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: Pal.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(children: [
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: col)),
            const SizedBox(height: 2),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white54, fontSize: 11)),
          ]),
        ),
      );

  Widget _line(String k, String v, Color col) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Text(k, style: const TextStyle(color: Colors.white60, fontSize: 13)),
          const Spacer(),
          Text(v, style: TextStyle(color: col, fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
      );
}
