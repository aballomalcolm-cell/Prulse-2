import 'package:flutter/material.dart';

import 'settings.dart';
import 'theme.dart';

/// Applique le thème choisi dans les réglages et, quand il change, redessine
/// toute l'appli (sans perdre l'écran en cours ni la liaison de proximité).
class ThemeScope extends StatefulWidget {
  const ThemeScope({super.key, required this.settings, required this.builder});

  final AppSettings settings;
  final WidgetBuilder builder;

  @override
  State<ThemeScope> createState() => _ThemeScopeState();
}

class _ThemeScopeState extends State<ThemeScope> with WidgetsBindingObserver {
  String _signature = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.settings.addListener(_onChange);
    _apply();
  }

  @override
  void dispose() {
    widget.settings.removeListener(_onChange);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    _onChange();
  }

  /// Calcule le thème et le range. Renvoie true s'il a changé.
  bool _apply() {
    final Brightness system =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final AppSettings s = widget.settings;
    final String signature =
        '${s.themeId}|${s.customAccent}|${s.customDark}|${system.name}';
    if (signature == _signature) {
      return false;
    }
    _signature = signature;
    PTheme.current = PTheme.resolve(
      id: s.themeId,
      system: system,
      customAccent: s.customAccent,
      customDark: s.customDark,
    );
    PTheme.stamp++;
    return true;
  }

  void _onChange() {
    if (!_apply() || !mounted) {
      return;
    }
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted) {
        _rebuildAll();
      }
    });
  }

  /// Force chaque élément à se redessiner avec les nouvelles couleurs.
  void _rebuildAll() {
    void visit(Element element) {
      element.markNeedsBuild();
      element.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
