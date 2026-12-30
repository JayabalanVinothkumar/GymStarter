import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// The helpers in web/bridge.js.
@JS('firstRep')
external _Js get _js;

extension type _Js(JSObject _) implements JSObject {
  external bool get offer;
  external bool get ready;
  external bool get ios;
  external set onchange(JSFunction f);
  external void install();
  external void wake();
  external void beep();
  external void tap();
  external void save(String name, String text);
  external void share(String card);
  external void printPage(String html);
  external JSPromise<JSString?> pick();
  external void started();
}

class Bridge {
  static String? read(String key) {
    try {
      return web.window.localStorage.getItem(key);
    } catch (_) {
      return null;
    }
  }

  /// False when the phone refuses to save, for example in private browsing.
  static bool write(String key, String? value) {
    try {
      value == null ? web.window.localStorage.removeItem(key) : web.window.localStorage.setItem(key, value);
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool get offer => _js.offer;
  static bool get ready => _js.ready;
  static bool get ios => _js.ios;
  static void onInstallChange(void Function() f) => _js.onchange = f.toJS;
  static void install() => _js.install();
  static void wake() => _js.wake();
  static void beep() => _js.beep();
  static void tap() => _js.tap();
  static void open(String url) => web.window.open(url, '_blank', 'noopener');
  static void save(String name, String text) => _js.save(name, text);
  /// Shares a picture made from [card]: {title, sub, blocks: [{h, lines}]} as JSON. Saves it where sharing is not possible.
  static void share(String card) => _js.share(card);
  static void printPage(String html) => _js.printPage(html);
  static Future<String?> pick() async => (await _js.pick().toDart)?.toDart;
  static void started() => _js.started();
}
