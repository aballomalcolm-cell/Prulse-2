import 'dart:io';

import 'package:flutter/material.dart';

import '../media.dart';
import '../media_store.dart';
import '../screens/media_viewer_screen.dart';
import '../strings.dart';
import '../theme.dart';

/// Le contenu d'un message privé qui porte une photo ou une vidéo.
class MediaBubble extends StatelessWidget {
  const MediaBubble({super.key, required this.ref, required this.media});

  final MediaRef ref;
  final MediaStore media;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final double? progress = media.progressOf(ref.id);
    final String percent = progress == null ? '' : '${(progress * 100).round()}';
    if (!media.has(ref.id)) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 3, value: progress),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              progress == null
                  ? l.t('md.waiting')
                  : l.f('md.receiving', <String, String>{'p': percent}),
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      );
    }
    final File file = media.fileFor(ref.id);
    final Widget body;
    if (ref.isVideo) {
      body = InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (BuildContext _) => VideoScreen(file: file),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.play_circle_outline, size: 40),
            const SizedBox(width: 10),
            Text(
              '${l.t('md.video')} · ${sizeText(ref.size)}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      );
    } else {
      body = InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (BuildContext _) => PhotoScreen(file: file),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(
            file,
            width: 220,
            fit: BoxFit.cover,
            cacheWidth: 440,
            errorBuilder: (BuildContext _, Object __, StackTrace? ___) =>
                Text(l.t('md.error')),
          ),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        body,
        if (progress != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l.f('md.sending', <String, String>{'p': percent}),
              style: TextStyle(fontSize: 11, color: PColors.muted),
            ),
          ),
      ],
    );
  }
}
