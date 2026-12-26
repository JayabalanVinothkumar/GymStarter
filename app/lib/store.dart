/// Saving. Everything is a small document with a time stamp, in the same place and shape as the first web version.
library;

import 'dart:convert';

import 'bridge.dart';
import 'models.dart';

class Store {
  static const _key = 'firstrep.v1', _dev = 'firstrep.device', _live = 'firstrep.live';
  static final _id = RegExp(r'^[psw]_[\w-]+$');

  Map<String, Json> _docs = {};
  Json _device = {};

  /// True when the phone refused to save.
  bool broken = false;

  void open() {
    _docs = {
      for (final e in _read(_key).entries)
        if (e.value is Map) e.key: Map<String, dynamic>.from(e.value),
    };
    _device = _read(_dev);
  }

  Json _read(String key) {
    try {
      return Map<String, dynamic>.from(jsonDecode(Bridge.read(key) ?? '{}') as Map);
    } catch (_) {
      return {};
    }
  }

  void _write(String key, Object? v) => broken = !Bridge.write(key, v == null ? null : jsonEncode(v)) || broken;

  void put(String id, Json v) {
    _docs[id] = {...v, 'u': DateTime.now().millisecondsSinceEpoch};
    _write(_key, _docs);
  }

  void delete(String id) => put(id, {'gone': true});

  Map<String, Json> list(String prefix) => {
    for (final e in _docs.entries)
      if (e.key.startsWith(prefix) && e.value['gone'] != true) e.key: e.value,
  };

  dynamic device(String k) => _device[k];
  void setDevice(Json o) {
    _device = {..._device, ...o};
    _write(_dev, _device);
  }

  Live? get live {
    final raw = Bridge.read(_live);
    try {
      return raw == null ? null : Live.from(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  set live(Live? l) => _write(_live, l?.toJson());

  String exportText() => jsonEncode({'app': 'first-rep', 'v': 1, 'docs': list('')});

  /// Returns how many documents came in. Throws when the text is not a backup.
  int importText(String t) {
    final o = jsonDecode(t);
    if (o is! Map || o['app'] != 'first-rep' || o['docs'] is! Map) throw const FormatException('not a backup');
    var n = 0;
    for (final e in (o['docs'] as Map).entries) {
      if (_id.hasMatch('${e.key}') && e.value is Map) {
        put(e.key, Map<String, dynamic>.from(e.value)..remove('u'));
        n++;
      }
    }
    return n;
  }
}
