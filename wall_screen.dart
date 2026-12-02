import 'package:flutter/material.dart';

import '../message_actions.dart';
import '../models.dart';
import '../nearby_service.dart';
import '../post_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/compose_sheet.dart';
import '../widgets/delete_sheet.dart';
import '../widgets/delivery.dart';
import '../widgets/format.dart';
import '../widgets/poll_card.dart';
import '../widgets/retro.dart';

/// Le Mur local : annonces utiles du quartier + "Je cherche" (demandes d'achat
/// auxquelles les vendeurs proches peuvent répondre).
class WallScreen extends StatefulWidget {
  const WallScreen({
    super.key,
    required this.mesh,
    required this.store,
    required this.onOpenDm,
  });

  final NearbyService mesh;
  final PostStore store;
  final void Function(String peerId, String peerName) onOpenDm;

  @override
  State<WallScreen> createState() => _WallScreenState();
}

class _WallScreenState extends State<WallScreen> {
  static const int _noticeLifetime = 48 * 3600 * 1000; // 2 jours
  static const int _saleLifetime = 72 * 3600 * 1000; // vitrine : 3 jours
  static const int _askLifetime = 24 * 3600 * 1000; // 1 jour
  static const int _pollLifetime = 24 * 3600 * 1000; // 1 jour

  /// all, help, lost, service, ask
  String _filter = 'all';

  Color _tagColor(Post p) {
    if (p.kind == PostKind.ask) {
      return PColors.sunset;
    }
    switch (p.category) {
      case 'help':
        return PColors.sun;
      case 'lost':
        return PColors.leaf;
      default:
        return PColors.card;
    }
  }

  String _tagLabel(L l, Post p) {
    if (p.kind == PostKind.ask) {
      return l.t('wa.ask');
    }
    switch (p.category) {
      case 'help':
        return l.t('wa.help');
      case 'lost':
        return l.t('wa.lost');
      case 'service':
        return l.t('wa.service');
      case 'sale':
        return l.t('wa.sale');
      default:
        return l.t('wa.type.notice');
    }
  }

  List<Post> _items() {
    final PostStore store = widget.store;
    if (_filter == 'ask') {
      return store.ofKind(PostKind.ask);
    }
    if (_filter == 'poll') {
      return store.ofKind(PostKind.poll);
    }
    if (_filter == 'all') {
      final List<Post> all = <Post>[
        ...store.ofKind(PostKind.wall),
        ...store.ofKind(PostKind.ask),
        ...store.ofKind(PostKind.poll),
      ]..sort((Post a, Post b) => b.createdAt.compareTo(a.createdAt));
      return all;
    }
    return store.ofKind(PostKind.wall, category: _filter);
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

  Future<void> _composePoll(AppSettings settings) async {
    final List<String>? result = await showDialog<List<String>>(
      context: context,
      builder: (BuildContext _) => const _PollDialog(),
    );
    if (result == null || result.length < 3) {
      return;
    }
    final int now = widget.store.now;
    widget.mesh.publish(
      Post(
        id: Post.newId(),
        kind: PostKind.poll,
        text: Poll.encode(result.first, result.sublist(1)),
        author: settings.name,
        authorId: settings.deviceId,
        createdAt: now,
        expiresAt: now + _pollLifetime,
        ttl: 3,
      ),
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

  Future<void> _compose(AppSettings settings) async {
    final L l = L.of(context);
    final ComposeResult? result = await showComposeSheet(
      context,
      title: l.t('wa.new.title'),
      buttonLabel: l.t('wa.publish'),
      maxLength: 280,
      hintFor: (Map<String, String> c) =>
          l.t(c['type'] == 'ask' ? 'wa.field.ask' : 'wa.field.notice'),
      groups: <OptionGroup>[
        OptionGroup(
          id: 'type',
          label: l.t('wa.type'),
          initial: 'notice',
          options: <MapEntry<String, String>>[
            MapEntry<String, String>('notice', l.t('wa.type.notice')),
            MapEntry<String, String>('ask', l.t('wa.ask')),
          ],
        ),
        OptionGroup(
          id: 'cat',
          label: l.t('wa.cat'),
          initial: 'help',
          onlyWhenGroup: 'type',
          onlyWhenValue: 'notice',
          options: <MapEntry<String, String>>[
            MapEntry<String, String>('help', l.t('wa.help')),
            MapEntry<String, String>('lost', l.t('wa.lost')),
            MapEntry<String, String>('service', l.t('wa.service')),
            MapEntry<String, String>('sale', l.t('wa.sale')),
          ],
        ),
      ],
    );
    if (result == null) {
      return;
    }
    final bool isAsk = result.choices['type'] == 'ask';
    final int now = widget.store.now;
    widget.mesh.publish(
      Post(
        id: Post.newId(),
        kind: isAsk ? PostKind.ask : PostKind.wall,
        text: result.text,
        author: settings.name,
        authorId: settings.deviceId,
        createdAt: now,
        expiresAt: now +
            (isAsk
                ? _askLifetime
                : (result.choices['cat'] == 'sale' ? _saleLifetime : _noticeLifetime)),
        category: isAsk ? '' : (result.choices['cat'] ?? 'help'),
        ttl: isAsk ? 3 : 2,
      ),
    );
  }

  Future<void> _reply(Post ask, AppSettings settings) async {
    final L l = L.of(context);
    final ComposeResult? result = await showComposeSheet(
      context,
      title: l.t('wa.offer.title'),
      buttonLabel: l.t('wa.have'),
      maxLength: 200,
      hintFor: (Map<String, String> _) => l.t('wa.offer.hint'),
    );
    if (result == null) {
      return;
    }
    widget.mesh.publish(
      Post(
        id: Post.newId(),
        kind: PostKind.reply,
        text: result.text,
        author: settings.name,
        authorId: settings.deviceId,
        createdAt: widget.store.now,
        expiresAt: ask.expiresAt,
        parentId: ask.id,
        ttl: 3,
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
              listenable: Listenable.merge(<Listenable>[widget.store, widget.mesh]),
              builder: (BuildContext context, Widget? _) {
                final List<Post> items = _items();
                final int now = widget.store.now;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  children: <Widget>[
                    Text(l.t('wa.title'), style: kTitle),
                    const SizedBox(height: 2),
                    Text(
                      l.t('wa.sub'),
                      style: TextStyle(fontSize: 14, color: PColors.muted),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final MapEntry<String, String> f
                            in <MapEntry<String, String>>[
                          MapEntry<String, String>('all', l.t('wa.all')),
                          MapEntry<String, String>('help', l.t('wa.help')),
                          MapEntry<String, String>('lost', l.t('wa.lost')),
                          MapEntry<String, String>('service', l.t('wa.service')),
                          MapEntry<String, String>('sale', l.t('wa.sale')),
                          MapEntry<String, String>('ask', l.t('wa.ask')),
                          MapEntry<String, String>('poll', l.t('wa.poll')),
                        ])
                          RetroChip(
                            label: f.value,
                            selected: _filter == f.key,
                            onTap: () => setState(() => _filter = f.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (items.isEmpty)
                      Text(
                        l.t('wa.none'),
                        style: TextStyle(fontSize: 14, color: PColors.muted),
                      ),
                    for (final Post p in items) ...<Widget>[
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
                              ? _postStatusLabel(l, widget.mesh, p.id)
                              : null,
                        )
                        : _PostCard(
                        post: p,
                        now: now,
                        tagLabel: _tagLabel(l, p),
                        tagColor: _tagColor(p),
                        mine: p.authorId == settings.deviceId,
                        statusLabel: p.authorId == settings.deviceId
                            ? _postStatusLabel(l, widget.mesh, p.id)
                            : null,
                        replies: p.kind == PostKind.ask
                            ? widget.store.children(p.id, PostKind.reply)
                            : const <Post>[],
                        onReply: () => _reply(p, settings),
                        onWriteTo: widget.onOpenDm,
                        myId: settings.deviceId,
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
            child: Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    width: double.infinity,
                    child: RetroButton(
                      label: l.t('wa.publish'),
                      onTap: () => _compose(settings),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    width: double.infinity,
                    child: RetroButton(
                      label: l.t('wa.poll.new'),
                      color: PColors.sun,
                      onTap: () => _composePoll(settings),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _postStatusLabel(L l, NearbyService mesh, String postId) =>
    deliveryLabel(l, mesh, postId);

class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.post,
    required this.now,
    required this.tagLabel,
    required this.tagColor,
    required this.mine,
    this.statusLabel,
    required this.replies,
    required this.onReply,
    required this.onWriteTo,
    required this.myId,
  });

  final Post post;
  final int now;
  final String tagLabel;
  final Color tagColor;
  final bool mine;
  final String? statusLabel;
  final List<Post> replies;
  final VoidCallback onReply;
  final void Function(String peerId, String peerName) onWriteTo;
  final String myId;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final bool isAsk = post.kind == PostKind.ask;
    return RetroBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              RetroTag(label: tagLabel, color: tagColor),
              Text(
                agoText(l, post.createdAt, now),
                style: TextStyle(fontSize: 12, color: PColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            post.text,
            style: const TextStyle(fontSize: 16, height: 1.4, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            mine
                ? (statusLabel == null ? l.t('you') : '${l.t('you')} · $statusLabel')
                : post.author,
            style: TextStyle(fontSize: 13, color: PColors.muted),
          ),
          if (isAsk) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              l.t('wa.offers'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            if (replies.isEmpty)
              Text(
                l.t('wa.offers.none'),
                style: TextStyle(fontSize: 13, color: PColors.muted),
              ),
            for (final Post r in replies) ...<Widget>[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: PColors.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: PColors.ink, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text.rich(
                      TextSpan(
                        children: <InlineSpan>[
                          TextSpan(
                            text: '${r.author} : ',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(text: r.text),
                        ],
                      ),
                      style: const TextStyle(fontSize: 14, height: 1.35),
                    ),
                    if (mine && r.authorId != myId) ...<Widget>[
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () => onWriteTo(r.authorId, r.author),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            l.t('dm.write'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (!mine) ...<Widget>[
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: RetroButton(
                  label: l.t('wa.have'),
                  onTap: onReply,
                  color: PColors.sun,
                ),
              ),
            ],
          ],
          if (!mine) ...<Widget>[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: RetroButton(
                label: l.t('dm.write'),
                onTap: () => onWriteTo(post.authorId, post.author),
                color: PColors.card,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// La fenêtre pour lancer un vote : une question et 2 à 4 choix.
class _PollDialog extends StatefulWidget {
  const _PollDialog();

  @override
  State<_PollDialog> createState() => _PollDialogState();
}

class _PollDialogState extends State<_PollDialog> {
  final TextEditingController _question = TextEditingController();
  final List<TextEditingController> _options =
      List<TextEditingController>.generate(4, (int _) => TextEditingController());

  @override
  void dispose() {
    _question.dispose();
    for (final TextEditingController c in _options) {
      c.dispose();
    }
    super.dispose();
  }

  List<String>? _result() {
    final String question = _question.text.trim();
    final List<String> choices = _options
        .map((TextEditingController c) => c.text.trim())
        .where((String s) => s.isNotEmpty)
        .toList();
    if (question.isEmpty || choices.length < 2) {
      return null;
    }
    return <String>[question, ...choices];
  }

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    return AlertDialog(
      title: Text(
        l.t('wa.poll.new'),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l.t('wa.poll.hint'),
              style: TextStyle(fontSize: 13, color: PColors.muted),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _question,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l.t('wa.poll.q'),
                counterText: '',
              ),
            ),
            for (int i = 0; i < _options.length; i++)
              TextField(
                controller: _options[i],
                maxLength: 30,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l.f('wa.poll.opt', <String, String>{'n': '${i + 1}'}),
                  counterText: '',
                ),
              ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.t('common.cancel')),
        ),
        TextButton(
          onPressed: () {
            final List<String>? result = _result();
            if (result != null) {
              Navigator.of(context).pop(result);
            }
          },
          child: Text(l.t('wa.poll.go')),
        ),
      ],
    );
  }
}
