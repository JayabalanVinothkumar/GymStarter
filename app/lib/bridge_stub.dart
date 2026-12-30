// Stands in for the browser in tests.
final memory = <String, String>{};

class Bridge {
  static String? read(String key) => memory[key];
  static bool write(String key, String? value) {
    value == null ? memory.remove(key) : memory[key] = value;
    return true;
  }

  static bool offer = false, ready = false, ios = false;
  static void onInstallChange(void Function() f) {}
  static void install() {}
  static void wake() {}
  static void beep() {}
  static void tap() {}
  static void open(String url) {}
  static void save(String name, String text) {}
  static void share(String card) {}
  static void printPage(String html) {}
  static Future<String?> pick() async => null;
  static void started() {}
}
