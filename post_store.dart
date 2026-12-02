import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Une discussion privée avec une personne (le dernier message sert d'aperçu).
class DmThread {
  const DmThread({
    required this.peerId,
    required this.peerName,
    required this.last,
  });

  final String peerId;

  /// Prénom connu par ses messages reçus ('' si on n'a fait qu'écrire).
  final String peerName;
  final Post last;
}

/// La boîte où le téléphone garde les messages (sur le téléphone, rien ailleurs).
/// Les messages expirés sont retirés tout seuls.
class PostStore extends ChangeNotifier {
  PostStore({int Function()? clock}) : _clock = clock ?? _systemNow;

  static int _systemNow() => DateTime.now().millisecondsSinceEpoch;

  static const String _key = 'posts_v1';
  /// Nombre maximum de messages gardés (plus grand pour un point relais).
  int maxPosts = 300;

  static const String _hiddenKey = 'hidden_v1';

  /// Appelé quand un message disparaît de ce téléphone (pour effacer ses fichiers).
  void Function(Post post)? onRemoved;

  /// Messages que j'ai supprimés chez moi (id -> expiration) : s'ils reviennent
  /// par un relais, on les ignore.
  final Map<String, int> _hidden = <String, int>{};

  final int Function() _clock;
  final Map<String, Post> _byId = <String, Post>{};
  SharedPreferences? _prefs;
  Timer? _saveTimer;
  bool _disposed = false;

  int get now => _clock();

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    try {
      final String? hiddenRaw = _prefs!.getString(_hiddenKey);
      if (hiddenRaw != null) {
        final Object? hidden = jsonDecode(hiddenRaw);
        if (hidden is Map) {
          hidden.forEach((Object? k, Object? v) {
            if (k is String && v is int && v > now) {
              _hidden[k] = v;
            }
          });
        }
      }
    } catch (_) {}
    final String? raw = _prefs!.getString(_key);
    if (raw == null) {
      return;
    }
    try {
      final Object? data = jsonDecode(raw);
      if (data is List) {
        for (final Object? item in data) {
          final Post? post = Post.tryParse(item, now: now);
          if (post != null) {
            _byId[post.id] = post;
          }
        }
      }
    } catch (_) {
      // Fichier abîmé : on repart avec une boîte vide.
    }
    notifyListeners();
  }

  /// Ajoute un message. Renvoie false si on l'avait déjà ou s'il a expiré.
  bool add(Post post) {
    if (post.expiresAt <= now ||
        _byId.containsKey(post.id) ||
        _hidden.containsKey(post.id)) {
      return false;
    }
    if (post.kind == PostKind.del) {
      // Seul l'auteur d'un message peut le supprimer chez les autres.
      final Post? target = _byId[post.parentId];
      if (target != null && target.authorId == post.authorId) {
        _byId.remove(target.id);
        onRemoved?.call(target);
      }
    } else if (_byId.values.any((Post p) =>
        p.kind == PostKind.del &&
        p.parentId == post.id &&
        p.authorId == post.authorId)) {
      return false; // sa suppression est arrivée avant lui
    }
    // Un téléphone = un vote par sondage (le premier compte).
    if (post.kind == PostKind.vote &&
        _byId.values.any((Post p) =>
            p.kind == PostKind.vote &&
            p.authorId == post.authorId &&
            p.parentId == post.parentId)) {
      return false;
    }
    _byId[post.id] = post;
    _trim();
    _scheduleSave();
    notifyListeners();
    return true;
  }

  /// Supprime un message chez moi seulement (et l'ignore s'il revient par un relais).
  void removeLocally(Post post) {
    _hidden[post.id] = post.expiresAt;
    final Post? removed = _byId.remove(post.id);
    if (removed != null) {
      onRemoved?.call(removed);
    }
    final int t = now;
    _hidden.removeWhere((String _, int expires) => expires <= t);
    try {
      _prefs?.setString(_hiddenKey, jsonEncode(_hidden));
    } catch (_) {}
    _scheduleSave();
    notifyListeners();
  }

  /// Retire les messages expirés.
  void purge() {
    final int t = now;
    final int before = _byId.length;
    _byId.removeWhere((String _, Post p) => p.expiresAt <= t);
    if (_byId.length != before) {
      _scheduleSave();
      notifyListeners();
    }
  }

  void _trim() {
    final int t = now;
    _byId.removeWhere((String _, Post p) => p.expiresAt <= t);
    if (_byId.length <= maxPosts) {
      return;
    }
    final List<Post> sorted = _byId.values.toList()
      ..sort((Post a, Post b) => a.createdAt.compareTo(b.createdAt));
    int extra = _byId.length - maxPosts;
    for (final Post p in sorted) {
      if (extra <= 0) {
        break;
      }
      _byId.remove(p.id);
      extra--;
    }
  }

  /// Les messages d'une sorte, du plus récent au plus ancien.
  List<Post> ofKind(PostKind kind, {String category = ''}) {
    final int t = now;
    final List<Post> out = _byId.values
        .where((Post p) =>
            p.kind == kind &&
            p.expiresAt > t &&
            (category.isEmpty || p.category == category))
        .toList()
      ..sort((Post a, Post b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  /// Les réponses / messages d'un parent, du plus ancien au plus récent.
  List<Post> children(String parentId, PostKind kind) {
    final int t = now;
    final List<Post> out = _byId.values
        .where((Post p) =>
            p.kind == kind && p.parentId == parentId && p.expiresAt > t)
        .toList()
      ..sort((Post a, Post b) => a.createdAt.compareTo(b.createdAt));
    return out;
  }

  /// Les messages privés entre moi et une personne, du plus ancien au plus récent.
  List<Post> dmWith(String myId, String peerId) {
    final int t = now;
    final List<Post> out = _byId.values
        .where((Post p) =>
            p.kind == PostKind.dm &&
            p.expiresAt > t &&
            ((p.authorId == myId && p.toId == peerId) ||
                (p.authorId == peerId && p.toId == myId)))
        .toList()
      ..sort((Post a, Post b) => a.createdAt.compareTo(b.createdAt));
    return out;
  }

  /// Mes discussions privées, la plus récente en premier.
  List<DmThread> dmThreads(String myId) {
    final int t = now;
    final Map<String, Post> lastByPeer = <String, Post>{};
    final Map<String, String> names = <String, String>{};
    for (final Post p in _byId.values) {
      if (p.kind != PostKind.dm || p.expiresAt <= t) {
        continue;
      }
      String peer = '';
      if (p.authorId == myId) {
        peer = p.toId;
      } else if (p.toId == myId) {
        peer = p.authorId;
        names[peer] = p.author;
      }
      if (peer.isEmpty) {
        continue;
      }
      final Post? known = lastByPeer[peer];
      if (known == null || p.createdAt > known.createdAt) {
        lastByPeer[peer] = p;
      }
    }
    final List<DmThread> out = lastByPeer.entries
        .map((MapEntry<String, Post> e) => DmThread(
              peerId: e.key,
              peerName: names[e.key] ?? '',
              last: e.value,
            ))
        .toList()
      ..sort((DmThread a, DmThread b) =>
          b.last.createdAt.compareTo(a.last.createdAt));
    return out;
  }

  /// Nombre de votes par choix pour un sondage.
  List<int> pollCounts(Post poll) {
    final Poll? data = Poll.parse(poll.text);
    if (data == null) {
      return <int>[];
    }
    final List<int> counts = List<int>.filled(data.options.length, 0);
    for (final Post p in _byId.values) {
      if (p.kind != PostKind.vote || p.parentId != poll.id) {
        continue;
      }
      final int? index = int.tryParse(p.text);
      if (index != null && index >= 0 && index < counts.length) {
        counts[index]++;
      }
    }
    return counts;
  }

  /// Le choix que j'ai fait dans un sondage (null si je n'ai pas encore voté).
  int? myVote(String myId, String pollId) {
    for (final Post p in _byId.values) {
      if (p.kind == PostKind.vote && p.authorId == myId && p.parentId == pollId) {
        return int.tryParse(p.text);
      }
    }
    return null;
  }

  Post? byId(String id) {
    final Post? post = _byId[id];
    if (post == null || post.expiresAt <= now) {
      return null;
    }
    return post;
  }

  /// Les plus récents (pour les envoyer à un nouveau voisin).
  List<Post> recent(int limit) {
    final int t = now;
    final List<Post> all = _byId.values
        .where((Post p) => p.expiresAt > t)
        .toList()
      ..sort((Post a, Post b) => b.createdAt.compareTo(a.createdAt));
    return all.length <= limit ? all : all.sublist(0, limit);
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 1), _save);
  }

  Future<void> _save() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) {
      return;
    }
    final String raw =
        jsonEncode(_byId.values.map((Post p) => p.toJson()).toList());
    await prefs.setString(_key, raw);
  }

  @override
  void notifyListeners() {
    if (_disposed) {
      return;
    }
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _saveTimer?.cancel();
    _save();
    super.dispose();
  }
}
