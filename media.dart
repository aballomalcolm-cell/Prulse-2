import 'strings.dart';

/// Une photo ou une vidéo jointe à un message privé. Le message contient
/// seulement `[media:photo:IDENTIFIANT:TAILLE]` ; le fichier voyage à part.
class MediaRef {
  const MediaRef(this.kind, this.id, this.size);

  /// 'photo' ou 'video'.
  final String kind;
  final String id;
  final int size;

  static final RegExp _pattern =
      RegExp(r'^\[media:(photo|video):([a-z0-9]{6,20}):(\d{1,9})\]$');

  static MediaRef? parse(String text) {
    final RegExpMatch? m = _pattern.firstMatch(text.trim());
    if (m == null) {
      return null;
    }
    return MediaRef(m.group(1)!, m.group(2)!, int.parse(m.group(3)!));
  }

  String encode() => '[media:$kind:$id:$size]';

  bool get isVideo => kind == 'video';
}

/// Texte d'aperçu d'un message privé (Photo / Vidéo si c'est un média).
String dmPreview(L l, String text) {
  final MediaRef? ref = MediaRef.parse(text);
  if (ref == null) {
    return text;
  }
  return l.t(ref.isVideo ? 'md.video' : 'md.photo');
}

/// « 3,2 Mo » / « 480 Ko ».
String sizeText(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} Mo';
  }
  return '${(bytes / 1024).round()} Ko';
}
