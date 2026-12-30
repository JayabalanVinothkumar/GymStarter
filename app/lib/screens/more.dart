/// The 12-week plan, search, and workouts typed in by hand.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../bridge.dart';
import '../coach.dart' as c;
import '../data.dart';
import '../guides.dart';
import '../models.dart';
import '../muscles.dart';
import '../state.dart';
import '../theme.dart';
import '../words.dart';
import 'body.dart';
import 'form.dart';
import 'pages.dart';
import 'sheets.dart';

// ---------- 12 weeks ----------
String _line(WorkoutItem i) => '${nameOf(i.id)}, ${i.sets} × ${i.reps[0]} to ${i.reps[1]}${countOf(i.id) == 'reps' ? '' : ' ${countOf(i.id)}'}';

/// The plan as a page for the printer. Holds nothing about the person.
String planHtml(List<c.PlanWeek> weeks) {
  String e(String s) => const HtmlEscape().convert(s);
  final out = StringBuffer('<h1>My 12 weeks</h1><p>Made with First Rep. Write your weights in the empty column.</p>');
  // Weeks with the same work are printed once.
  final groups = <String, List<c.PlanWeek>>{};
  for (final w in weeks) {
    (groups[jsonEncode([for (final k in w.workouts) [k.title, k.cardio, for (final i in k.items) _line(i)]])] ??= []).add(w);
  }
  for (final g in groups.values) {
    final w = g.firstWhere((x) => x.n % 4 != 0, orElse: () => g.first);
    out.write('<h2>${g.length == 1 ? 'Week' : 'Weeks'} ${g.map((w) => w.n).join(', ')}: ${e(w.phase.name)}</h2><p>${e(w.note)}</p>');
    for (final k in w.workouts) {
      out.write('<section><b>${e(k.title)}</b><table>');
      for (final i in k.items) {
        out.write('<tr><td>${e(_line(i))}</td><td>&nbsp;</td></tr>');
      }
      if (k.cardio > 0) out.write('<tr><td>${k.cardio} minutes of cardio</td><td>&nbsp;</td></tr>');
      out.write('</table></section>');
    }
  }
  return '$out';
}

/// One week as a picture to share. Holds nothing about the person.
String planCard(c.PlanWeek w) => jsonEncode({
  'title': 'Week ${w.n}',
  'sub': '${w.phase.name}. ${plural(w.workouts.length, 'workout')}, ${plural(w.sets, 'set')}.',
  'foot': 'First Rep',
  'blocks': [
    for (final k in w.workouts)
      {'h': k.title, 'lines': [for (final i in k.items) _line(i), if (k.cardio > 0) '${k.cardio} minutes of cardio']},
  ],
});

class ProgramPage extends StatefulWidget {
  const ProgramPage({super.key});
  @override
  State<ProgramPage> createState() => _ProgramPageState();
}

class _ProgramPageState extends State<ProgramPage> {
  int? _n;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final weeks = c.program(app.me, app.sessions, app.today), now = weeks.firstWhere((w) => w.now, orElse: () => weeks.first);
      final w = weeks.where((x) => x.n == _n).firstOrNull ?? now, p = app.me;
      return Sheet(
        foot: [Pair(Btn('Print', () => Bridge.printPage(planHtml(weeks)), kind: Kind.line), Btn('Share week ${w.n}', () => Bridge.share(planCard(w))))],
        children: [
          Semantics(header: true, child: Text('Your 12 weeks', style: context.h1)),
          gap(8),
          Text([goals[p.goal]!.$1, plural(p.days.length, 'day'), gears[p.gear]!, if (p.focus != 'even') 'more ${focuses[p.focus]!.toLowerCase()}'].join(', '), style: context.soft),
          LinkText('Change this', () => openForm(context, edit: p)),
          gap(10),
          for (var row = 0; row < weeks.length; row += 6) ...[
            if (row > 0) gap(6),
            Row(
              children: [
                for (final (i, x) in weeks.skip(row).take(6).indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Press(
                      label: 'Week ${x.n}${x.done ? ', done' : x.now ? ', now' : ''}',
                      selected: x == w,
                      onTap: () => setState(() => _n = x.n),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: x == w ? context.tone.ink : context.tone.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: x.now ? accent : Colors.transparent, width: 2.5),
                        ),
                        child: x.done ? Icon(Icons.check_rounded, size: 20, color: x == w ? context.tone.bg : accent) : Text('${x.n}', style: context.h2.copyWith(fontSize: 16, color: x == w ? context.tone.bg : null)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          gap(20),
          Semantics(liveRegion: true, child: Text('Week ${w.n}: ${w.phase.name}${w.now ? ', you are here' : ''}', style: context.h2.copyWith(fontSize: 22))),
          gap(6),
          Text(w.note, style: context.body),
          for (final k in w.workouts) ...[
            h2(context, k.title),
            Rows([
              for (final i in k.items) RowItem(nameOf(i.id), sub: '${i.sets} sets of ${repText(i.id, i.reps)}', lead: MovePic(i.id), onTap: () => go(context, ExercisePage(i.id))),
              if (k.cardio > 0) RowItem('${k.cardio} minutes of cardio', lead: MovePic(p.gear == 'gym' ? 'walk' : 'march'), onTap: () => go(context, const CardioPage())),
            ]),
          ],
          if (w.muscles.isNotEmpty) ...[
            h2(context, 'What this week trains'),
            Text('${plural(w.sets, 'set')} in ${plural(w.workouts.length, 'workout')}.', style: context.soft),
            gap(10),
            MuscleBars(w.muscles),
          ],
          gap(14),
          Text('The plan counts workouts, not dates. Tap an exercise to swap it. Your weights are worked out from what you really lifted, just before each workout.', style: context.small),
        ],
      );
    },
  );
}

// ---------- search ----------
String _plain(String s) => s.toLowerCase().replaceAll('ä', 'a').replaceAll('ö', 'o').replaceAll('ü', 'u').replaceAll('ß', 'ss').replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');

/// Whether every word of the question is in the text. "pushup" also finds "Push-up".
bool finds(String q, String text) {
  final t = _plain(text), tight = t.replaceAll(' ', '');
  return _plain(q).split(' ').where((w) => w.isNotEmpty).every((w) => ' $t'.contains(' $w') || w.length > 3 && tight.contains(w));
}

/// Exercises that fit the words, by name first, then by the muscle they train.
List<String> findExercises(String q) {
  final name = [for (final e in exercises.entries) if (finds(q, '${e.value['n']} ${e.value['de']}')) e.key];
  final rest = [for (final e in exercises.entries) if (!name.contains(e.key) && finds(q, '${e.value['n']} ${e.value['works']} ${gears[gearOf(e.key)]} ${[for (final (m, l) in workOf(e.key)) if (l == 3) '${muscles[m]!.name} ${muscles[m]!.de}'].join(' ')}')) e.key];
  // Whole words before parts of words: "back" is a back squat before it is a kickback.
  int late(String id) => ' ${_plain('${exercises[id]!['n']} ${exercises[id]!['de']}')}'.contains(' ${_plain(q).trim()}') ? 0 : 1;
  return [for (final i in [0, 1]) ...name.where((x) => late(x) == i), ...rest];
}

class SearchPage extends StatefulWidget {
  /// With [pick], a tap closes the page and hands over the exercise.
  const SearchPage({super.key, this.pick = false});
  final bool pick;
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _text = TextEditingController();
  String? _gear;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _text.text.trim(), any = q.isEmpty;
    final ex = [for (final id in any ? exercises.keys : findExercises(q)) if (_gear == null || gearOf(id) == _gear) id];
    final ms = any || widget.pick ? const <String>[] : [for (final m in muscles.entries) if (finds(q, '${m.value.name} ${m.value.de}')) m.key];
    final guides = <(String, String, VoidCallback)>[
      if (!any && !widget.pick) ...[
        for (final l in [...learnPages, const {'id': 'food', 't': 'Food and drink', 'd': 'What to eat for your goal', 'b': []}])
          if (finds(q, '${l['t']} ${l['d']} ${[for (final b in l['b'] as List) b[0]].join(' ')}')) (l['t'], l['d'], () => go(context, LearnPage(l['id']))),
        for (final (t, by, about, url) in shelf)
          if (finds(q, '$t $by $about')) (t, 'Opens $by', () => Bridge.open(url)),
      ],
    ];
    final qs = any || widget.pick ? const <(String, String)>[] : [for (final x in questions) if (finds(q, x.$1)) x];
    return Sheet(
      head: widget.pick ? 'Pick an exercise' : 'Search',
      top: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: 'Search',
              child: TextField(
                controller: _text,
                autofocus: !widget.pick,
                style: context.body.copyWith(fontSize: 18),
                textInputAction: TextInputAction.search,
                decoration: box(context, hint: widget.pick ? 'Exercise or muscle' : 'Exercise, muscle or question').copyWith(prefixIcon: Icon(Icons.search_rounded, color: context.tone.soft)),
                onChanged: (_) => setState(() {}),
              ),
            ),
            gap(10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final (g, t) in [(null, 'All'), for (final g in gears.entries) (g.key, g.value)]) Padding(padding: const EdgeInsets.only(right: 8), child: Choice(t, _gear == g, () => setState(() => _gear = g))),
              ]),
            ),
          ],
        ),
      ),
      children: [
        if (ms.isNotEmpty) ...[_head('Muscles'), Rows([for (final m in ms) RowItem(muscles[m]!.name, sub: 'Exercises, warm-up and stretch. German: ${muscles[m]!.de}', onTap: () => go(context, BodyPage(muscle: m)))]), gap(22)],
        if (qs.isNotEmpty) ...[_head('Questions'), Rows([for (final x in qs) RowItem(x.$1, onTap: () => go(context, QuestionsPage(open: x.$1)))]), gap(22)],
        if (ex.isNotEmpty) ...[
          _head(plural(ex.length, 'exercise')),
          Rows([for (final id in ex) RowItem(nameOf(id), sub: '${exercises[id]!['works']}. German: ${exercises[id]!['de']}', lead: MovePic(id), onTap: () => widget.pick ? Navigator.of(context).pop(id) : go(context, ExercisePage(id)))]),
          gap(22),
        ],
        if (guides.isNotEmpty) ...[_head('Guides'), Rows([for (final (t, s, f) in guides) RowItem(t, sub: s, onTap: f)])],
        if (ms.isEmpty && qs.isEmpty && ex.isEmpty && guides.isEmpty) Text('Nothing found. Try a shorter word, such as "back" or "squat".', style: context.soft),
      ],
    );
  }

  Widget _head(String t) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t, style: context.h2));
}

// ---------- by hand ----------
class PastPage extends StatefulWidget {
  const PastPage({super.key});
  @override
  State<PastPage> createState() => _PastPageState();
}

class _Entry {
  _Entry(this.id, this.w, this.r);
  final String id;
  double w;
  int sets = 3, r;
}

class _PastPageState extends State<PastPage> {
  late String _date = c.addDays(app.today, -1);
  String _type = 'full';
  int _mins = 45;
  final _ex = <_Entry>[];
  String? _err;

  Future<void> _pickDate() async {
    final now = DateTime.now(), x = await showDatePicker(context: context, initialDate: c.dayOf(_date), firstDate: now.subtract(const Duration(days: 730)), lastDate: now);
    if (x != null) setState(() => _date = c.ymd(x));
  }

  Future<void> _add() async {
    final id = await go<String>(context, const SearchPage(pick: true));
    if (id == null || !mounted || _ex.any((e) => e.id == id)) return;
    final last = c.past(app.sessions, id).lastOrNull?.e.sets.lastOrNull, ex = exercises[id]!, r = (ex['reps'] as List?)?.cast<int>() ?? [10, 12];
    final load = c.loadFor(app.me, app.sessions, id, r, app.today);
    setState(() {
      _err = null;
      _ex.add(_Entry(id, last?.w ?? onRack(id, load.w), last?.r ?? r.first));
    });
  }

  void _save() {
    if (_type != 'cardio' && _ex.isEmpty) return setState(() => _err = 'Add at least one exercise, or pick Cardio.');
    app.addPast(date: _date, type: _type, title: sessionTypes[_type]!, mins: _mins, ex: _type == 'cardio' ? const [] : [for (final e in _ex) (e.id, [for (var i = 0; i < e.sets; i++) (w: unitOf(e.id) == 'kg' ? e.w : 0.0, r: e.r)])]);
    toast(context, 'Workout added');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Sheet(
    foot: [
      if (_err != null) Semantics(liveRegion: true, child: Text(_err!, style: context.body.copyWith(color: context.tone.bad, fontWeight: FontWeight.w600))),
      Btn('Save workout', _save),
    ],
    children: [
      Semantics(header: true, child: Text('Add a past workout', style: context.h1)),
      gap(6),
      Text('Trained without the app? Add it here, so your next weights fit.', style: context.soft),
      gap(18),
      Rows([RowItem(longDate(_date), end: 'Change', onTap: _pickDate)]),
      gap(14),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final e in sessionTypes.entries) Choice(e.value, _type == e.key, () => setState(() => _type = e.key))]),
      gap(14),
      Stepper2(value: '$_mins', unit: 'minutes', onLess: () => setState(() => _mins = (_mins - 5).clamp(5, 180)), onMore: () => setState(() => _mins = (_mins + 5).clamp(5, 180))),
      if (_type != 'cardio') ...[
        for (final e in _ex) ...[
          gap(22),
          Row(
            children: [
              MovePic(e.id),
              const SizedBox(width: 12),
              Expanded(child: Text(nameOf(e.id), style: context.h3)),
              Press(label: 'Remove ${nameOf(e.id)}', onTap: () => setState(() => _ex.remove(e)), child: SizedBox(width: 48, height: 48, child: Icon(Icons.delete_outline_rounded, color: context.tone.soft))),
            ],
          ),
          gap(10),
          Row(
            children: [
              Expanded(child: Stepper2(value: '${e.sets}', unit: 'sets', onLess: () => setState(() => e.sets = (e.sets - 1).clamp(1, 10)), onMore: () => setState(() => e.sets = (e.sets + 1).clamp(1, 10)))),
              const SizedBox(width: 10),
              Expanded(child: Stepper2(value: '${e.r}', unit: countOf(e.id), onLess: () => setState(() => e.r = (e.r - (unitOf(e.id) == 'sec' ? 5 : 1)).clamp(1, 600)), onMore: () => setState(() => e.r = (e.r + (unitOf(e.id) == 'sec' ? 5 : 1)).clamp(1, 600)))),
            ],
          ),
          if (unitOf(e.id) == 'kg') ...[
            gap(10),
            Stepper2(value: mass(e.w), unit: [massUnit, ?exercises[e.id]!['per'] as String?].join(' '), onLess: () => setState(() => e.w = (e.w - stepOf(e.id)).clamp(0, 500)), onMore: () => setState(() => e.w = (e.w + stepOf(e.id)).clamp(0, 500))),
          ],
        ],
        gap(18),
        Btn('Add an exercise', _add, kind: Kind.line),
      ],
    ],
  );
}
