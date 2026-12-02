import 'dart:io';

import 'package:flutter/foundation.dart';

/// Les fichiers (photos, vidéos) reçus ou envoyés, gardés dans le cache de l'appli
/// et effacés au bout d'environ un jour, comme les messages.
class MediaStore extends ChangeNotifier {
  /// Taille maximale d'un fichier : 15 Mo.
  static const int maxBytes = 15 * 1024 * 1024;

  Directory? _dir;
  final Map<String, double> _progress = <String, double>{};

  Future<void> init() async {
    try {
      final Directory dir =
          Directory('${Directory.systemTemp.path}/prulse_media');
      await dir.create(recursive: true);
      _dir = dir;
      final DateTime limit =
          DateTime.now().subtract(const Duration(hours: 26));
      await for (final FileSystemEntity entity in dir.list()) {
        if (entity is File && entity.lastModifiedSync().isBefore(limit)) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  File fileFor(String id) {
    final String base = _dir?.path ?? Directory.systemTemp.path;
    return File('$base/$id');
  }

  bool has(String id) {
    try {
      return fileFor(id).existsSync();
    } catch (_) {
      return false;
    }
  }

  /// Avancement d'un transfert en cours (0 à 1), ou null s'il n'y en a pas.
  double? progressOf(String id) => _progress[id];

  void setProgress(String id, double value) {
    _progress[id] = value.clamp(0, 1).toDouble();
    notifyListeners();
  }

  void clearProgress(String id) {
    if (_progress.remove(id) != null) {
      notifyListeners();
    }
  }

  Future<void> delete(String id) async {
    _progress.remove(id);
    try {
      await fileFor(id).delete();
    } catch (_) {}
    notifyListeners();
  }
}
