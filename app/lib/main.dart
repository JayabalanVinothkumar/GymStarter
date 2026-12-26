import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'bridge.dart';
import 'screens/tabs.dart';
import 'state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics(); // so VoiceOver works without an extra tap
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['Archivo'], 'Archivo is licensed under the SIL Open Font License 1.1.');
  });
  app.open();
  runApp(const FirstRep());
  WidgetsBinding.instance.addPostFrameCallback((_) => Bridge.started());
}

class FirstRep extends StatelessWidget {
  const FirstRep({super.key});
  @override
  Widget build(BuildContext context) => Watch(
    notifier: app,
    child: MaterialApp(
      title: 'First Rep',
      debugShowCheckedModeBanner: false,
      theme: themeFor(Brightness.light),
      darkTheme: themeFor(Brightness.dark),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en', 'GB')],
      home: const Home(),
    ),
  );
}
