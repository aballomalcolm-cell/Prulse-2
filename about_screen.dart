import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme.dart';
import '../widgets/baobab.dart';
import '../widgets/retro.dart';

/// Description de l'appli : à quoi elle sert, comment l'utiliser, ses limites.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: PColors.paper,
        foregroundColor: PColors.ink,
        elevation: 0,
        title: Text(
          l.t('ab.title'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: <Widget>[
            const Center(child: BaobabIcon(size: 72)),
            const SizedBox(height: 14),
            Text(
              l.t('ab.intro'),
              style: const TextStyle(
                fontSize: 17,
                height: 1.45,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            _section(l, 'ab.how.t', 'ab.how'),
            _section(l, 'ab.tabs.t', 'ab.tabs'),
            _section(l, 'ab.need.t', 'ab.need'),
            _section(l, 'ab.range.t', 'ab.range'),
            _section(l, 'ab.relay.t', 'ab.relay'),
            _section(l, 'ab.media.t', 'ab.media'),
            _section(l, 'ab.share.t', 'ab.share'),
            _section(l, 'ab.priv.t', 'ab.priv'),
            const SizedBox(height: 4),
            Center(
              child: Text(
                'Prulse v15',
                style: TextStyle(fontSize: 12, color: PColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(L l, String titleKey, String bodyKey) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: RetroBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l.t(titleKey),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              l.t(bodyKey),
              style: const TextStyle(fontSize: 15, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
