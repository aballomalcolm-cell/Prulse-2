import 'package:flutter/material.dart';

import '../models.dart';
import '../nearby_service.dart';
import '../post_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/delivery.dart';
import '../widgets/format.dart';
import '../widgets/retro.dart';

class TambourScreen extends StatefulWidget {
  const TambourScreen({super.key, required this.mesh, required this.store});

  final NearbyService mesh;
  final PostStore store;

  @override
  State<TambourScreen> createState() => _TambourScreenState();
}

class _TambourScreenState extends State<TambourScreen> {
  static const int _drumLifetime = 6 * 3600 * 1000; // 6 h

  final TextEditingController _controller = TextEditingController();
  int _relays = 3;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send(AppSettings settings) {
    final String text = _controller.text.trim();
    if (text.isEmpty) {
      return;
    }
    final int now = widget.store.now;
    widget.mesh.publish(
      Post(
        id: Post.newId(),
        kind: PostKind.drum,
        text: text,
        author: settings.name,
        authorId: settings.deviceId,
        createdAt: now,
        expiresAt: now + _drumLifetime,
        ttl: _relays,
      ),
    );
    _controller.clear();
    FocusScope.of(context).unfocus();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final AppSettings settings = SettingsScope.of(context);
    final bool canSend = _controller.text.trim().isNotEmpty;
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[widget.store, widget.mesh]),
        builder: (BuildContext context, Widget? _) {
          final List<Post> drums = widget.store.ofKind(PostKind.drum);
          final int now = widget.store.now;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: <Widget>[
              Text(l.t('dr.title'), style: kTitle),
              const SizedBox(height: 2),
              Text(
                l.t('dr.sub'),
                style: TextStyle(fontSize: 14, color: PColors.muted),
              ),
              const SizedBox(height: 16),
              RetroBox(
                shadow: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l.t('dr.field'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: PColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _controller,
                      maxLength: 140,
                      maxLines: 3,
                      minLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (String _) => setState(() {}),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        counterText: '',
                      ),
                      style: const TextStyle(fontSize: 16, height: 1.4),
                    ),
                    Text(
                      l.f('dr.counter', <String, String>{
                        'n': '${_controller.text.length}',
                      }),
                      style: TextStyle(fontSize: 13, color: PColors.muted),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l.f('dr.relays', <String, String>{'n': '$_relays'}),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: PColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: <Widget>[
                        for (int n = 1; n <= 5; n++)
                          RetroChip(
                            label: '$n',
                            selected: _relays == n,
                            onTap: () => setState(() => _relays = n),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: RetroButton(
                        label: l.t('dr.send'),
                        onTap: canSend ? () => _send(settings) : null,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.mesh.connectedCount == 0) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  l.t('dr.alone'),
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: PColors.muted,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              Text(
                l.t('dr.heard'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              if (drums.isEmpty)
                Text(
                  l.t('dr.none'),
                  style: TextStyle(fontSize: 14, color: PColors.muted),
                ),
              for (final Post d in drums) ...<Widget>[
                _DrumCard(
      post: d,
      now: now,
      mine: d.authorId == settings.deviceId,
      statusLabel: d.authorId == settings.deviceId
          ? deliveryLabel(l, widget.mesh, d.id)
          : null,
    ),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DrumCard extends StatelessWidget {
  const _DrumCard({
    required this.post,
    required this.now,
    required this.mine,
    this.statusLabel,
  });

  final Post post;
  final int now;
  final bool mine;
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final String route = post.hops == 0
        ? l.t('dr.direct')
        : l.f('dr.relayed', <String, String>{'n': '${post.hops}'});
    return RetroBox(
      color: mine ? PColors.sun : PColors.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            mine ? l.t('you') : post.author,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(post.text, style: const TextStyle(fontSize: 15, height: 1.4)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                statusLabel == null ? route : '$route · $statusLabel',
                style: TextStyle(fontSize: 12, color: PColors.muted),
              ),
              Text(
                agoText(l, post.createdAt, now),
                style: TextStyle(fontSize: 12, color: PColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
