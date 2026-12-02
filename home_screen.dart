import 'package:flutter/material.dart';

import '../message_actions.dart';
import '../models.dart';
import '../nearby_service.dart';
import '../post_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/delete_sheet.dart';
import '../widgets/delivery.dart';
import '../widgets/format.dart';
import '../widgets/poll_card.dart';
import '../widgets/retro.dart';

/// La page d'accueil : tout ce qui se passe autour de toi dans un seul fil.
/// Sans pub, sans algorithme, sans compte, et ça marche sans Internet.
/// Chaque carte montre le chemin parcouru et quand elle disparaît.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.mesh,
    required this.store,
    required this.onGoTab,
    required this.onOpenDm,
  });

  final NearbyService mesh;
  final PostStore store;
  final void Function(int tab) onGoTab;
  final void Function(String peerId, String peerName) onOpenDm;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _drumLifetime = 6 * 3600 * 1000; // 6 h

  final TextEditingController _controller = TextEditingController();
  String _filter = 'all';
  bool _nearFirst = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _drum(AppSettings settings) {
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
        ttl: 3,
      ),
    );
    _controller.clear();
    FocusScope.of(context).unfocus();
    setState(() {});
  }

  Future<void> _confirmDelete(Post post, AppSettings settings) async {
    final DeleteChoice? choice = await askDelete(
      context,
      canDeleteForAll: post.authorId == settings.deviceId,
    );
    if (choice == null) {
      return;
    }
    performDelete(
      store: widget.store,
      mesh: widget.mesh,
      settings: settings,
      post: post,
      choice: choice,
    );
  }

  void _vote(Post poll, int option, AppSettings settings) {
    final int now = widget.store.now;
    widget.mesh.publish(
      Post(
        id: Post.newId(),
        kind: PostKind.vote,
        text: '$option',
        author: settings.name,
        authorId: settings.deviceId,
        createdAt: now,
        expiresAt: poll.expiresAt,
        parentId: poll.id,
        ttl: 3,
      ),
    );
  }

  List<Post> _feed() {
    final List<Post> all = <Post>[
      ...widget.store.ofKind(PostKind.drum),
      ...widget.store.ofKind(PostKind.wall),
      ...widget.store.ofKind(PostKind.ask),
      ...widget.store.ofKind(PostKind.poll),
    ];
    final List<Post> shown = all.where((Post p) {
      switch (_filter) {
        case 'drum':
          return p.kind == PostKind.drum;
        case 'notice':
          return p.kind == PostKind.wall;
        case 'ask':
          return p.kind == PostKind.ask;
        case 'poll':
          return p.kind == PostKind.poll;
        default:
          return true;
      }
    }).toList();
    shown.sort((Post a, Post b) {
      if (_nearFirst && a.hops != b.hops) {
        return a.hops.compareTo(b.hops);
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return shown;
  }

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final AppSettings settings = SettingsScope.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[widget.store, widget.mesh]),
        builder: (BuildContext context, Widget? _) {
          final int now = widget.store.now;
          final List<Person> people = widget.mesh.people;
          final List<Post> feed = _feed();
          final bool canSend = _controller.text.trim().isNotEmpty;
          final bool problem = widget.mesh.state != ServiceState.running ||
              widget.mesh.warningCode != null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: <Widget>[
              Text(
                l.f('ho.hello', <String, String>{'name': settings.name}),
                style: kTitle,
              ),
              const SizedBox(height: 2),
              Text(
                l.f('ho.status', <String, String>{
                  'a': '${people.length}',
                  'b': '${widget.mesh.connectedCount}',
                }),
                style: TextStyle(fontSize: 14, color: PColors.muted),
              ),
              const SizedBox(height: 14),
              if (problem) ...<Widget>[
                InkWell(
                  onTap: () => widget.onGoTab(1),
                  child: RetroBox(
                    color: PColors.sun,
                    child: Text(
                      l.t('ho.warn'),
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              RetroBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TextField(
                      controller: _controller,
                      maxLength: 280,
                      minLines: 2,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (String _) => setState(() {}),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        counterText: '',
                        hintText: l.t('ho.hint'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: RetroButton(
                        label: l.t('ho.drum'),
                        onTap: canSend ? () => _drum(settings) : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l.t('ho.also'),
                      style: TextStyle(fontSize: 12, color: PColors.muted),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        RetroChip(
                          label: l.t('wa.type.notice'),
                          selected: false,
                          onTap: () => widget.onGoTab(3),
                        ),
                        RetroChip(
                          label: l.t('ex.tag.ask'),
                          selected: false,
                          onTap: () => widget.onGoTab(3),
                        ),
                        RetroChip(
                          label: l.t('wa.poll.new'),
                          selected: false,
                          onTap: () => widget.onGoTab(3),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l.t('ho.around'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              if (people.isEmpty)
                Text(
                  l.t('ch.none.around'),
                  style: TextStyle(fontSize: 14, color: PColors.muted),
                )
              else
                SizedBox(
                  height: 84,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: people.length,
                    separatorBuilder: (BuildContext _, int __) =>
                        const SizedBox(width: 12),
                    itemBuilder: (BuildContext _, int i) {
                      final Person p = people[i];
                      final bool linked =
                          widget.mesh.linkQualityOfDevice(p.deviceId) != 'none';
                      return InkWell(
                        onTap: () => widget.onOpenDm(p.deviceId, p.name),
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 68,
                          child: Column(
                            children: <Widget>[
                              _Avatar(name: p.name, size: 52, online: linked),
                              const SizedBox(height: 4),
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 18),
              Text(
                l.t('ho.feed'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final MapEntry<String, String> f
                      in <MapEntry<String, String>>[
                    MapEntry<String, String>('all', l.t('wa.all')),
                    MapEntry<String, String>('drum', l.t('dr.title')),
                    MapEntry<String, String>('notice', l.t('wa.type.notice')),
                    MapEntry<String, String>('ask', l.t('ex.tag.ask')),
                    MapEntry<String, String>('poll', l.t('wa.poll')),
                  ])
                    RetroChip(
                      label: f.value,
                      selected: _filter == f.key,
                      onTap: () => setState(() => _filter = f.key),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  RetroChip(
                    label: l.t('ho.recent'),
                    selected: !_nearFirst,
                    onTap: () => setState(() => _nearFirst = false),
                  ),
                  RetroChip(
                    label: l.t('ho.near'),
                    selected: _nearFirst,
                    onTap: () => setState(() => _nearFirst = true),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (feed.isEmpty)
                RetroBox(
                  child: Text(
                    l.t('ho.empty'),
                    style: const TextStyle(fontSize: 15, height: 1.45),
                  ),
                ),
              for (final Post p in feed) ...<Widget>[
                GestureDetector(
                  onLongPress: () => _confirmDelete(p, settings),
                  child: p.kind == PostKind.poll
                  ? PollCard(
                    poll: p,
                    now: now,
                    counts: widget.store.pollCounts(p),
                    myVote: widget.store.myVote(settings.deviceId, p.id),
                    mine: p.authorId == settings.deviceId,
                    onVote: (int option) => _vote(p, option, settings),
                    statusLabel: p.authorId == settings.deviceId
                        ? deliveryLabel(l, widget.mesh, p.id)
                        : null,
                  )
                  : _FeedCard(
                    post: p,
                    now: now,
                    mine: p.authorId == settings.deviceId,
                    status: p.authorId == settings.deviceId
                        ? deliveryLabel(l, widget.mesh, p.id)
                        : null,
                    onWrite: () => widget.onOpenDm(p.authorId, p.author),
                  ),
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

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.size, this.online = false});

  final String name;
  final double size;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final String initial =
        name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
    return Stack(
      children: <Widget>[
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: PColors.sun,
            shape: BoxShape.circle,
            border: Border.all(color: PColors.ink, width: 2.5),
          ),
          child: Text(
            initial,
            style: TextStyle(fontSize: size * 0.42, fontWeight: FontWeight.w900),
          ),
        ),
        if (online)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: PColors.leaf,
                shape: BoxShape.circle,
                border: Border.all(color: PColors.card, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

/// Une carte du fil : Tambour, annonce ou demande.
class _FeedCard extends StatelessWidget {
  const _FeedCard({
    required this.post,
    required this.now,
    required this.mine,
    required this.onWrite,
    this.status,
  });

  final Post post;
  final int now;
  final bool mine;
  final String? status;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final String tag;
    final Color tagColor;
    switch (post.kind) {
      case PostKind.drum:
        tag = l.t('dr.title');
        tagColor = PColors.sun;
        break;
      case PostKind.ask:
        tag = l.t('ex.tag.ask');
        tagColor = PColors.sunset;
        break;
      default:
        tag = l.t('wa.type.notice');
        tagColor = PColors.leaf;
    }
    final String route = mine
        ? (status ?? '')
        : (post.hops == 0
            ? l.t('dr.direct')
            : l.f('dr.relayed', <String, String>{'n': '${post.hops}'}));
    final String left = l.f('ho.left', <String, String>{
      't': leftText(post.expiresAt - now),
    });
    return RetroBox(
      color: mine ? PColors.sun : PColors.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              _Avatar(name: post.author, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      mine ? l.t('you') : post.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      agoText(l, post.createdAt, now),
                      style: TextStyle(fontSize: 12, color: PColors.muted),
                    ),
                  ],
                ),
              ),
              RetroTag(label: tag, color: tagColor),
            ],
          ),
          const SizedBox(height: 10),
          Text(post.text, style: const TextStyle(fontSize: 16, height: 1.4)),
          const SizedBox(height: 10),
          Text(
            route.isEmpty ? left : '$route · $left',
            style: TextStyle(fontSize: 12, color: PColors.muted),
          ),
          if (!mine) ...<Widget>[
            const SizedBox(height: 4),
            InkWell(
              onTap: onWrite,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l.t('dm.write'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
