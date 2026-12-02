import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../dm_reads.dart';
import '../media.dart';
import '../media_store.dart';
import '../message_actions.dart';
import '../models.dart';
import '../nearby_service.dart';
import '../post_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/delete_sheet.dart';
import '../widgets/format.dart';
import '../widgets/media_bubble.dart';
import '../widgets/retro.dart';

/// Discussion privée entre moi et une autre personne.
/// Le message ne part que vers son téléphone, n'est jamais relayé et
/// disparaît après 24 h. S'il est hors de portée, il attend puis part tout seul.
class DmScreen extends StatefulWidget {
  const DmScreen({
    super.key,
    required this.peerId,
    required this.peerName,
    required this.mesh,
    required this.store,
    required this.reads,
    required this.media,
  });

  final DmReads reads;
  final MediaStore media;
  final String peerId;
  final String peerName;
  final NearbyService mesh;
  final PostStore store;

  @override
  State<DmScreen> createState() => _DmScreenState();
}

class _DmScreenState extends State<DmScreen> {
  static const int _lifetime = 24 * 3600 * 1000; // 24 h

  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _delete(Post post, AppSettings settings) async {
    final DeleteChoice? choice = await askDelete(
      context,
      canDeleteForAll: post.authorId == settings.deviceId,
      privateChat: true,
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

  Future<void> _chooseAttachment(AppSettings settings) async {
    final L l = L.of(context);
    final String? choice = await showModalBottomSheet<String>(
      context: context,
      builder: (BuildContext sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l.t('md.pick.photo')),
              onTap: () => Navigator.of(sheetContext).pop('gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l.t('md.take.photo')),
              onTap: () => Navigator.of(sheetContext).pop('camera'),
            ),
            ListTile(
              leading: const Icon(Icons.videocam_outlined),
              title: Text(l.t('md.pick.video')),
              onTap: () => Navigator.of(sheetContext).pop('video'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) {
      return;
    }
    await _sendMedia(settings, choice);
  }

  Future<void> _sendMedia(AppSettings settings, String choice) async {
    final L l = L.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final ImagePicker picker = ImagePicker();
      final bool isVideo = choice == 'video';
      final XFile? picked = isVideo
          ? await picker.pickVideo(source: ImageSource.gallery)
          : await picker.pickImage(
              source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
              maxWidth: 1280,
              maxHeight: 1280,
              imageQuality: 70,
            );
      if (picked == null) {
        return;
      }
      final int length = await picked.length();
      if (length > MediaStore.maxBytes) {
        messenger.showSnackBar(SnackBar(content: Text(l.t('md.toobig'))));
        return;
      }
      final Uint8List bytes = await picked.readAsBytes();
      final String mediaId = Post.newId();
      await widget.media.fileFor(mediaId).writeAsBytes(bytes, flush: true);
      final int now = widget.store.now;
      final MediaRef ref = MediaRef(isVideo ? 'video' : 'photo', mediaId, bytes.length);
      widget.mesh.publish(
        Post(
          id: Post.newId(),
          kind: PostKind.dm,
          text: ref.encode(),
          author: settings.name,
          authorId: settings.deviceId,
          createdAt: now,
          expiresAt: now + _lifetime,
          toId: widget.peerId,
          ttl: 0,
        ),
      );
      widget.mesh.sendMedia(
        peerId: widget.peerId,
        mediaId: mediaId,
        kind: ref.kind,
        bytes: bytes,
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('${l.t('md.error')} ($e)')));
    }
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
        kind: PostKind.dm,
        text: text,
        author: settings.name,
        authorId: settings.deviceId,
        createdAt: now,
        expiresAt: now + _lifetime,
        toId: widget.peerId,
        ttl: 0,
      ),
    );
    _controller.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final AppSettings settings = SettingsScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(
          <Listenable>[widget.store, widget.mesh, widget.media]),
      builder: (BuildContext context, Widget? _) {
        final String name = widget.mesh.nameOfDevice(widget.peerId) ??
            (widget.peerName.isEmpty ? l.t('dm.unknown') : widget.peerName);
        final bool linked = widget.mesh.isDeviceLinked(widget.peerId);
        final int now = widget.store.now;
        final List<Post> messages =
            widget.store.dmWith(settings.deviceId, widget.peerId);
        // La discussion est ouverte : les messages reçus sont lus.
        final int latest =
            widget.reads.latestIncoming(widget.store, settings.deviceId, widget.peerId);
        if (latest > widget.reads.seenUntil(widget.peerId)) {
          WidgetsBinding.instance.addPostFrameCallback((Duration _) {
            widget.reads.markSeen(widget.peerId, latest);
          });
        }
        return Scaffold(
          appBar: AppBar(
            backgroundColor: PColors.paper,
            foregroundColor: PColors.ink,
            elevation: 0,
            title: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l.f(linked ? 'dm.linked' : 'dm.away',
                            <String, String>{'name': name}),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: linked ? PColors.ink : PColors.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l.t('dm.private'),
                        style: TextStyle(
                          fontSize: 12,
                          color: PColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: messages.isEmpty
                      ? Center(
                          child: Text(
                            l.t('dm.empty'),
                            style: TextStyle(
                              fontSize: 14,
                              color: PColors.muted,
                            ),
                          ),
                        )
                      : ListView.separated(
                          reverse: true,
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                          itemCount: messages.length,
                          separatorBuilder: (BuildContext _, int __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (BuildContext _, int i) {
                            final Post m = messages[messages.length - 1 - i];
                            return GestureDetector(
                              onLongPress: () => _delete(m, settings),
                              child: _Bubble(
                                post: m,
                                mine: m.authorId == settings.deviceId,
                                now: now,
                                media: widget.media,
                                delivered:
                                    widget.mesh.deliveredToCount(m.id) > 0,
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: <Widget>[
                      IconButton(
                        icon: const Icon(Icons.attach_file),
                        onPressed: () => _chooseAttachment(settings),
                      ),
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
                            onSubmitted: (String _) => _send(settings),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              counterText: '',
                              hintText: l.f('dm.hint',
                                  <String, String>{'name': name}),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      RetroButton(
                        label: l.t('bu.send'),
                        onTap: _controller.text.trim().isEmpty
                            ? null
                            : () => _send(settings),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.post,
    required this.mine,
    required this.now,
    required this.delivered,
    required this.media,
  });

  final MediaStore media;
  final Post post;
  final bool mine;
  final int now;
  final bool delivered;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final String time = agoText(l, post.createdAt, now);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: RetroBox(
          color: mine ? PColors.sun : PColors.card,
          shadow: 3,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (MediaRef.parse(post.text) != null)
                MediaBubble(ref: MediaRef.parse(post.text)!, media: media)
              else
                Text(
                  post.text,
                  style: const TextStyle(fontSize: 15, height: 1.35),
                ),
              const SizedBox(height: 4),
              Text(
                mine
                    ? '$time · ${l.t(delivered ? 'dm.delivered' : 'dm.waiting')}'
                    : time,
                style: TextStyle(fontSize: 11, color: PColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
