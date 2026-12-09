import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core.dart';

class _OfflineHabit {
  final String id, time, duration, title, detail, whyNotPhone;
  final IconData icon;
  final Color color;
  const _OfflineHabit(this.id, this.time, this.duration, this.title, this.detail, this.whyNotPhone, this.icon, this.color);
}

class _Paper {
  final String title, citation, finding, appLink;
  const _Paper(this.title, this.citation, this.finding, this.appLink);
}

const _dailySchedule = <_OfflineHabit>[
  _OfflineHabit(
    'off_walk',
    '07:00 AM',
    '30–40 min',
    'Brisk Walk + Dual-Task',
    'Walk briskly outdoors; for 5 mins count backward by 3s or name cities A–Z while walking.',
    'Aerobic blood flow grows the hippocampus (+2% volume in 1 yr); screens cannot deliver cardiovascular neurogenesis.',
    Icons.directions_walk_rounded,
    Color(0xFF22C55E),
  ),
  _OfflineHabit(
    'off_train',
    '09:30 AM',
    '10 min',
    'Peak-Alertness Brain Drill',
    'Play 1 round of Bell & Errand + 1 round of Split Focus while morning prefrontal focus is sharpest.',
    'Short targeted digital drills work best paired with offline habits—never long passive screen time.',
    Icons.psychology_alt_rounded,
    Color(0xFF2DD4BF),
  ),
  _OfflineHabit(
    'off_skill',
    '11:00 AM',
    '30–45 min',
    'Learn a Hard Real-World Skill',
    'Practice a musical instrument, new language, photography, quilting, woodworking, or a complex new recipe.',
    'The Synapse Project proved only demanding real-world motor + cognitive learning builds deep episodic memory.',
    Icons.music_note_rounded,
    Color(0xFF8B5CF6),
  ),
  _OfflineHabit(
    'off_food',
    '01:00 PM',
    'Mealtime',
    'Brain-Healthy Meal & Water',
    'Leafy greens, dal/beans, nuts, berries, whole grains, and 2 glasses of water; limit refined sugar.',
    'Vascular health, B12, thyroid, and blood pressure directly drive memory clarity (FINGER Trial).',
    Icons.restaurant_rounded,
    Color(0xFFF59E0B),
  ),
  _OfflineHabit(
    'off_social',
    '04:30 PM',
    '20–30 min',
    'Face-to-Face Conversation',
    'Have tea with a neighbor, visit a club, volunteer, or teach a skill to someone in person.',
    'Real-time human conversation exercises tone, empathy, and rapid word retrieval far beyond texting.',
    Icons.groups_rounded,
    Color(0xFFEC4899),
  ),
  _OfflineHabit(
    'off_burst',
    '06:00 PM',
    '5–10 min',
    'Vigorous Burst or Balance',
    'Climb stairs briskly, garden, play table tennis, or do tai chi / single-leg balance near a chair.',
    'Even 5 mins/day of vigorous movement + whole-body balance stimulates BDNF and lowers dementia risk.',
    Icons.fitness_center_rounded,
    Color(0xFFF97316),
  ),
  _OfflineHabit(
    'off_paper',
    '08:30 PM',
    '10 min',
    'Pen & Paper Recall Journal',
    'Write 3 events from today from memory + tomorrow\'s top 3 "If-Then" reminders by hand.',
    'Handwriting activates motor-memory circuits and avoids blue light before sleep.',
    Icons.edit_note_rounded,
    Color(0xFF38BDF8),
  ),
  _OfflineHabit(
    'off_sleep',
    '10:00 PM',
    '7–8 hrs',
    'Screen-Free Deep Sleep',
    'Keep phone outside arm\'s reach; dim lights 45 mins before bed for uninterrupted sleep.',
    'Deep sleep consolidates daytime memories and clears brain waste via the glymphatic system.',
    Icons.bedtime_rounded,
    Color(0xFF6366F1),
  ),
];

const _papers = <_Paper>[
  _Paper(
    'Virtual Week Prospective Memory Training',
    'Rose, Rendell, Hering, Kliegel, Bidelman & Craik (2015) · Frontiers in Human Neuroscience',
    'Older adults who trained on simulated everyday delayed intentions ("remember to do X when event Y happens") showed real-world transfer to daily living tasks and neural plasticity.',
    'Powers the "Bell & Errand" game.',
  ),
  _Paper(
    'ACTIVE Trial: Speed of Processing & Dementia Risk',
    'Rebok et al. (2014, JAGS) & Edwards et al. (2017, Alzheimer\'s & Dementia: TRCI)',
    'Across 2,802 older adults followed for 10 years, adaptive visual speed-of-processing (UFOV) training reduced dementia risk by 29% compared to control.',
    'Powers the "Split Focus" game.',
  ),
  _Paper(
    'Implementation Intentions ("If-Then" Anchors)',
    'Burkard et al. (2014) & Kliegel et al. · PMC5547303',
    'Binding a concrete situational cue ("IF the peon walks in") to a vivid action ("THEN ask for the blue file") significantly improves prospective memory in middle-aged and young-old adults.',
    'Powers the "If-Then Anchor" coach.',
  ),
  _Paper(
    'FINGER Multidomain Lifestyle Trial',
    'Ngandu, Kivipelto et al. (2015) · The Lancet',
    'Combining diet, aerobic/strength exercise, cognitive training, social engagement, and vascular care gave 25% higher overall cognition, 83% better executive function, and 150% faster processing speed.',
    'Powers the Daily Offline Schedule.',
  ),
  _Paper(
    'Aerobic Exercise Grows the Hippocampus',
    'Erickson et al. (2011) · PNAS',
    'In a 1-year randomized trial of 120 older adults, regular brisk walking increased anterior hippocampal volume by 2% (reversing 1–2 years of age-related shrinkage) and improved memory.',
    'Powers the 07:00 AM Brisk Walk slot.',
  ),
  _Paper(
    'The Synapse Project: Learning Demanding New Skills',
    'Park et al. (2014) · Psychological Science',
    'Older adults who spent time learning genuinely challenging new offline skills (digital photography, quilting) gained lasting episodic memory improvements over passive social or puzzle groups.',
    'Powers the 11:00 AM Real-World Skill slot.',
  ),
  _Paper(
    'Late-Life Social Activity & Cognitive Reserve',
    'Chen, Grodstein, Capuano et al. (2024) · Alzheimer\'s & Dementia',
    'Frequent in-person social activities (visiting, clubs, volunteering) are strongly linked to delayed onset of mild cognitive impairment and dementia.',
    'Powers the 04:30 PM In-Person Social slot.',
  ),
];

// =============================================================================
// MAIN TAB: LIFELONG BRAIN (40s–80s)
// =============================================================================
class MatureMindPage extends StatelessWidget {
  const MatureMindPage({super.key});

  @override
  Widget build(BuildContext c) {
    final s = Store.i;
    final doneCount = _dailySchedule.where((h) => s.doneToday.contains(h.id)).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Lifelong Brain', style: Theme.of(c).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
              const Text('For adults in their 40s, 50s, 60s, 70s & 80s', style: TextStyle(color: Colors.white60)),
            ]),
          ),
          Column(children: [
            Switch(value: s.largeText, onChanged: (_) => s.toggleLargeText()),
            const Text('Large text', style: TextStyle(fontSize: 11, color: Colors.white70)),
          ]),
        ]),
        const SizedBox(height: 14),

        // Instant real-world protocol for the "ring bell -> forget why" lapse
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: [const Color(0xFF1E293B), Pal.accent.withOpacity(.18)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: Pal.accent.withOpacity(.4)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: const [
              Icon(Icons.notifications_active_rounded, color: Pal.gold),
              SizedBox(width: 8),
              Expanded(
                child: Text('Why we forget right after ringing the bell',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ]),
            const SizedBox(height: 8),
            const Text(
              'When you ring a bell to call someone and glance at another thought during the 20-second wait, working memory clears the "why." That is a delayed prospective-memory lapse—not permanent memory loss.',
              style: TextStyle(color: Colors.white70, height: 1.35),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(12)),
              child: const Text(
                '3-Second Fix: Before pressing the bell, say the purpose aloud once ("Ask for the blue file") and rest your thumb on your index finger until the person arrives.',
                style: TextStyle(color: Pal.accent, fontWeight: FontWeight.w600, height: 1.35),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // Evidence-based interactive games
        Text('Evidence-based brain drills', style: Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _drillCard(
          c,
          title: 'Bell & Errand',
          subtitle: 'Hold an intention through a distraction until the cue arrives (Virtual Week model)',
          badge: 'Prospective Memory',
          icon: Icons.notifications_active_outlined,
          color: const Color(0xFF8B5CF6),
          best: s.best['intent'],
          done: s.doneToday.contains('intent'),
          page: const IntentHold(),
        ),
        _drillCard(
          c,
          title: 'Split Focus (UFOV)',
          subtitle: 'Spot center + side target in one flash (ACTIVE Trial · 29% lower 10-yr risk)',
          badge: 'Processing Speed',
          icon: Icons.center_focus_strong_rounded,
          color: const Color(0xFFF97316),
          best: s.best['dual'],
          done: s.doneToday.contains('dual'),
          page: const DualSpot(),
        ),
        _drillCard(
          c,
          title: 'If-Then Anchor Coach',
          subtitle: 'Build spoken cue-action habits for real errands, pills & calling staff',
          badge: 'Daily Habit Tool',
          icon: Icons.link_rounded,
          color: const Color(0xFF2DD4BF),
          best: null,
          done: s.doneToday.contains('ifthen'),
          page: const IfThenCoach(),
        ),
        const SizedBox(height: 20),

        // Timed Daily Offline Schedule
        Row(children: [
          Expanded(
            child: Text('Daily routine · Beyond the phone',
                style: Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          ),
          Chip(label: Text('$doneCount/${_dailySchedule.length} today')),
        ]),
        const Text(
          'Things a mobile screen CANNOT replace—scheduled at the best biological times of day.',
          style: TextStyle(color: Colors.white60, fontSize: 13),
        ),
        const SizedBox(height: 10),
        for (final h in _dailySchedule) _habitCard(c, h, s.doneToday.contains(h.id)),
        const SizedBox(height: 20),

        // Research Library
        Text('Research backing this section', style: Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        for (final p in _papers)
          Card(
            color: Pal.card,
            margin: const EdgeInsets.only(bottom: 8),
            child: ExpansionTile(
              title: Text(p.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(p.citation, style: const TextStyle(color: Colors.white60, fontSize: 12)),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              children: [
                Text(p.finding, style: const TextStyle(color: Colors.white70, height: 1.35)),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(p.appLink, style: const TextStyle(color: Pal.accent, fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        const Text(
          'Medical note: If memory lapses suddenly worsen or interfere with safety, check Vitamin B12, thyroid, sleep apnea, hearing, and blood pressure with a doctor.',
          style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.35),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _drillCard(
    BuildContext c, {
    required String title,
    required String subtitle,
    required String badge,
    required IconData icon,
    required Color color,
    required int? best,
    required bool done,
    required Widget page,
  }) =>
      Card(
        color: Pal.card,
        margin: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => page)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              CircleAvatar(radius: 24, backgroundColor: color, child: Icon(icon, color: Colors.white)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(width: 8),
                    if (done) const Icon(Icons.check_circle, color: Pal.accent, size: 18),
                  ]),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: color.withOpacity(.2), borderRadius: BorderRadius.circular(8)),
                      child: Text(badge, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
                    ),
                    if (best != null)
                      Text('Best: $best', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ]),
                ]),
              ),
              const Icon(Icons.play_arrow_rounded),
            ]),
          ),
        ),
      );

  Widget _habitCard(BuildContext c, _OfflineHabit h, bool done) => Card(
        color: Pal.card,
        margin: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Store.i.toggleRoutine(h.id, 8),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                backgroundColor: done ? Pal.accent : h.color.withOpacity(.22),
                child: Icon(done ? Icons.check : h.icon, color: done ? Colors.black : h.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(6)),
                      child: Text('${h.time} · ${h.duration}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Pal.gold)),
                    ),
                    const SizedBox(width: 6),
                    if (h.id != 'off_train')
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: h.color.withOpacity(.2), borderRadius: BorderRadius.circular(6)),
                        child: Text('OFFLINE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: h.color)),
                      ),
                  ]),
                  const SizedBox(height: 6),
                  Text(
                    h.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      decoration: done ? TextDecoration.lineThrough : null,
                      color: done ? Colors.white54 : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(h.detail, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.3)),
                  const SizedBox(height: 4),
                  Text('Why offline: ${h.whyNotPhone}',
                      style: const TextStyle(color: Colors.white54, fontSize: 12, fontStyle: FontStyle.italic)),
                ]),
              ),
            ]),
          ),
        ),
      );
}

// =============================================================================
// GAME 1: BELL & ERRAND (Delayed-Execute Prospective Memory · Virtual Week)
// =============================================================================
class _Scenario {
  final String emoji, cue, purpose;
  final List<String> decoys;
  const _Scenario(this.emoji, this.cue, this.purpose, this.decoys);
}

const _scenarios = <_Scenario>[
  _Scenario('🔔', 'The peon arrives at your desk', 'Ask for the blue attendance file',
      ['Order two cups of tea', 'Post the courier envelope', 'Bring fresh printer paper']),
  _Scenario('☕', 'The kitchen kettle whistles', 'Take your afternoon Vitamin D tablet',
      ['Turn off the hallway light', 'Call the plumber back', 'Soak dal for dinner']),
  _Scenario('📞', 'The landline phone rings', 'Confirm the 4 PM dental appointment',
      ['Ask about electricity bill', 'Give the tailor your measurements', 'Check tomorrow\'s train time']),
  _Scenario('🚪', 'The front doorbell rings', 'Hand over the signed utility receipt',
      ['Ask for extra milk packets', 'Collect the dry-cleaned coat', 'Return the borrowed umbrella']),
  _Scenario('🧑‍💼', 'The office clerk walks in', 'Get the leave register stamped',
      ['Ask for the spare cupboard key', 'Send the monthly budget sheet', 'Book the conference room']),
  _Scenario('⏰', 'The 5 PM tea bell chimes', 'Call your sister to wish her',
      ['Water the balcony plants', 'Check the blood-pressure cuff', 'Lock the terrace door']),
  _Scenario('📦', 'The delivery person knocks', 'Verify the invoice number before signing',
      ['Pay cash from the top drawer', 'Hand over the return parcel', 'Ask for a paper carry bag']),
  _Scenario('💡', 'You walk into the bedroom', 'Pick up your reading glasses',
      ['Plug in the phone charger', 'Take out a clean handkerchief', 'Close the balcony window']),
];

class IntentHold extends StatefulWidget {
  const IntentHold({super.key});
  @override
  State<IntentHold> createState() => _IntentHoldState();
}

class _IntentHoldState extends State<IntentHold> {
  final r = Random();
  int level = 1;
  String phase = 'brief'; // brief, distract, trigger, result
  List<_Scenario> active = [];
  int askIdx = 0, hits = 0, distractSolved = 0, waitLeft = 14;
  String mathQ = '';
  int mathAns = 0;
  List<int> mathOpts = [];
  List<String> triggerOpts = [];
  Timer? tm;

  int get cueCount => min(3, 1 + (level - 1) ~/ 2);
  int get waitSec => min(22, 12 + level * 2);

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  @override
  void dispose() {
    tm?.cancel();
    super.dispose();
  }

  void _newRound() {
    tm?.cancel();
    final pool = [..._scenarios]..shuffle(r);
    active = pool.take(cueCount).toList();
    askIdx = 0;
    hits = 0;
    distractSolved = 0;
    waitLeft = waitSec;
    phase = 'brief';
  }

  void _nextMath() {
    final a = r.nextInt(15) + 4, b = r.nextInt(9) + 2;
    if (r.nextBool()) {
      mathQ = '$a + $b = ?';
      mathAns = a + b;
    } else {
      mathQ = '${a + b} − $b = ?';
      mathAns = a;
    }
    final s = {mathAns};
    while (s.length < 4) {
      s.add(mathAns + r.nextInt(9) - 4);
    }
    mathOpts = s.toList()..shuffle(r);
  }

  void _startWait() {
    _nextMath();
    waitLeft = waitSec;
    setState(() => phase = 'distract');
    tm?.cancel();
    tm = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (--waitLeft <= 0) {
          tm?.cancel();
          _openTrigger();
        }
      });
    });
  }

  void _openTrigger() {
    final sc = active[askIdx];
    triggerOpts = [sc.purpose, ...sc.decoys]..shuffle(r);
    phase = 'trigger';
  }

  void _pickPurpose(String choice) {
    final sc = active[askIdx];
    if (choice == sc.purpose) hits++;
    if (askIdx + 1 < active.length) {
      askIdx++;
      setState(_openTrigger);
    } else {
      final score = (hits * 30) + distractSolved * 2 + (hits == active.length ? level * 5 : 0);
      if (hits == active.length) {
        level++;
      } else {
        level = max(1, level - 1);
      }
      Store.i.record('intent', score);
      setState(() => phase = 'result');
    }
  }

  @override
  Widget build(BuildContext c) {
    Widget body;
    if (phase == 'brief') {
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Step 1 · Hold these intentions in mind', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('Say each one aloud once, then tap Start Wait. A short distraction will follow before the cue arrives.',
            style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 16),
        Expanded(
          child: ListView(children: [
            for (final sc in active)
              Card(
                color: Pal.card,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(sc.emoji, style: const TextStyle(fontSize: 34)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('WHEN: ${sc.cue}', style: const TextStyle(color: Pal.gold, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('DO: ${sc.purpose}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
        SizedBox(
          height: 54,
          child: FilledButton(onPressed: _startWait, child: const Text('I remember — Start wait')),
        ),
      ]);
    } else if (phase == 'distract') {
      body = Column(children: [
        Row(children: [
          const Icon(Icons.hourglass_bottom_rounded, color: Pal.gold),
          const SizedBox(width: 8),
          Text('Waiting for the cue… ${waitLeft}s', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: 1 - waitLeft / waitSec, minHeight: 8, borderRadius: BorderRadius.circular(8)),
        const SizedBox(height: 14),
        const Text('Keep busy with these quick sums without forgetting your errand!',
            textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
        const Spacer(),
        Text(mathQ, style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
        const Spacer(),
        Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
          for (final o in mathOpts)
            SizedBox(
              width: 145,
              height: 58,
              child: OutlinedButton(
                onPressed: () => setState(() {
                  if (o == mathAns) distractSolved++;
                  _nextMath();
                }),
                child: Text('$o', style: const TextStyle(fontSize: 22)),
              ),
            ),
        ]),
        const SizedBox(height: 20),
      ]);
    } else if (phase == 'trigger') {
      final sc = active[askIdx];
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Pal.gold.withOpacity(.18),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Pal.gold),
          ),
          child: Column(children: [
            Text(sc.emoji, style: const TextStyle(fontSize: 44)),
            const SizedBox(height: 8),
            Text(sc.cue, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('What was your purpose?', style: TextStyle(color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: 20),
        for (final o in triggerOpts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SizedBox(
              height: 58,
              child: FilledButton.tonal(
                onPressed: () => _pickPurpose(o),
                child: Text(o, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
              ),
            ),
          ),
      ]);
    } else {
      final perfect = hits == active.length;
      body = Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Icon(perfect ? Icons.emoji_events_rounded : Icons.refresh_rounded,
            size: 64, color: perfect ? Pal.gold : Pal.accent),
        const SizedBox(height: 12),
        Text(
          perfect ? 'Sharp! Remembered all ${active.length}/${active.length}' : 'Remembered $hits of ${active.length}',
          textAlign: TextAlign.center,
          style: Theme.of(c).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text('Distractor sums solved: $distractSolved · Next level: $level',
            textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 16),
        for (final sc in active)
          ListTile(
            leading: Text(sc.emoji, style: const TextStyle(fontSize: 26)),
            title: Text(sc.cue),
            subtitle: Text(sc.purpose, style: const TextStyle(color: Pal.accent)),
          ),
        const SizedBox(height: 16),
        SizedBox(
          height: 54,
          child: FilledButton(onPressed: () => setState(_newRound), child: const Text('Next round')),
        ),
      ]);
    }

    return Scaffold(
      appBar: AppBar(title: Text('Bell & Errand · Lv $level')),
      body: Padding(padding: const EdgeInsets.all(18), child: body),
    );
  }
}

// =============================================================================
// GAME 2: SPLIT FOCUS · UFOV (ACTIVE Trial Speed of Processing)
// =============================================================================
class DualSpot extends StatefulWidget {
  const DualSpot({super.key});
  @override
  State<DualSpot> createState() => _DualSpotState();
}

class _DualSpotState extends State<DualSpot> {
  final r = Random();
  int round = 0, totalRounds = 8, score = 0, flashMs = 850;
  int centerItem = 0; // 0 = car, 1 = truck
  int outerPos = 0; // 0..7 around ring
  int? pickedCenter, pickedOuter;
  String phase = 'ready'; // ready, flash, answer, feedback, over
  String fb = '';
  Timer? tm;

  @override
  void dispose() {
    tm?.cancel();
    super.dispose();
  }

  void _startGame() {
    round = 0;
    score = 0;
    flashMs = 850;
    _nextTrial();
  }

  void _nextTrial() {
    tm?.cancel();
    if (round >= totalRounds) {
      Store.i.record('dual', score);
      setState(() => phase = 'over');
      return;
    }
    round++;
    centerItem = r.nextInt(2);
    outerPos = r.nextInt(8);
    pickedCenter = null;
    pickedOuter = null;
    setState(() => phase = 'flash');
    tm = Timer(Duration(milliseconds: flashMs), () {
      if (mounted) setState(() => phase = 'answer');
    });
  }

  void _check() {
    if (pickedCenter == null || pickedOuter == null) return;
    final ok = pickedCenter == centerItem && pickedOuter == outerPos;
    if (ok) {
      score += 12;
      flashMs = max(260, flashMs - 85);
      fb = 'Both right! Speeding up to ${flashMs}ms';
    } else {
      flashMs = min(1000, flashMs + 90);
      fb = 'Center was ${centerItem == 0 ? "Car 🚗" : "Truck 🚚"} · Star was at #${outerPos + 1}';
    }
    setState(() => phase = 'feedback');
    tm = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) _nextTrial();
    });
  }

  Widget _ringBoard({required bool showStimulus, required bool interactive}) {
    // 8 positions on a circle
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (c, box) {
        final sz = min(box.maxWidth, box.maxHeight);
        final rad = sz * 0.37;
        final cx = sz / 2, cy = sz / 2;
        return Stack(children: [
          // Center target
          Positioned(
            left: cx - 42,
            top: cy - 42,
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Pal.card,
                shape: BoxShape.circle,
                border: Border.all(color: Pal.accent, width: 2),
              ),
              child: showStimulus
                  ? Text(centerItem == 0 ? '🚗' : '🚚', style: const TextStyle(fontSize: 38))
                  : const Text('+', style: TextStyle(fontSize: 28, color: Colors.white54)),
            ),
          ),
          // 8 outer slots
          for (var i = 0; i < 8; i++)
            Positioned(
              left: cx + rad * cos(-pi / 2 + i * pi / 4) - 28,
              top: cy + rad * sin(-pi / 2 + i * pi / 4) - 28,
              child: GestureDetector(
                onTap: interactive ? () => setState(() => pickedOuter = i) : null,
                child: Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: pickedOuter == i ? Pal.gold : Pal.card,
                    shape: BoxShape.circle,
                    border: Border.all(color: pickedOuter == i ? Colors.white : Colors.white24),
                  ),
                  child: showStimulus
                      ? Text(i == outerPos ? '⭐' : '•',
                          style: TextStyle(fontSize: i == outerPos ? 28 : 22, color: Colors.white38))
                      : Text('${i + 1}',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: pickedOuter == i ? Colors.black : Colors.white70)),
                ),
              ),
            ),
        ]);
      }),
    );
  }

  @override
  Widget build(BuildContext c) {
    Widget body;
    if (phase == 'ready') {
      body = Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.center_focus_strong_rounded, size: 64, color: Pal.accent),
        const SizedBox(height: 14),
        Text('Split Focus (UFOV)', textAlign: TextAlign.center, style: Theme.of(c).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        const Text(
          'A brief flash will show TWO things at once:\n1. A Car 🚗 or Truck 🚚 in the center\n2. A Star ⭐ on the outer ring\n\nSpot both! Speed adapts gently to you.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, height: 1.4),
        ),
        const SizedBox(height: 24),
        SizedBox(height: 54, child: FilledButton(onPressed: _startGame, child: const Text('Start'))),
      ]);
    } else if (phase == 'flash') {
      body = Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('Look at center + outer ring!', style: TextStyle(color: Pal.gold, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _ringBoard(showStimulus: true, interactive: false),
      ]);
    } else if (phase == 'answer') {
      body = Column(children: [
        const Text('1. Tap where the ⭐ Star appeared on the ring', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Expanded(child: Center(child: _ringBoard(showStimulus: false, interactive: true))),
        const Text('2. Which vehicle was in the center?', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(backgroundColor: pickedCenter == 0 ? Pal.accent.withOpacity(.28) : null),
                onPressed: () => setState(() => pickedCenter = 0),
                child: const Text('🚗 Car', style: TextStyle(fontSize: 18)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(backgroundColor: pickedCenter == 1 ? Pal.accent.withOpacity(.28) : null),
                onPressed: () => setState(() => pickedCenter = 1),
                child: const Text('🚚 Truck', style: TextStyle(fontSize: 18)),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            onPressed: (pickedCenter != null && pickedOuter != null) ? _check : null,
            child: const Text('Confirm'),
          ),
        ),
      ]);
    } else if (phase == 'feedback') {
      body = Center(child: Text(fb, textAlign: TextAlign.center, style: Theme.of(c).textTheme.titleLarge));
    } else {
      body = Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Score: $score / ${totalRounds * 12}',
            textAlign: TextAlign.center, style: Theme.of(c).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('Fastest flash reached: ${flashMs}ms', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 20),
        SizedBox(height: 54, child: FilledButton(onPressed: _startGame, child: const Text('Play again'))),
      ]);
    }

    return Scaffold(
      appBar: AppBar(title: Text('Split Focus · $round/$totalRounds')),
      body: Padding(padding: const EdgeInsets.all(18), child: body),
    );
  }
}

// =============================================================================
// TOOL 3: IF-THEN ANCHOR COACH (Implementation Intentions)
// =============================================================================
class IfThenCoach extends StatefulWidget {
  const IfThenCoach({super.key});
  @override
  State<IfThenCoach> createState() => _IfThenCoachState();
}

class _IfThenCoachState extends State<IfThenCoach> {
  final cueCtl = TextEditingController();
  final actCtl = TextEditingController();
  List<Map<String, dynamic>> items = [];
  int rehearseLeft = 0;
  Timer? tm;

  static const presets = [
    ['the peon walks in', 'ask for the blue file'],
    ['I ring the desk bell', 'say the purpose aloud before lifting my finger'],
    ['I finish breakfast', 'take my morning medicine immediately'],
    ['I step into the kitchen', 'check the stove knob and water bottle'],
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    tm?.cancel();
    cueCtl.dispose();
    actCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = (await SharedPreferences.getInstance()).getString('ifthen_anchors');
    if (s != null) {
      setState(() => items = (jsonDecode(s) as List).cast<Map<String, dynamic>>());
    }
  }

  Future<void> _save() async =>
      (await SharedPreferences.getInstance()).setString('ifthen_anchors', jsonEncode(items));

  void _startRehearse() {
    if (cueCtl.text.trim().isEmpty || actCtl.text.trim().isEmpty) return;
    tm?.cancel();
    setState(() => rehearseLeft = 5);
    tm = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (--rehearseLeft <= 0) {
          tm?.cancel();
          items.insert(0, {'cue': cueCtl.text.trim(), 'act': actCtl.text.trim(), 'done': false});
          cueCtl.clear();
          actCtl.clear();
          _save();
          Store.i.tool('ifthen', 8);
        }
      });
    });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('If-Then Anchor Coach')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text(
            'Research shows saying an "IF [cue] → THEN [action]" sentence aloud and picturing it for 5 seconds locks the intention into memory.',
            style: TextStyle(color: Colors.white70, height: 1.35),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final p in presets)
              ActionChip(
                label: Text(p[0], style: const TextStyle(fontSize: 12)),
                onPressed: () => setState(() {
                  cueCtl.text = p[0];
                  actCtl.text = p[1];
                }),
              ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: cueCtl,
            decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'IF / WHEN (e.g. the peon walks in)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: actCtl,
            decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'THEN I WILL (e.g. ask for the blue file)'),
          ),
          const SizedBox(height: 12),
          if (rehearseLeft > 0)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Pal.accent.withOpacity(.18), borderRadius: BorderRadius.circular(14)),
              child: Text(
                'Say aloud & picture it (${rehearseLeft}s):\n"When ${cueCtl.text.trim()}, I will ${actCtl.text.trim()}."',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Pal.accent),
              ),
            )
          else
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _startRehearse,
                icon: const Icon(Icons.record_voice_over_rounded),
                label: const Text('Speak aloud & lock (5s)'),
              ),
            ),
          const SizedBox(height: 20),
          Text('Your saved anchors (${items.length})', style: Theme.of(c).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (var i = 0; i < items.length; i++)
            Card(
              color: Pal.card,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Checkbox(
                  value: items[i]['done'] == true,
                  onChanged: (v) {
                    setState(() => items[i]['done'] = v == true);
                    _save();
                  },
                ),
                title: Text('WHEN: ${items[i]['cue']}'),
                subtitle: Text('THEN: ${items[i]['act']}', style: const TextStyle(color: Pal.accent)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    setState(() => items.removeAt(i));
                    _save();
                  },
                ),
              ),
            ),
        ]),
      );
}
