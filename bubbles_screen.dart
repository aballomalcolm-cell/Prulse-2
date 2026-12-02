import 'package:flutter/material.dart';

import '../models.dart';
import '../nearby_service.dart';
import '../post_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/compose_sheet.dart';
import '../widgets/format.dart';
import '../widgets/retro.dart';
import 'bubble_chat_screen.dart';

class BubblesScreen extends StatelessWidget {
  const BubblesScreen({super.key, required this.mesh, required this.store});

  final NearbyService mesh;
  final PostStore store;

  Future<void> _create(BuildContext context, AppSettings settings) async {
    final L l = L.of(context);
    final ComposeResult? result = await showComposeSheet(
      context,
      title: l.t('bu.new.title'),
      buttonLabel: l.t('bu.create'),
      maxLength: 60,
      hintFor: (Map<String, String> _) => l.t('bu.new.field'),
      groups: <OptionGroup>[
        OptionGroup(
          id: 'hours',
          label: l.t('bu.duration'),
          initial: '3',
          options: const <MapEntry<String, String>>[
            MapEntry<String, String>('1', '1 h'),
            MapEntry<String, String>('3', '3 h'),
            MapEntry<String, String>('12', '12 h'),
          ],
        ),
      ],
    );
    if (result == null) {
      return;
    }
    final int hours = int.tryParse(result.choices['hours'] ?? '3') ?? 3;
    final int now = store.now;
    mesh.publish(
      Post(
        id: Post.newId(),
        kind: PostKind.bubble,
        text: result.text,
        author: settings.name,
        authorId: settings.deviceId,
        createdAt: now,
        expiresAt: now + hours * 3600 * 1000,
        ttl: 2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final AppSettings settings = SettingsScope.of(context);
    return SafeArea(
      child: Column(
        children: <Widget>[
          Expanded(
            child: ListenableBuilder(
              listenable: store,
              builder: (BuildContext context, Widget? _) {
                final List<Post> bubbles = store.ofKind(PostKind.bubble);
                final int now = store.now;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  children: <Widget>[
                    Text(l.t('bu.title'), style: kTitle),
                    const SizedBox(height: 2),
                    Text(
                      l.t('bu.sub'),
                      style: TextStyle(fontSize: 14, color: PColors.muted),
                    ),
                    const SizedBox(height: 16),
                    if (bubbles.isEmpty)
                      RetroBox(
                        child: Text(
                          l.t('bu.none'),
                          style: const TextStyle(fontSize: 15, height: 1.4),
                        ),
                      ),
                    for (final Post b in bubbles) ...<Widget>[
                      _BubbleCard(
                        post: b,
                        now: now,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext _) => BubbleChatScreen(
                              bubbleId: b.id,
                              mesh: mesh,
                              store: store,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: SizedBox(
              width: double.infinity,
              child: RetroButton(
                label: l.t('bu.create'),
                onTap: () => _create(context, settings),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BubbleCard extends StatelessWidget {
  const _BubbleCard({required this.post, required this.now, required this.onTap});

  final Post post;
  final int now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final int total = post.expiresAt - post.createdAt;
    final int left = post.expiresAt - now;
    final double fraction = total <= 0 ? 0 : (left / total).clamp(0.0, 1.0).toDouble();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: RetroBox(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              post.text,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              l.f('bu.by', <String, String>{'name': post.author}),
              style: TextStyle(fontSize: 13, color: PColors.muted),
            ),
            const SizedBox(height: 10),
            Text(
              l.f('bu.left', <String, String>{'t': leftText(left)}),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: PColors.sunsetText,
              ),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
                backgroundColor: PColors.paper,
                color: PColors.sunset,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
