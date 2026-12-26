/// Dates, numbers and labels in plain words.
library;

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
double stepOf(String id) => ((exercises[id]!['step'] ?? 1) as num).toDouble();
String repText(String id, List<int> r) {
  final e = exercises[id]!;
  return '${r[0]} to ${r[1]} ${e['unit'] == 'sec' ? 'seconds' : 'reps'}${e['per2'] == null ? '' : ', ${e['per2']}'}';
}

String setText(String id, SetLog s) => switch (unitOf(id)) {
  'kg' => '${kg(s.w)} × ${s.r}',
  'sec' => '${s.r} s',
  _ => '${s.r}',
};
String titleOf(Session s) => s.title.isEmpty ? sessionTypes[s.type]! : s.title;
