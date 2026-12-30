/// Dates, numbers and labels in plain words.
library;

import 'dart:math' as math;

import 'coach.dart' as c;
import 'data.dart';
import 'models.dart';
import 'state.dart';

const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _long = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

String kg(double n) => '${tidy((n * 10).round() / 10)}';
String weekday(String d) => _long[c.dow(d)];
String longDate(String d) => '${weekday(d)}, ${c.dayOf(d).day} ${_months[c.dayOf(d).month - 1]}';
String shortDate(String d) => '${c.dayOf(d).day} ${_months[c.dayOf(d).month - 1].substring(0, 3)}';
String when(String d) {
  final n = c.diff(app.today, d);
  return n == 0 ? 'today' : n == 1 ? 'tomorrow' : n > 1 && n < 7 ? 'on ${weekday(d)}' : 'on ${shortDate(d)}';
}

String plural(int n, String w) => '$n $w${n == 1 ? '' : 's'}';
String clock(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

String nameOf(String id) => exercises[id]!['n'];
String unitOf(String id) => exercises[id]!['unit'];

const _pound = .45359237;

/// Whether lifting weights are shown in pounds.
bool get pounds => app.hasProfile && app.me.lb;
String get massUnit => pounds ? 'lb' : 'kg';

/// A lifting weight as a number, in the unit of the person.
String mass(double kilos) => pounds ? kg((kilos / _pound * 2).round() / 2) : kg(kilos);

/// The smallest change of weight, in kilograms.
double stepOf(String id) {
  final s = ((exercises[id]!['step'] ?? 1) as num).toDouble();
  return pounds ? (s <= 1 ? 2.5 : s < 5 ? 5 : 10) * _pound : s;
}

/// The nearest weight that exists on an American rack, for people who use pounds.
double onRack(String id, double kilos) {
  if (!pounds || unitOf(id) != 'kg') return kilos;
  final s = stepOf(id), w = math.max(1, (kilos / s).round()) * s;
  // Rounding must not turn one step up into two.
  final last = c.past(app.sessions, id).lastOrNull;
  if (last == null || last.e.sets.isEmpty) return w;
  final top = (c.topWeight(last.e) / s).round() * s;
  return kilos > top && w > top + s * 1.01 ? top + s : w;
}

String countOf(String id) => unitOf(id) == 'sec' ? 'seconds' : exercises[id]!['count'] ?? 'reps';
String repText(String id, List<int> r) {
  final e = exercises[id]!;
  return '${r[0]} to ${r[1]} ${countOf(id)}${e['per2'] == null ? '' : ', ${e['per2']}'}';
}

String setText(String id, SetLog s) => switch (unitOf(id)) {
  'kg' => '${mass(s.w)} × ${s.r}',
  'sec' => '${s.r} s',
  _ => '${s.r}',
};
String titleOf(Session s) => s.title.isEmpty ? sessionTypes[s.type]! : s.title;
