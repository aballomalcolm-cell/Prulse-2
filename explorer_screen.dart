import 'package:flutter/material.dart';

import '../models.dart';
import '../media.dart';
import '../nearby_service.dart';
import '../post_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/baobab.dart';
import '../widgets/format.dart';
import '../widgets/radar.dart';
import '../widgets/retro.dart';

class ExplorerScreen extends StatelessWidget {
  const ExplorerScreen({
    super.key,
    required this.mesh,
    required this.store,
    required this.onRetry,
    required this.onGoTab,
    required this.onOpenDm,
    required this.onOpenBubbles,
  });

  final NearbyService mesh;
  final PostStore store;
  final VoidCallback onRetry;
  final void Function(int tab) onGoTab;
  final void Function(String peerId, String peerName) onOpenDm;
  final VoidCallback onOpenBubbles;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final AppSettings settings = SettingsScope.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[mesh, store]),
        builder: (BuildContext context, Widget? _) {
          final List<Person> people = mesh.people;
          final int now = store.now;
          final List<Post> bubbles = store.ofKind(PostKind.bubble);
          final List<Post> asks = store.ofKind(PostKind.ask);
          final List<DmThread> threads = store.dmThreads(settings.deviceId);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: <Widget>[
              _Header(
                invisible: settings.invisible,
                onToggle: () => settings.setInvisible(!settings.invisible),
              ),
              const SizedBox(height: 14),
              Text(l.t('ex.title'), style: kTitle),
              const SizedBox(height: 2),
              Text(
                _subtitle(l, mesh.state, people.length),
                style: TextStyle(fontSize: 14, color: PColors.muted),
              ),
              const SizedBox(height: 14),
              ..._banners(l, settings),
              RadarView(ids: people.map((Person p) => p.endpointId).toList()),
              const SizedBox(height: 8),
              Text(
                l.t('ex.radar.note'),
                style: TextStyle(fontSize: 12, color: PColors.muted),
              ),
              const SizedBox(height: 16),
              if (people.isEmpty && mesh.state == ServiceState.running)
                RetroBox(
                  child: Text(
                    l.t('ex.empty'),
                    style: const TextStyle(fontSize: 15, height: 1.4),
                  ),
                ),
              for (final Person p in people) ...<Widget>[
                _PersonCard(
                  person: p,
                  linked: mesh.linkQualityOfDevice(p.deviceId) != 'none',
                  weak: mesh.linkQualityOfDevice(p.deviceId) == 'weak',
                  onTap: () => onOpenDm(p.deviceId, p.name),
                ),
                const SizedBox(height: 12),
              ],
              if (threads.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  l.t('dm.threads'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                for (final DmThread t in threads.take(5)) ...<Widget>[
                  _ActivityRow(
                    tag: l.t('dm.tag'),
                    tagColor: PColors.sunset,
                    title: t.peerName.isNotEmpty
                        ? t.peerName
                        : (mesh.nameOfDevice(t.peerId) ?? l.t('dm.unknown')),
                    subtitle: t.last.authorId == settings.deviceId
                        ? l.f('dm.youprefix', <String, String>{'text': dmPreview(l, t.last.text)})
                        : dmPreview(l, t.last.text),
                    onTap: () => onOpenDm(t.peerId, t.peerName),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
              const SizedBox(height: 8),
              Text(
                l.t('ex.activity'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              if (bubbles.isEmpty && asks.isEmpty)
                Text(
                  l.t('ex.activity.none'),
                  style: TextStyle(fontSize: 14, color: PColors.muted),
                ),
              for (final Post b in bubbles.take(2)) ...<Widget>[
                _ActivityRow(
                  tag: l.t('ex.tag.bubble'),
                  tagColor: PColors.leaf,
                  title: b.text,
                  subtitle: l.f('bu.left', <String, String>{
                    't': leftText(b.expiresAt - now),
                  }),
                  onTap: onOpenBubbles,
                ),
                const SizedBox(height: 10),
              ],
              for (final Post a in asks.take(2)) ...<Widget>[
                _ActivityRow(
                  tag: l.t('ex.tag.ask'),
                  tagColor: PColors.sun,
                  title: a.text,
                  subtitle: '${a.author} · ${agoText(l, a.createdAt, now)}',
                  onTap: () => onGoTab(3),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }

  String _subtitle(L l, ServiceState state, int count) {
    switch (state) {
      case ServiceState.starting:
        return l.t('ex.sub.starting');
      case ServiceState.running:
        if (count == 0) {
          return l.t('ex.sub.none');
        }
        return count == 1
            ? l.t('ex.sub.one')
            : l.f('ex.sub.many', <String, String>{'n': '$count'});
      case ServiceState.needsPermission:
        return l.t('ex.sub.perm');
      case ServiceState.error:
        return l.t('ex.sub.error');
      case ServiceState.stopped:
        return l.t('ex.sub.stopped');
    }
  }

  List<Widget> _banners(L l, AppSettings settings) {
    final List<Widget> out = <Widget>[];
    if (mesh.warningCode == 'location_off') {
      out.add(
        RetroBox(
          color: PColors.sun,
          child: Text(
            l.t('ex.gps.off'),
            style: const TextStyle(
              fontSize: 15,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
      out.add(const SizedBox(height: 16));
    }
    if (mesh.state == ServiceState.needsPermission) {
      out.add(
        RetroBox(
          color: PColors.sun,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l.t('ex.perm.text'),
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              RetroButton(
                label: l.t('ex.perm.button'),
                onTap: onRetry,
                color: PColors.card,
              ),
            ],
          ),
        ),
      );
      out.add(const SizedBox(height: 16));
    } else if (mesh.state == ServiceState.error) {
      out.add(
        RetroBox(
          color: PColors.sun,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l.t(mesh.errorCode == 'permission' ? 'err.permission' : 'err.start'),
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              RetroButton(
                label: l.t('ex.retry'),
                onTap: onRetry,
                color: PColors.card,
              ),
            ],
          ),
        ),
      );
      out.add(const SizedBox(height: 16));
    }
    if (settings.invisible) {
      out.add(
        RetroBox(
          color: PColors.card,
          child: Text(
            l.t('ex.invisible.note'),
            style: const TextStyle(fontSize: 14, height: 1.4),
          ),
        ),
      );
      out.add(const SizedBox(height: 16));
    }
    return out;
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.invisible, required this.onToggle});

  final bool invisible;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    return Row(
      children: <Widget>[
        const BaobabIcon(size: 40),
        const SizedBox(width: 10),
        const Text(
          'Prulse',
          style: TextStyle(
            fontSize: 30,
            height: 1,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
          ),
        ),
        const Spacer(),
        Semantics(
          button: true,
          label: l.t(invisible ? 'ex.sem.invisible' : 'ex.sem.visible'),
          child: InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(22),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: invisible ? PColors.ink : PColors.leaf,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: PColors.ink, width: 3),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: PColors.ink,
                    offset: Offset(3, 3),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: invisible ? PColors.paper : PColors.sun,
                      shape: BoxShape.circle,
                      border: Border.all(color: PColors.ink, width: 2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l.t(invisible ? 'ex.invisible' : 'ex.visible'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: PColors.paper,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.person,
    required this.linked,
    required this.weak,
    required this.onTap,
  });

  final Person person;
  final bool linked;
  final bool weak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final String initial =
        person.name.isEmpty ? '?' : person.name.substring(0, 1).toUpperCase();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: RetroBox(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: PColors.sunset,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: PColors.ink, width: 3),
            ),
            child: Text(
              initial,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  person.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                Text(
                  l.t(weak ? 'ex.weak' : (linked ? 'ex.linked' : 'ex.inrange')),
                  style: TextStyle(fontSize: 13, color: PColors.muted),
                ),
              ],
            ),
          ),
          Icon(Icons.chat_bubble_outline, color: PColors.ink),
        ],
      ),
    ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.tag,
    required this.tagColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String tag;
  final Color tagColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: RetroBox(
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  RetroTag(label: tag, color: tagColor),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 13, color: PColors.muted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: PColors.ink),
          ],
        ),
      ),
    );
  }
}
