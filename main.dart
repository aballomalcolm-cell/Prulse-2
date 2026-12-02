import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'settings.dart';
import 'theme_scope.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppSettings settings = AppSettings();
  await settings.load();
  runApp(PrulseApp(settings: settings));
}

class PrulseApp extends StatelessWidget {
  const PrulseApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      settings: settings,
      builder: (BuildContext context) => SettingsScope(
        settings: settings,
        child: MaterialApp(
          title: 'Prulse',
          debugShowCheckedModeBanner: false,
          theme: prulseTheme(),
          home: HomeShell(settings: settings),
        ),
      ),
    );
  }
}
