/// The five questions that make a plan, also used to change it.
library;

import 'package:material_ui/material_ui.dart';

import '../coach.dart' as c;
import '../data.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../words.dart';
import 'pages.dart';
import 'sheets.dart';

void openForm(BuildContext context, {Profile? edit}) => go(context, ProfileForm(edit: edit));

const _healthPoints = [
  'A heart condition, high blood pressure or diabetes',
  'Chest pain, at rest or when active',
  'Fainting or dizziness in the last year',
  'Another long-term condition, or medicine for one',
  'Pregnant, or gave birth in the last 6 months',
  'Recent surgery or an injury',
  'A doctor told you to exercise only under supervision',
];

class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key, this.edit});
  final Profile? edit;
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  int _step = 0;
  String? _err, _note;
  bool _noted = false;
  late final Json d;
  late final _text = {for (final k in ['name', 'age', 'height', 'weight', 'target']) k: TextEditingController(text: '${d[k] ?? ''}')};
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final e = widget.edit, saved = app.store.device('draft');
    if (e != null) {
      d = {...e.toJson(), 'weight': kg(e.weight), 'trainer': e.trainer ?? 'f'};
      _noted = e.goal == 'lose';
    } else {
      d = {'gear': 'gym', 'exp': 'new', 'focus': 'even', 'days': <int>[], 'mins': 45, 'start': c.addDays(app.today, 3), 'limits': <String>[], 'diet': 'all', 'cuisine': 'both', 'cleared': false};
      // Someone who left halfway finds their answers again.
      if (saved is Map && saved['d'] is Map && saved['id'] == null) {
        final o = saved['d'] as Map;
        for (final k in ['name', 'age', 'height', 'weight', 'target', 'sex', 'trainer', 'goal', 'active', 'diet', 'cuisine', 'gear', 'exp', 'focus']) {
          if (o[k] is String && (o[k] as String).isNotEmpty) d[k] = o[k];
        }
        if (o['start'] is String && '${o['start']}'.compareTo(app.today) >= 0) d['start'] = o['start'];
        d['days'] = [for (final x in o['days'] is List ? o['days'] as List : const []) if (x is int && x >= 0 && x < 7) x];
        d['limits'] = [for (final x in o['limits'] is List ? o['limits'] as List : const []) if (bodyLimits.containsKey(x)) x as String];
      }
    }
  }

  @override
  void dispose() {
    for (final t in _text.values) {
      t.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _set(String k, Object? v) {
    setState(() {
      d[k] = v;
      if (v == 'x') d['trainer'] ??= 'f';
      _err = null;
      if (k == 'goal') {
        _note = null;
        _noted = false;
      }
    });
    _keep();
  }

  void _keep() {
    if (widget.edit != null) return;
    app.store.setDevice({'draft': {'step': _step, 'd': {...d, for (final e in _text.entries) e.key: e.value.text}}});
  }

  double? _n(String k) => double.tryParse(_text[k]!.text.trim().replaceAll(',', '.'));

  String? _check() {
    bool within(String k, double a, double b) => (_n(k) ?? -1) >= a && _n(k)! <= b;
    switch (_step) {
      case 0:
        if (_text['name']!.text.trim().isEmpty) return 'Enter a first name.';
        if (!within('age', 14, 100)) return 'Enter an age from 14 to 100. Younger people should train with a coach.';
        if (!within('height', 120, 230)) return 'Enter your height in cm, from 120 to 230.';
        if (!within('weight', 30, 300)) return 'Enter your weight in kg, from 30 to 300.';
        if (d['sex'] == null) return 'Pick one option for sex. "Prefer not to say" is fine.';
      case 1:
        if (d['goal'] == null) return 'Pick one goal. You can change it at any time.';
        if (d['goal'] == 'lose' && _text['target']!.text.trim().isNotEmpty && (_n('target') ?? 0) <= 0) return 'Enter the target weight in kg, or leave it empty.';
        final g = c.goalCheck(goal: d['goal'], age: _n('age')!, height: _n('height')!, weight: _n('weight')!, target: d['goal'] == 'lose' ? _n('target') : null);
        if (g.block != null) return g.block;
        if (g.note != null && !_noted) {
          _noted = true;
          setState(() => _note = '${g.note} Tap Continue to keep this goal.');
          return '';
        }
      case 2:
        if ((d['days'] as List).isEmpty) return 'Pick at least one training day.';
        if ((d['days'] as List).length > 5) return 'Pick five days at most. Your muscles need rest to grow.';
        if (d['active'] == null) return 'Pick how active you are today.';
      case 3:
        if (d['health'] == null) return 'Answer the health question, so the plan is safe for you.';
    }
    return null;
  }

  void _move(int by) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step += by;
      _err = _note = null;
    });
    _scroll.jumpTo(0);
    _keep();
  }

  void _next() {
    final e = _check();
    if (e != null) return setState(() => _err = e.isEmpty ? null : e);
    if (_step < 4) return _move(1);
    final edit = widget.edit, w = _n('weight')!, health = d['health'] == true, name = _text['name']!.text.trim();
    app.saveProfile(edit?.id ?? DateTime.now().millisecondsSinceEpoch.toRadixString(36), {
      'name': name.length > 24 ? name.substring(0, 24) : name, 'age': _n('age')!.round(), 'sex': d['sex'], 'height': tidy(_n('height')!), 'weight': tidy(w),
      'target': d['goal'] == 'lose' && _n('target') != null ? tidy(_n('target')!) : null, 'goal': d['goal'], 'active': d['active'],
      'days': [...d['days'] as List]..sort(), 'mins': d['mins'], 'start': d['start'], 'limits': d['limits'], 'health': health,
      'cleared': health && d['cleared'] == true, 'diet': d['diet'], 'cuisine': d['cuisine'], 'gear': d['gear'], 'exp': d['exp'], 'focus': d['focus'], if (d['sex'] == 'x') 'trainer': d['trainer'] ?? 'f', //
    }, newWeight: edit == null || kg(w) != kg(edit.weight));
    final nav = Navigator.of(context);
    if (edit != null) {
      toast(context, 'Changes saved');
      nav.pop();
    } else {
      nav.pushReplacement(MaterialPageRoute(builder: (_) => const ReadyPage()));
    }
  }

  // ---------- pieces ----------
  Widget _field(String k, String label, {String? unit, TextInputType type = const TextInputType.numberWithOptions(decimal: true)}) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Text(label, style: context.h3)),
        gap(7),
        Semantics(
          label: label,
          child: TextField(
            controller: _text[k],
            keyboardType: type,
            textInputAction: TextInputAction.next,
            textCapitalization: k == 'name' ? TextCapitalization.words : TextCapitalization.none,
            style: context.body.copyWith(fontSize: 18),
            decoration: box(context, unit: unit),
            onChanged: (_) => _keep(),
          ),
        ),
      ],
    ),
  );

  Widget _q(String t, [String? hint]) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: context.h3), if (hint != null) Text(hint, style: context.small)]),
  );

  Widget _pick(String k, List<(Object, String, String?)> o, {bool wide = false}) => wide
      ? Column(children: [for (final (v, t, s) in o) Padding(padding: const EdgeInsets.only(bottom: 10), child: Choice(t, d[k] == v, () => _set(k, v), sub: s, wide: true))])
      : Wrap(spacing: 8, runSpacing: 8, children: [for (final (v, t, s) in o) Choice(t, d[k] == v, () => _set(k, v), sub: s)]);

  void _flip(String k, Object v) {
    final l = [...d[k] as List];
    l.contains(v) ? l.remove(v) : l.add(v);
    _set(k, k == 'days' ? l.cast<int>() : l.cast<String>());
  }

  Future<void> _date() async {
    final now = DateTime.now(), at = c.dayOf(d['start']);
    final first = at.isBefore(now) ? at : now;
    final x = await showDatePicker(context: context, initialDate: at, firstDate: first, lastDate: now.add(const Duration(days: 365)));
    if (x != null) _set('start', c.ymd(x));
  }

  List<Widget> _body() => switch (_step) {
    0 => [
      Text(widget.edit == null ? 'Who is starting?' : 'About you', style: context.h1),
      gap(22),
      _field('name', 'First name', type: TextInputType.name),
      Row(children: [Expanded(child: _field('age', 'Age', unit: 'years', type: TextInputType.number)), const SizedBox(width: 12), Expanded(child: _field('height', 'Height', unit: 'cm'))]),
      _field('weight', 'Weight now', unit: 'kg'),
      _q('Sex', 'Used to estimate first weights and food needs, and to pick your 3D trainer.'),
      _pick('sex', const [('f', 'Female', null), ('m', 'Male', null), ('x', 'Prefer not to say', null)]),
      if (d['sex'] == 'x') ...[_q('3D trainer', 'Who should show you the exercises?'), _pick('trainer', const [('f', 'Woman', null), ('m', 'Man', null)])],
    ],
    1 => [
      Text('What do you want most?', style: context.h1),
      gap(22),
      _pick('goal', [for (final g in goals.entries) (g.key, g.value.$1, g.value.$2)], wide: true),
      if (d['goal'] == 'lose') ...[gap(8), _field('target', 'Target weight (optional)', unit: 'kg')],
      if (_note != null) Note(body: _note!),
      _q('Train one part more?', 'It gets extra sets. The rest still gets its share.'),
      _pick('focus', [for (final e in focuses.entries) (e.key, e.value, null)]),
    ],
    2 => [
      Text('Your training', style: context.h1),
      gap(10),
      _q('What can you train with?'),
      _pick('gear', [for (final e in gears.entries) (e.key, e.value, null)]),
      gap(10),
      _q('How long have you been lifting?'),
      _pick('exp', [for (final e in experience.entries) (e.key, e.value.$1, e.value.$2)], wide: true),
      _q('Which days can you train?', 'Two or three is a great start. Leave at least two days free.'),
      Row(
        children: [
          for (final (i, n) in dayNames.indexed) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(
              child: Press(
                onTap: () => _flip('days', i),
                checked: (d['days'] as List).contains(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: (d['days'] as List).contains(i) ? accent : context.tone.card, borderRadius: BorderRadius.circular(14)),
                  child: Text(n, style: context.h3.copyWith(fontSize: 14.5, color: (d['days'] as List).contains(i) ? onAccent : null)),
                ),
              ),
            ),
          ],
        ],
      ),
      gap(10),
      _q(d['gear'] == 'gym' ? 'How long per visit?' : 'How long per workout?', 'Without changing and showering.'),
      _pick('mins', const [(30, '30 min', null), (45, '45 min', null), (60, '60 min', null)]),
      gap(10),
      _q(d['gear'] == 'gym' ? 'First visit' : 'First workout'),
      Rows([RowItem(longDate(d['start']), onTap: _date, end: 'Change')]),
      gap(10),
      _q('How active are you today?'),
      _pick('active', const [('low', 'Mostly sitting', null), ('mid', 'On my feet a bit', null), ('high', 'Active most days', null)]),
    ],
    3 => [
      Text('Your body', style: context.h1),
      gap(10),
      _q('Any spot that hurts easily?', 'The plan avoids exercises that load it most.'),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final e in bodyLimits.entries) Choice(e.value, (d['limits'] as List).contains(e.key), () => _flip('limits', e.key))]),
      gap(10),
      _q('Does any of this apply to you?'),
      for (final p in _healthPoints)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(margin: const EdgeInsets.only(top: 9, right: 11), width: 6, height: 6, color: accent), Expanded(child: Text(p, style: context.body.copyWith(fontSize: 15.5)))]),
        ),
      gap(8),
      _pick('health', const [(false, 'No, none', null), (true, 'Yes, at least one', null)]),
      if (d['health'] == true) ...[
        gap(14),
        const Note(title: 'Check with your doctor first', body: 'Until then the app plans easy walking and cycling only. It never asks which point applies.', strong: true),
        Rows([RowItem('My doctor said I can lift weights', checked: d['cleared'] == true, onTap: () => _set('cleared', d['cleared'] != true))]),
      ],
    ],
    _ => [
      Text('Food you like', style: context.h1),
      gap(10),
      _q('What do you eat?'),
      _pick('diet', const [('all', 'Everything', null), ('egg', 'Vegetarian with eggs', null), ('veg', 'Vegetarian', null), ('vegan', 'Vegan', null)]),
      gap(10),
      _q('Meal ideas from'),
      _pick('cuisine', const [('indian', 'Indian', null), ('europe', 'European', null), ('both', 'Both', null)]),
    ],
  };

  @override
  Widget build(BuildContext context) => Sheet(
    head: 'Step ${_step + 1} of 5',
    progress: (_step + 1) / 5,
    controller: _scroll,
    onClose: () {
      if (widget.edit == null) app.store.setDevice({'draft': null});
      Navigator.of(context).pop();
    },
    foot: [
      if (_err != null) Semantics(liveRegion: true, child: Text(_err!, style: context.body.copyWith(color: context.tone.bad, fontWeight: FontWeight.w600))),
      if (_step == 0)
        Btn('Continue', _next)
      else
        Pair(Btn('Back', () => _move(-1), kind: Kind.line), Btn(_step < 4 ? 'Continue' : widget.edit != null ? 'Save changes' : 'Make my plan', _next)),
    ],
    children: _body(),
  );
}
