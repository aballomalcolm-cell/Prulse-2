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
import '../widgets/retro.dart';

/// L'intérieur d'une bulle : les messages et la zone pour écrire.
class BubbleChatScreen extends StatefulWidget {
  const BubbleChatScreen({
    super.key,
    required this.bubbleId,
    required this.mesh,
    required this.store,
  });

  final String bubbleId;
  final NearbyService mesh;
  final PostStore store;

  @override
  State<BubbleChatScreen> createState() => _BubbleChatScreenState();
}

class _BubbleChatScreenState extends State<BubbleChatScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send(Post bubble, AppSettings settings) {
    final String text = _controller.text.trim();
    if (text.isEmpty) {
      return;
    }
    final int now = widget.store.now;
    widget.mesh.publish(
      Post(
        id: Post.newId(),
        kind: PostKind.bubbleMsg,
        text: text,
        author: settings.name,
        authorId: settings.deviceId,
        createdAt: now,
        expiresAt: bubble.expiresAt,
        parentId: bubble.id,
        ttl: 2,
      ),
    );
    _controller.clear();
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

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final AppSettings settings = SettingsScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[widget.store, widget.mesh]),
      builder: (BuildContext context, Widget? _) {
        final Post? bubble = widget.store.byId(widget.bubbleId);
        final int now = widget.store.now;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: PColors.paper,
            foregroundColor: PColors.ink,
            elevation: 0,
            title: Text(
              bubble?.text ?? l.t('bu.title'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          body: bubble == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l.t('bu.gone'),
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                )
              : _body(l, settings, bubble, now),
        );
      },
    );
  }

  Widget _body(L l, AppSettings settings, Post bubble, int now) {
    final List<Post> messages =
        widget.store.children(bubble.id, PostKind.bubbleMsg);
    return SafeArea(
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              '${l.f('bu.left', <String, String>{'t': leftText(bubble.expiresAt - now)})} · ${l.t('bu.public')}',
              style: TextStyle(fontSize: 12, color: PColors.muted),
            ),
          ),
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Text(
                      l.t('bu.empty'),
                      style: TextStyle(fontSize: 14, color: PColors.muted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    itemCount: messages.length,
                    separatorBuilder: (BuildContext _, int __) =>
                        const SizedBox(height: 10),
                    itemBuilder: (BuildContext _, int i) {
                      final Post m = messages[i];
                      final bool mine = m.authorId == settings.deviceId;
                      return GestureDetector(
                        onLongPress: () => _confirmDelete(m, settings),
                        child: Align(
                        alignment:
                            mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78,
                          ),
                          child: RetroBox(
                            color: mine ? PColors.sun : PColors.card,
                            shadow: 3,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  mine ? l.t('you') : m.author,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  m.text,
                                  style: const TextStyle(fontSize: 15, height: 1.35),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  mine
                                      ? '${agoText(l, m.createdAt, now)} · ${deliveryLabel(l, widget.mesh, m.id)}'
                                      : agoText(l, m.createdAt, now),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: PColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: RetroBox(
                    shadow: 3,
                    radius: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: TextField(
                      controller: _controller,
                      maxLength: 280,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (String _) => setState(() {}),
                      onSubmitted: (String _) => _send(bubble, settings),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        counterText: '',
                        hintText: l.t('bu.write'),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                RetroButton(
                  label: l.t('bu.send'),
                  onTap: _controller.text.trim().isEmpty
                      ? null
                      : () => _send(bubble, settings),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
