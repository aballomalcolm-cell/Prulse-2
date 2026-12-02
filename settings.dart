import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Les réglages de la personne : prénom, invisible, relais, hors ligne, langue.
class AppSettings extends ChangeNotifier {
  late SharedPreferences _prefs;

  String name = '';
  bool invisible = false;
  bool relay = true;
  bool offlineMode = true;
  bool relayPoint = false;
  String lang = 'fr';

  /// Thème choisi : retro, cyber, nature, chromatic, light, dark, system ou custom.
  String themeId = 'retro';

  /// Couleur d'accent du thème personnalisé (valeur ARGB) et fond sombre ou non.
  int customAccent = 0xFFF26B2E;
  bool customDark = false;

  /// Identifiant de CE téléphone, fabriqué une fois, pour reconnaître mes messages.
  String deviceId = '';

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    name = _prefs.getString('name') ?? '';
    invisible = _prefs.getBool('invisible') ?? false;
    relay = _prefs.getBool('relay') ?? true;
    offlineMode = _prefs.getBool('offlineMode') ?? true;
    relayPoint = _prefs.getBool('relayPoint') ?? false;
    themeId = _prefs.getString('themeId') ?? 'retro';
    customAccent = _prefs.getInt('customAccent') ?? 0xFFF26B2E;
    customDark = _prefs.getBool('customDark') ?? false;
    final String systemLang = ui.PlatformDispatcher.instance.locale.languageCode;
    lang = _prefs.getString('lang') ?? (systemLang == 'en' ? 'en' : 'fr');
    deviceId = _prefs.getString('deviceId') ?? '';
    if (deviceId.isEmpty) {
      deviceId = _makeId();
      await _prefs.setString('deviceId', deviceId);
    }
  }

  static String _makeId() {
    final Random random = Random.secure();
    const String chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List<String>.generate(
      8,
      (int _) => chars[random.nextInt(chars.length)],
    ).join();
  }

  Future<void> setName(String value) async {
    String clean = value.replaceAll('|', '').trim();
    if (clean.length > 20) {
      clean = clean.substring(0, 20);
    }
    name = clean;
    await _prefs.setString('name', name);
    notifyListeners();
  }

  Future<void> setInvisible(bool value) async {
    invisible = value;
    await _prefs.setBool('invisible', value);
    notifyListeners();
  }

  Future<void> setRelay(bool value) async {
    relay = value;
    await _prefs.setBool('relay', value);
    notifyListeners();
  }

  Future<void> setTheme(String value) async {
    themeId = value;
    await _prefs.setString('themeId', value);
    notifyListeners();
  }

  Future<void> setCustomAccent(int value) async {
    customAccent = value;
    themeId = 'custom';
    await _prefs.setInt('customAccent', value);
    await _prefs.setString('themeId', 'custom');
    notifyListeners();
  }

  Future<void> setCustomDark(bool value) async {
    customDark = value;
    themeId = 'custom';
    await _prefs.setBool('customDark', value);
    await _prefs.setString('themeId', 'custom');
    notifyListeners();
  }

  Future<void> setRelayPoint(bool value) async {
    relayPoint = value;
    await _prefs.setBool('relayPoint', value);
    notifyListeners();
  }

  Future<void> setOfflineMode(bool value) async {
    offlineMode = value;
    await _prefs.setBool('offlineMode', value);
    notifyListeners();
  }

  Future<void> setLang(String value) async {
    lang = value == 'en' ? 'en' : 'fr';
    await _prefs.setString('lang', lang);
    notifyListeners();
  }
}

/// Met les réglages à la disposition de tous les écrans. Quand la langue change,
/// tous les écrans qui l'utilisent se redessinent.
class SettingsScope extends InheritedNotifier<AppSettings> {
  const SettingsScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  static AppSettings of(BuildContext context) {
    final SettingsScope? scope =
        context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'SettingsScope manquant au-dessus de ce widget');
    return scope!.notifier!;
  }
}
