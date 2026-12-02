import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../nearby_service.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/name_dialog.dart';
import 'about_screen.dart';
import '../widgets/retro.dart';

/// Moi : prénom, mode hors ligne, mode invisible, relais, langue, et ce qu'il faut savoir.
class MeScreen extends StatelessWidget {
  const MeScreen({super.key, this.mesh});

  final NearbyService? mesh;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final AppSettings settings = SettingsScope.of(context);
    final String initial =
        settings.name.isEmpty ? '?' : settings.name.substring(0, 1).toUpperCase();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: <Widget>[
          Text(l.t('me.title'), style: kTitle),
          const SizedBox(height: 16),
          RetroBox(
            child: Row(
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: PColors.sun,
                    shape: BoxShape.circle,
                    border: Border.all(color: PColors.ink, width: 3),
                  ),
                  child: Text(
                    initial,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l.t('me.name'),
                        style: TextStyle(fontSize: 12, color: PColors.muted),
                      ),
                      Text(
                        settings.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
                RetroButton(
                  label: l.t('me.edit'),
                  color: PColors.card,
                  onTap: () async {
                    final String? value = await askName(
                      context,
                      initial: settings.name,
                      allowCancel: true,
                    );
                    if (value != null && value.isNotEmpty) {
                      await settings.setName(value);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SwitchCard(
            title: l.t('me.offline'),
            text: l.t('me.offline.text'),
            value: settings.offlineMode,
            onChanged: settings.setOfflineMode,
          ),
          if (!settings.offlineMode && mesh != null) ...<Widget>[
            const SizedBox(height: 10),
            ListenableBuilder(
              listenable: mesh!,
              builder: (BuildContext context, Widget? _) {
                final String statusLabel = mesh!.checkingInternet
                    ? l.t('me.net.checking')
                    : (mesh!.hasInternet ? l.t('me.net.online') : l.t('me.net.none'));
                return RetroBox(
                  color: PColors.card,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          statusLabel,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton(
                        onPressed: mesh!.checkingInternet
                            ? null
                            : () => mesh!.refreshInternetStatus(),
                        child: Text(l.t('me.net.check')),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 16),
          _SwitchCard(
            title: l.t('me.invisible'),
            text: l.t('me.invisible.text'),
            value: settings.invisible,
            onChanged: settings.setInvisible,
          ),
          const SizedBox(height: 16),
          _SwitchCard(
            title: l.t('me.relay'),
            text: l.t('me.relay.text'),
            value: settings.relay,
            onChanged: settings.setRelay,
          ),
          const SizedBox(height: 16),
          _SwitchCard(
            title: l.t('me.relaypoint'),
            text: l.t('me.relaypoint.text'),
            value: settings.relayPoint,
            onChanged: settings.setRelayPoint,
          ),
          const SizedBox(height: 16),
          RetroBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l.t('me.lang'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    RetroChip(
                      label: 'Français',
                      selected: settings.lang == 'fr',
                      onTap: () => settings.setLang('fr'),
                    ),
                    RetroChip(
                      label: 'English',
                      selected: settings.lang == 'en',
                      onTap: () => settings.setLang('en'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          RetroBox(
            color: PColors.sun,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l.t('me.know'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                for (final String key in <String>[
                  'me.know.1',
                  'me.know.2',
                  'me.know.3',
                  'me.know.4',
                  'me.know.5',
                  'me.know.6',
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${l.t(key)}',
                      style: const TextStyle(fontSize: 14, height: 1.4),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _ThemePicker(settings: settings),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: RetroButton(
              label: l.t('ab.button'),
              color: PColors.card,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (BuildContext _) => const AboutScreen(),
                ),
              ),
            ),
          ),
          if (mesh != null) ...<Widget>[
            const SizedBox(height: 16),
            RetroButton(
              label: 'Diagnostic',
              onTap: () => _showDiagnostic(context),
            ),
          ],
        ],
      ),
    );
  }

  void _showDiagnostic(BuildContext context) {
    final NearbyService service = mesh!;
    final List<String> lines = <String>[
      ...service.linkReport,
      ...service.debugLog.reversed,
    ];
    final String text = lines.isEmpty ? '(vide)' : lines.join('\n');
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(
          'Diagnostic · ${service.connectedCount} relié(s) · '
          '${service.queuedCount} en file',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
        ),
        content: SingleChildScrollView(
          child: SelectableText(
            text,
            style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Copié')),
              );
            },
            child: const Text('Copier'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _showLinkTest(context);
            },
            child: const Text('Tester la liaison'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showLinkTest(BuildContext context) {
    final Future<List<String>> test = mesh!.runLinkTest();
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text(
          'Test de liaison',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
        ),
        content: FutureBuilder<List<String>>(
          future: test,
          builder: (BuildContext _, AsyncSnapshot<List<String>> snapshot) {
            if (!snapshot.hasData) {
              return const Row(
                children: <Widget>[
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  SizedBox(width: 14),
                  Expanded(child: Text('Test en cours…')),
                ],
              );
            }
            return SingleChildScrollView(
              child: SelectableText(
                snapshot.data!.join('\n\n'),
                style: const TextStyle(fontSize: 14, height: 1.4),
              ),
            );
          },
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _SwitchCard extends StatelessWidget {
  const _SwitchCard({
    required this.title,
    required this.text,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return RetroBox(
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: PColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            label: title,
            child: Switch(
              value: value,
              onChanged: onChanged,
              thumbColor: WidgetStatePropertyAll<Color>(PColors.ink),
              trackColor: WidgetStateProperty.resolveWith<Color>(
                (Set<WidgetState> states) => states.contains(WidgetState.selected)
                    ? PColors.sun
                    : PColors.paper,
              ),
              trackOutlineColor: WidgetStatePropertyAll<Color>(PColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Le choix du thème : huit vignettes, et pour « Personnalisé » une couleur d'accent.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker({required this.settings});

  final AppSettings settings;

  static const List<int> _accents = <int>[
    0xFFF26B2E,
    0xFFF7A823,
    0xFFE5486B,
    0xFF8E5BE0,
    0xFF2F6FED,
    0xFF1E9E8A,
    0xFF7FA859,
    0xFF6B7280,
  ];

  String _name(L l, String id) {
    switch (id) {
      case 'retro':
        return l.t('th.retro');
      case 'cyber':
        return l.t('th.cyber');
      case 'nature':
        return l.t('th.nature');
      case 'chromatic':
        return l.t('th.chromatic');
      case 'light':
        return l.t('th.light');
      case 'dark':
        return l.t('th.dark');
      case 'system':
        return l.t('th.system');
      default:
        return l.t('th.custom');
    }
  }

  /// Les trois bandes de couleur de la vignette.
  List<Color> _preview(String id) {
    switch (id) {
      case 'system':
        return <Color>[PTheme.light.paper, PTheme.light.sunset, PTheme.dark.paper];
      case 'custom':
        final PTheme c =
            PTheme.custom(Color(settings.customAccent), settings.customDark);
        return <Color>[c.paper, c.sunset, c.navBg];
      default:
        final PTheme t = PTheme.resolve(id: id, system: Brightness.light);
        return <Color>[t.paper, t.sunset, t.navBg];
    }
  }

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    return RetroBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l.t('th.title'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            l.t('th.text'),
            style: TextStyle(fontSize: 14, height: 1.4, color: PColors.muted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 12,
            children: <Widget>[
              for (final String id in PTheme.ids)
                _tile(l, id, settings.themeId == id),
            ],
          ),
          if (settings.themeId == 'custom') ...<Widget>[
            const SizedBox(height: 14),
            Text(
              l.t('th.accent'),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                for (final int accent in _accents)
                  Semantics(
                    button: true,
                    label: l.t('th.accent'),
                    child: InkWell(
                      onTap: () => settings.setCustomAccent(accent),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Color(accent),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: PColors.ink,
                            width: settings.customAccent == accent ? 3 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l.t('th.dark.bg'),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ),
                Switch(
                  value: settings.customDark,
                  onChanged: settings.setCustomDark,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _tile(L l, String id, bool selected) {
    final List<Color> colors = _preview(id);
    return Semantics(
      button: true,
      selected: selected,
      label: _name(l, id),
      child: InkWell(
        onTap: () => settings.setTheme(id),
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 76,
          child: Column(
            children: <Widget>[
              Container(
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? PColors.sunset : PColors.line,
                    width: selected ? 3 : 1.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Row(
                    children: <Widget>[
                      for (final Color c in colors)
                        Expanded(child: ColoredBox(color: c, child: const SizedBox.expand())),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _name(l, id),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
