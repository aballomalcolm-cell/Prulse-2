import 'package:flutter/material.dart';

import '../dm_reads.dart';
import '../media.dart';
import '../nearby_service.dart';
import '../post_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/format.dart';
import '../widgets/retro.dart';
import 'bubbles_screen.dart';

/// L'onglet Discussions : tes chats privés (comme dans WeChat ou WhatsApp)
/// et, à côté, les Bulles publiques qui disparaissent.
class ChatsScreen extends StatelessWidget {
  const ChatsScreen({
    super.key,
    required this.mesh,
    required this.store,
    required this.reads,
    required this.segment,
    required this.onOpenDm,
  });

  final NearbyService mesh;
  final PostStore store;
  final DmReads reads;

  /// 0 = discussions privées, 1 = bulles.
  final ValueNotifier<int> segment;
  final void Function(String peerId, String peerName) onOpenDm;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final AppSettings settings = SettingsScope.of(context);
    return SafeArea(
      child: ValueListenableBuilder<int>(
        valueListenable: segment,
        builder: (BuildContext context, int current, Widget? _) {
          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l.t('ch.title'), style: kTitle),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: <Widget>[
                        RetroChip(
                          label: l.t('ch.private'),
                          selected: current == 0,
                          onTap: () => segment.value = 0,
                        ),
                        RetroChip(
                          label: l.t('ch.bubbles'),
                          selected: current == 1,
                          onTap: () => segment.value = 1,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: current == 0
                    ? _privateList(l, settings)
                    : BubblesScreen(mesh: mesh, store: store),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _privateList(L l, AppSettings settings) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[store, mesh, reads]),
      builder: (BuildContext context, Widget? _) {
        final int now = store.now;
        final List<DmThread> threads = store.dmThreads(settings.deviceId);
        final Set<String> known =
            threads.map((DmThread t) => t.peerId).toSet();
        final List<Person> around = mesh.people
            .where((Person p) => !known.contains(p.deviceId))
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: <Widget>[
            if (threads.isEmpty)
              RetroBox(
                child: Text(
                  l.t('ch.empty'),
                  style: const TextStyle(fontSize: 15, height: 1.4),
                ),
              ),
            for (final DmThread t in threads) ...<Widget>[
              _ThreadRow(
                name: t.peerName.isNotEmpty
                    ? t.peerName
                    : (mesh.nameOfDevice(t.peerId) ?? l.t('dm.unknown')),
                preview: t.last.authorId == settings.deviceId
                    ? l.f('dm.youprefix', <String, String>{'text': dmPreview(l, t.last.text)})
                    : dmPreview(l, t.last.text),
                when: agoText(l, t.last.createdAt, now),
                unread: reads.unreadFor(store, settings.deviceId, t.peerId),
                onTap: () => onOpenDm(t.peerId, t.peerName),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 10),
            Text(
              l.t('ch.around'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            if (around.isEmpty)
              Text(
                l.t('ch.none.around'),
                style: TextStyle(fontSize: 14, color: PColors.muted),
              ),
            for (final Person p in around) ...<Widget>[
              _ThreadRow(
                name: p.name,
                preview: l.t(mesh.linkQualityOfDevice(p.deviceId) == 'none'
                    ? 'ex.inrange'
                    : 'ex.linked'),
                when: '',
                unread: 0,
                onTap: () => onOpenDm(p.deviceId, p.name),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({
    required this.name,
    required this.preview,
    required this.when,
    required this.unread,
    required this.onTap,
  });

  final String name;
  final String preview;
  final String when;
  final int unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: RetroBox(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: PColors.sun,
                shape: BoxShape.circle,
                border: Border.all(color: PColors.ink, width: 2.5),
              ),
              child: Text(
                initial,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: unread > 0 ? PColors.ink : PColors.muted,
                      fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                if (when.isNotEmpty)
                  Text(
                    when,
                    style: TextStyle(fontSize: 11, color: PColors.muted),
                  ),
                if (unread > 0) ...<Widget>[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: PColors.sunset,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: PColors.ink, width: 2),
                    ),
                    child: Text(
                      '$unread',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: readableOn(PColors.sunset),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
