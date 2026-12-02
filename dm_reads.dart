import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'post_store.dart';

/// Retient jusqu'où chaque discussion privée a été lue (pour le badge « non lus »).
/// On garde la date du dernier message reçu qu'on a vu, écrite par l'autre
/// téléphone : ça marche même si les horloges des deux téléphones diffèrent.
class DmReads extends ChangeNotifier {
  static const String _key = 'dmReads';

  final Map<String, int> _seen = <String, int>{};
  SharedPreferences? _prefs;

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final String? raw = _prefs?.getString(_key);
      if (raw == null) {
        return;
      }
      final Object? data = jsonDecode(raw);
      if (data is Map) {
        data.forEach((Object? k, Object? v) {
          if (k is String && v is int) {
            _seen[k] = v;
          }
        });
      }
    } catch (_) {}
  }

  int seenUntil(String peerId) => _seen[peerId] ?? 0;

  void markSeen(String peerId, int upTo) {
    if (upTo <= seenUntil(peerId)) {
      return;
    }
    _seen[peerId] = upTo;
    try {
      _prefs?.setString(_key, jsonEncode(_seen));
    } catch (_) {}
    notifyListeners();
  }

  /// La date du dernier message reçu de cette personne.
  int latestIncoming(PostStore store, String myId, String peerId) {
    int latest = 0;
    for (final Post p in store.dmWith(myId, peerId)) {
      if (p.authorId == peerId) {
        latest = math.max(latest, p.createdAt);
      }
    }
    return latest;
  }

  int unreadFor(PostStore store, String myId, String peerId) {
    final int since = seenUntil(peerId);
    return store
        .dmWith(myId, peerId)
        .where((Post p) => p.authorId == peerId && p.createdAt > since)
        .length;
  }

  int totalUnread(PostStore store, String myId) {
    int total = 0;
    for (final DmThread t in store.dmThreads(myId)) {
      total += unreadFor(store, myId, t.peerId);
    }
    return total;
  }
}
