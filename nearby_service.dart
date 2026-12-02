import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import 'media_store.dart';
import 'models.dart';
import 'post_store.dart';

/// Une personne trouvée autour de toi.
class Person {
  const Person(this.endpointId, this.name, this.deviceId);

  final String endpointId;
  final String name;
  final String deviceId;
}

enum ServiceState { stopped, starting, running, needsPermission, error }

/// Le réseau de Prulse : trouve les téléphones proches (Google Nearby
/// Connections), se relie à eux et fait passer les messages de proche en proche,
/// sans dépendre d'Internet.
class NearbyService extends ChangeNotifier {
  NearbyService(this._store);

  /// Seuls les téléphones avec cet identifiant se voient entre eux.
  static const String serviceId = 'com.prulse.app';

  final PostStore _store;
  final Nearby _nearby = Nearby();

  final Map<String, Person> _found = <String, Person>{};
  final Set<String> _connected = <String>{};
  final Set<String> _pending = <String>{};
  final Map<String, int> _attempts = <String, int>{};
  final Map<String, List<int>> _arrivals = <String, List<int>>{};
  final Map<String, Timer> _connectTimers = <String, Timer>{};
  final Map<String, Timer> _pendingTimers = <String, Timer>{};

  /// Personnes reliées dont le nom est connu par la demande de connexion.
  final Map<String, Person> _linked = <String, Person>{};

  /// Messages en attente de transmission vers les voisins connectés ou à venir.
  final Map<String, Post> _queuedPosts = <String, Post>{};

  /// Couples "postId::endpointId" déjà envoyés pour éviter les doublons inutiles.
  final Set<String> _sentPairs = <String>{};

  /// Nombre de voisins ayant reçu chacun de nos messages.
  final Map<String, int> _deliveredCount = <String, int>{};

  /// Nombre d'envois déjà tentés par couple "postId::endpointId" (limite les réessais).
  final Map<String, int> _tries = <String, int>{};

  /// Réessai périodique des messages non accusés.
  Timer? _retryTimer;

  /// Surveille la santé de la liaison (ping, liens morts, relance de la radio).
  Timer? _healthTimer;

  /// Dernière fois qu'on a entendu chaque voisin relié (n'importe quel paquet).
  final Map<String, int> _lastHeard = <String, int>{};

  /// Échecs d'envoi consécutifs par voisin (3 de suite = lien considéré coupé).
  final Map<String, int> _sendFails = <String, int>{};

  /// Réponses attendues pendant un « test de liaison ».
  final Map<String, Completer<void>> _echoWaiters = <String, Completer<void>>{};

  /// Avertissement à montrer à l'écran (ex. 'location_off'), ou null.
  String? warningCode;

  /// Vrai quand l'appli est au premier plan. En arrière-plan Android coupe la
  /// localisation et la radio : on ne tente alors ni relance ni reconnexion.
  bool _foreground = true;

  /// Canal vers le service Android au premier plan (voir tool/patch_android.py).
  static const MethodChannel _platform = MethodChannel('prulse/service');
  bool _serviceActive = false;

  // ------------------------------------------------ photos et vidéos (en morceaux)

  /// Branché par l'appli : dossier des fichiers et suivi de progression.
  MediaStore? media;

  static const int _chunkBytes = 20000;
  static const Set<String> _mediaTypes = <String>{'mo', 'moa', 'mc', 'ma'};
  static final RegExp _mediaIdPattern = RegExp(r'^[a-z0-9]{6,20}$');
  final Map<String, _OutMedia> _outMedia = <String, _OutMedia>{};
  final Map<String, _InMedia> _inMedia = <String, _InMedia>{};
  final Map<String, List<int>> _mediaArrivals = <String, List<int>>{};
  Timer? _mediaTimer;

  /// Mode « point relais » : garde plus de messages et les donne à tous ceux qui passent.
  bool relayPoint = false;

  /// Liens en cours de vérification (une sonde à la fois par voisin).
  final Set<String> _probing = <String>{};

  int _lastRadioRefresh = 0;
  int _lastRecoverTry = 0;
  bool _refreshing = false;
  final math.Random _random = math.Random();

  /// Petit journal de diagnostic (80 dernières lignes), visible dans l'écran Moi.
  final List<String> _log = <String>[];
  List<String> get debugLog => List<String>.unmodifiable(_log);

  void _logLine(String message) {
    final String time = DateTime.now().toIso8601String().substring(11, 19);
    _log.add('$time $message');
    if (_log.length > 80) {
      _log.removeAt(0);
    }
    debugPrint('[prulse] $time $message');
  }

  ServiceState state = ServiceState.stopped;

  /// 'permission' ou 'start' quand state == error (le texte est traduit à l'écran).
  String? errorCode;

  /// État d'accès Internet (vérifié uniquement si offlineMode est désactivé).
  bool hasInternet = false;
  bool checkingInternet = false;

  String _name = '';
  String _deviceId = '';
  bool _invisible = false;
  bool _relay = true;
  bool _offlineMode = true;
  bool _advertising = false;
  bool _disposed = false;

  List<Person> get people => List<Person>.unmodifiable(_found.values);
  int get connectedCount => _connected.length;
  int get queuedCount => _queuedPosts.length;
  bool get offlineMode => _offlineMode;
  bool isConnected(String endpointId) => _connected.contains(endpointId);

  int deliveredToCount(String postId) => _deliveredCount[postId] ?? 0;

  bool isQueued(String postId) => _queuedPosts.containsKey(postId);

  /// Statut lisible d'un message : 'sent' (transmis à au moins 1 voisin),
  /// 'queued' (en file hors ligne, en attente d'un voisin) ou 'local'.
  String deliveryStatus(String postId) {
    final int count = deliveredToCount(postId);
    if (count > 0) {
      return 'sent';
    }
    if (_queuedPosts.containsKey(postId)) {
      return 'queued';
    }
    return 'local';
  }

  String get _advertisedName => '$_name|$_deviceId';

  // --------------------------------------------------- internet vs hors ligne

  Future<void> refreshInternetStatus() async {
    if (_offlineMode) {
      hasInternet = false;
      checkingInternet = false;
      notifyListeners();
      return;
    }
    if (checkingInternet) {
      return;
    }
    checkingInternet = true;
    notifyListeners();
    bool reachable = false;
    try {
      final List<InternetAddress> result =
          await InternetAddress.lookup('example.com').timeout(
        const Duration(seconds: 4),
      );
      reachable = result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      reachable = false;
    }
    if (_disposed) {
      return;
    }
    hasInternet = reachable;
    checkingInternet = false;
    notifyListeners();
  }

  void setOfflineMode(bool value) {
    _offlineMode = value;
    if (_offlineMode) {
      hasInternet = false;
      checkingInternet = false;
    } else {
      unawaited(refreshInternetStatus());
    }
    _flushQueue();
    notifyListeners();
  }

  // ---------------------------------------------------------------- démarrage

  Future<bool> _askPermissions() async {
    final Map<Permission, PermissionStatus> result = await <Permission>[
      Permission.location,
      Permission.bluetoothScan,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.nearbyWifiDevices,
    ].request();
    result.forEach((Permission p, PermissionStatus st) {
      _logLine('permission ${p.toString().split('.').last} = ${st.name}');
    });
    return result[Permission.location]?.isGranted ?? false;
  }

  Future<void> start({
    required String name,
    required String deviceId,
    required bool invisible,
    required bool relay,
    bool offlineMode = true,
  }) async {
    if (state == ServiceState.starting || state == ServiceState.running) {
      return;
    }
    _name = name;
    _deviceId = deviceId;
    _invisible = invisible;
    _relay = relay;
    _offlineMode = offlineMode;
    state = ServiceState.starting;
    errorCode = null;
    _startHealthTimer();
    notifyListeners();

    if (!_offlineMode) {
      unawaited(refreshInternetStatus());
    } else {
      hasInternet = false;
    }

    final bool allowed = await _askPermissions();
    await _checkLocationService();
    if (!allowed) {
      state = ServiceState.needsPermission;
      notifyListeners();
      return;
    }

    try {
      final bool discovering = await _nearby.startDiscovery(
        _advertisedName,
        Strategy.P2P_CLUSTER,
        onEndpointFound: _onFound,
        onEndpointLost: _onLost,
        serviceId: serviceId,
      );
      if (!discovering) {
        throw StateError('discovery_failed');
      }
      if (!_invisible) {
        await _startAdvertising();
      }
      state = ServiceState.running;
      _logLine('service démarré (invisible=$_invisible, relais=$_relay)');
      _rehydrateQueue();
      _startRetryTimer();
      _flushQueue();
      unawaited(_startForegroundService());
    } catch (e) {
      _logLine('erreur au démarrage : $e');
      errorCode = _isPermissionError(e) ? 'permission' : 'start';
      state = ServiceState.error;
      await _stopEverything(clearQueue: false);
    }
    notifyListeners();
  }

  Future<void> _startAdvertising() async {
    if (_advertising) {
      return;
    }
    final bool ok = await _nearby.startAdvertising(
      _advertisedName,
      Strategy.P2P_CLUSTER,
      onConnectionInitiated: _onInitiated,
      onConnectionResult: _onResult,
      onDisconnected: _onDisconnected,
      serviceId: serviceId,
    );
    _advertising = ok;
    if (!ok) {
      throw StateError('advertising_failed');
    }
  }

  Future<void> stop() async {
    _healthTimer?.cancel();
    _healthTimer = null;
    await _stopEverything(clearQueue: false);
    state = ServiceState.stopped;
    notifyListeners();
  }

  Future<void> restart({
    required String name,
    required String deviceId,
    required bool invisible,
    required bool relay,
    bool offlineMode = true,
  }) async {
    await stop();
    await start(
      name: name,
      deviceId: deviceId,
      invisible: invisible,
      relay: relay,
      offlineMode: offlineMode,
    );
  }

  Future<void> _stopEverything({bool clearQueue = false}) async {
    unawaited(_stopForegroundService());
    _retryTimer?.cancel();
    _retryTimer = null;
    _mediaTimer?.cancel();
    _mediaTimer = null;
    for (final Timer t in _connectTimers.values) {
      t.cancel();
    }
    for (final Timer t in _pendingTimers.values) {
      t.cancel();
    }
    _connectTimers.clear();
    _pendingTimers.clear();
    try {
      await _nearby.stopDiscovery();
    } catch (_) {}
    try {
      await _nearby.stopAdvertising();
    } catch (_) {}
    try {
      await _nearby.stopAllEndpoints();
    } catch (_) {}
    _advertising = false;
    _found.clear();
    _linked.clear();
    _connected.clear();
    _pending.clear();
    _attempts.clear();
    _lastHeard.clear();
    _sendFails.clear();
    if (clearQueue) {
      _queuedPosts.clear();
      _sentPairs.clear();
      _tries.clear();
    }
  }

  // ------------------------------------------------------ invisible et relais

  Future<void> setInvisible(bool value) async {
    _invisible = value;
    if (state == ServiceState.running) {
      try {
        if (value) {
          await _nearby.stopAdvertising();
          _advertising = false;
          for (final Timer t in _connectTimers.values) {
            t.cancel();
          }
          _connectTimers.clear();
          await _nearby.stopAllEndpoints();
          _connected.clear();
          _pending.clear();
        } else {
          await _startAdvertising();
          for (final String id in _found.keys.toList()) {
            _scheduleConnect(id, after: const Duration(milliseconds: 200));
          }
        }
      } catch (_) {
        errorCode = 'start';
      }
    }
    notifyListeners();
  }

  void setRelay(bool value) {
    _relay = value;
    _flushQueue();
    notifyListeners();
  }

  // ------------------------------------------------------------ découverte

  Person _parse(String endpointId, String raw) {
    final int cut = raw.lastIndexOf('|');
    if (cut <= 0 || cut == raw.length - 1) {
      return Person(endpointId, raw, endpointId);
    }
    return Person(endpointId, raw.substring(0, cut), raw.substring(cut + 1));
  }

  Person? _personFor(String endpointId) => _found[endpointId] ?? _linked[endpointId];

  /// Le téléphone relié correspondant à cet identifiant d'appareil (ou null).
  String? endpointForDevice(String deviceId) {
    for (final String id in _connected) {
      if (_personFor(id)?.deviceId == deviceId) {
        return id;
      }
    }
    return null;
  }

  bool isDeviceLinked(String deviceId) => endpointForDevice(deviceId) != null;

  /// Le prénom d'une personne vue autour de toi (ou null).
  String? nameOfDevice(String deviceId) {
    for (final Person p in <Person>[..._found.values, ..._linked.values]) {
      if (p.deviceId == deviceId) {
        return p.name;
      }
    }
    return null;
  }

  void _onFound(String id, String userName, String foundServiceId) {
    final Person person = _parse(id, userName);
    if (person.deviceId == _deviceId) {
      return;
    }
    _found[id] = person;
    _attempts[id] = 0;
    notifyListeners();
    _scheduleConnect(id);
  }

  void _onLost(String? id) {
    if (id == null) {
      return;
    }
    _connectTimers.remove(id)?.cancel();
    if (!_connected.contains(id)) {
      _found.remove(id);
      _pending.remove(id);
      _pendingTimers.remove(id)?.cancel();
    }
    notifyListeners();
  }

  // ------------------------------------------------------------- connexion

  void _scheduleConnect(String id, {Duration? after}) {
    if (_invisible) {
      return;
    }
    final Person? person = _found[id];
    if (person == null) {
      return;
    }
    _connectTimers[id]?.cancel();
    final bool iGoFirst = _deviceId.compareTo(person.deviceId) < 0;
    final Duration delay = after ??
        (iGoFirst
            ? const Duration(milliseconds: 150)
            : const Duration(seconds: 4));
    _connectTimers[id] = Timer(delay, () => _connect(id));
  }

  Future<void> _connect(String id) async {
    _connectTimers.remove(id);
    if (!_foreground) {
      return; // repris au retour au premier plan
    }
    if (_disposed ||
        _invisible ||
        _connected.contains(id) ||
        _pending.contains(id) ||
        !_found.containsKey(id)) {
      return;
    }
    _attempts[id] = (_attempts[id] ?? 0) + 1;
    _pending.add(id);
    _pendingTimers[id]?.cancel();
    _pendingTimers[id] = Timer(const Duration(seconds: 20), () {
      if (_pending.remove(id)) {
        _scheduleConnect(id, after: _backoff(id));
      }
    });
    try {
      await _nearby.requestConnection(
        _advertisedName,
        id,
        onConnectionInitiated: _onInitiated,
        onConnectionResult: _onResult,
        onDisconnected: _onDisconnected,
      );
    } catch (e) {
      _logLine('requestConnection $id : $e');
      _pending.remove(id);
      _pendingTimers.remove(id)?.cancel();
      final String message = e.toString();
      if (message.contains('8003') || message.contains('ALREADY')) {
        // Nearby se croit déjà relié. Ce lien peut être mort : on le vérifie
        // vraiment avant de s'en servir (sinon on coupe et on se reconnecte).
        if (_connected.add(id)) {
          notifyListeners();
        }
        unawaited(_probeThenSync(id));
        return;
      }
      if (message.contains('8011')) {
        // Voisin inconnu : son identifiant a changé. On l'oublie et on relance
        // la découverte pour le retrouver avec le nouvel identifiant.
        _found.remove(id);
        _attempts.remove(id);
        notifyListeners();
        if (_foreground && _store.now - _lastRadioRefresh > 10000) {
          unawaited(_refreshRadio());
        }
        return;
      }
      _scheduleConnect(id, after: _backoff(id));
    }
  }

  void _onInitiated(String id, dynamic info) {
    if (!_found.containsKey(id)) {
      try {
        final Person person = _parse(id, info.endpointName as String);
        if (person.deviceId != _deviceId) {
          _linked[id] = person;
        }
      } catch (_) {}
    }
    _accept(id);
  }

  Future<void> _accept(String id) async {
    try {
      await _nearby.acceptConnection(
        id,
        onPayLoadRecieved: _onPayload,
        onPayloadTransferUpdate: _onTransfer,
      );
    } catch (_) {
      _scheduleConnect(id, after: const Duration(seconds: 5));
    }
  }

  void _onTransfer(String endpointId, dynamic update) {}

  void _onResult(String id, Status status) {
    _logLine('résultat $id : ${status.name}');
    _pending.remove(id);
    _pendingTimers.remove(id)?.cancel();
    if (status == Status.CONNECTED) {
      _connected.add(id);
      _attempts[id] = 0;
      _lastHeard[id] = _store.now;
      _sendFails.remove(id);
      notifyListeners();
      // Petit délai : laisse l'autre téléphone finir d'enregistrer son récepteur.
      Timer(const Duration(milliseconds: 400), () {
        if (_disposed || !_connected.contains(id)) {
          return;
        }
        _sendBatch(id);
        _flushQueueForEndpoint(id);
      });
    } else if (_connected.contains(id)) {
      // Demande simultanée refusée alors qu'un lien existe déjà : on le garde.
      notifyListeners();
    } else {
      notifyListeners();
      _scheduleConnect(id, after: _backoff(id));
    }
  }

  void _onDisconnected(String id) {
    _logLine('déconnecté $id');
    _lastHeard.remove(id);
    _sendFails.remove(id);
    _linked.remove(id);
    _connected.remove(id);
    _pending.remove(id);
    _pendingTimers.remove(id)?.cancel();
    notifyListeners();
    if (_found.containsKey(id)) {
      _scheduleConnect(id, after: _backoff(id));
    }
  }

  // --------------------------------------------------------------- messages

  /// Publie un message : enregistré tout de suite en local (hors ligne),
  /// puis envoyé aux voisins connectés ou gardé en file jusqu'à connexion.
  bool publish(Post post) {
    if (!_store.add(post)) {
      return false;
    }
    _queuedPosts[post.id] = post;
    _flushQueue();
    notifyListeners();
    return true;
  }

  void _flushQueue() {
    _pruneExpiredQueued();
    for (final String endpointId in _connected.toList()) {
      _flushQueueForEndpoint(endpointId);
    }
  }

  void _flushQueueForEndpoint(String endpointId) {
    _pruneExpiredQueued();
    if (!_connected.contains(endpointId)) {
      return;
    }
    for (final Post post in _queuedPosts.values.toList()) {
      final String pair = '${post.id}::$endpointId';
      if (_sentPairs.contains(pair) || (_tries[pair] ?? 0) >= 4) {
        continue;
      }
      if ((post.kind == PostKind.dm ||
              (post.kind == PostKind.del && post.toId.isNotEmpty)) &&
          _personFor(endpointId)?.deviceId != post.toId) {
        continue; // un message privé ne part que vers son destinataire
      }
      final bool mine = post.authorId == _deviceId;
      if (!mine && (!_relay || post.ttl <= 0)) {
        continue;
      }
      final Post toSend =
          mine ? post : post.copyWith(ttl: post.ttl - 1, hops: post.hops + 1);
      unawaited(_sendSinglePost(endpointId, post.id, toSend));
    }
  }

  Future<void> _sendSinglePost(
    String endpointId,
    String originalId,
    Post toSend,
  ) async {
    final String pair = '$originalId::$endpointId';
    _tries[pair] = (_tries[pair] ?? 0) + 1;
    final bool ok = await _send(
      endpointId,
      <String, Object>{'t': 'post', 'p': toSend.toJson()},
    );
    _logLine('envoi $originalId -> $endpointId : ${ok ? 'parti' : 'ÉCHEC'}'
        ' (essai ${_tries[pair]})');
    if ((_tries[pair] ?? 0) >= 2) {
      unawaited(_probe(endpointId)); // pas d'accusé : le lien répond-il encore ?
    }
    // Le message n'est compté "reçu" que quand le voisin répond par un accusé.
  }

  /// Après un redémarrage de l'appli : remet mes messages encore vivants en file.
  void _rehydrateQueue() {
    for (final Post post in _store.recent(300)) {
      if (post.authorId == _deviceId) {
        _queuedPosts.putIfAbsent(post.id, () => post);
      }
    }
  }

  void _startRetryTimer() {
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(const Duration(seconds: 6), (Timer _) {
      if (_connected.isNotEmpty && _queuedPosts.isNotEmpty) {
        _flushQueue();
      }
    });
  }

  void _sendAck(String endpointId, List<String> ids) {
    if (ids.isEmpty) {
      return;
    }
    unawaited(_send(endpointId, <String, Object>{'t': 'ack', 'ids': ids}));
  }

  void _onAck(String endpointId, Object? ids) {
    if (ids is! List) {
      return;
    }
    for (final Object? id in ids) {
      if (id is! String || !_queuedPosts.containsKey(id)) {
        continue;
      }
      if (_sentPairs.add('$id::$endpointId')) {
        _deliveredCount[id] = (_deliveredCount[id] ?? 0) + 1;
        _logLine('accusé reçu de $endpointId pour $id');
      }
    }
    notifyListeners();
  }

  void _pruneExpiredQueued() {
    final int now = _store.now;
    _queuedPosts.removeWhere((String _, Post p) => p.expiresAt <= now);
  }

  void _onPayload(String endpointId, dynamic payload) {
    Uint8List? bytes;
    if (payload is Uint8List) {
      bytes = payload;
    } else {
      try {
        final dynamic raw = payload.bytes;
        if (raw is Uint8List) {
          bytes = raw;
        }
      } catch (_) {}
    }
    if (bytes == null || bytes.isEmpty || bytes.length > 60000) {
      _logLine('payload ignoré (vide ou trop gros) de $endpointId');
      return;
    }
    _lastHeard[endpointId] = _store.now;
    Object? data;
    try {
      data = jsonDecode(utf8.decode(bytes));
    } catch (e) {
      _logLine('JSON illisible de $endpointId : $e');
      return;
    }
    if (data is! Map) {
      return;
    }
    final int now = _store.now;
    final Object? type = data['t'];
    final bool isMedia = type is String && _mediaTypes.contains(type);
    if (!(isMedia ? _allowMediaFrom(endpointId) : _allowFrom(endpointId))) {
      _logLine('payload ignoré (trop de paquets) de $endpointId');
      return;
    }
    if (type == 'ping') {
      return; // simple signe de vie
    }
    if (isMedia) {
      _onMediaPayload(endpointId, type as String, data);
      return;
    }
    if (type == 'echo') {
      final Object? key = data['k'];
      if (key is String && key.length <= 80) {
        unawaited(_send(endpointId, <String, Object>{'t': 'echoack', 'k': key}));
      }
      return;
    }
    if (type == 'echoack') {
      final Object? key = data['k'];
      if (key is String) {
        final Completer<void>? waiter = _echoWaiters.remove(key);
        if (waiter != null && !waiter.isCompleted) {
          waiter.complete();
        }
      }
      return;
    }
    _logLine('reçu "$type" (${bytes.length} o) de $endpointId');
    if (type == 'post') {
      final Post? post = Post.tryParse(data['p'], now: now);
      if (post == null) {
        _logLine('message rejeté (format, taille, date ou horloge)');
        return;
      }
      if (_receive(post, endpointId)) {
        _sendAck(endpointId, <String>[post.id]);
      }
    } else if (type == 'batch') {
      final Object? list = data['posts'];
      if (list is List) {
        final List<String> ids = <String>[];
        int count = 0;
        for (final Object? item in list) {
          if (count++ >= 40) {
            break;
          }
          final Post? post = Post.tryParse(item, now: now);
          if (post == null) {
            _logLine('message du lot rejeté');
            continue;
          }
          if (_receive(post, endpointId)) {
            ids.add(post.id);
          }
        }
        _sendAck(endpointId, ids);
      }
    } else if (type == 'ack') {
      _onAck(endpointId, data['ids']);
    }
  }

  bool _allowMediaFrom(String id) {
    final int t = _store.now;
    final List<int> times = _mediaArrivals.putIfAbsent(id, () => <int>[]);
    times.removeWhere((int x) => t - x > 60000);
    if (times.length >= 2400) {
      return false;
    }
    times.add(t);
    return true;
  }

  // -------------------------------------------------------- photos et vidéos

  /// Envoie un fichier (photo ou vidéo) à une personne précise, en morceaux de
  /// 20 Ko. Si elle est hors de portée, l'envoi attend puis reprend tout seul.
  void sendMedia({
    required String peerId,
    required String mediaId,
    required String kind,
    required Uint8List bytes,
  }) {
    final int chunks = (bytes.length + _chunkBytes - 1) ~/ _chunkBytes;
    _outMedia[mediaId] = _OutMedia(
      id: mediaId,
      peerId: peerId,
      kind: kind,
      bytes: bytes,
      chunks: chunks,
      startedAt: _store.now,
    );
    media?.setProgress(mediaId, 0);
    _mediaTimer ??= Timer.periodic(const Duration(seconds: 3), (Timer _) {
      if (_disposed || _outMedia.isEmpty) {
        _mediaTimer?.cancel();
        _mediaTimer = null;
        return;
      }
      _pumpMedia();
    });
    _logLine('média $mediaId : envoi prévu (${bytes.length} o, $chunks morceaux)');
    _pumpMedia();
  }

  /// Annule un transfert (message supprimé).
  void cancelMedia(String mediaId) {
    _outMedia.remove(mediaId);
    _inMedia.remove(mediaId);
    media?.clearProgress(mediaId);
  }

  void _pumpMedia() {
    final int t = _store.now;
    for (final _OutMedia m in _outMedia.values.toList()) {
      if (t - m.startedAt > 30 * 60 * 1000) {
        _logLine('média ${m.id} : abandonné (trop long)');
        _outMedia.remove(m.id);
        media?.clearProgress(m.id);
        continue;
      }
      final String? endpoint = endpointForDevice(m.peerId);
      if (endpoint == null) {
        continue; // hors de portée : on attend
      }
      if (!m.offerAcked) {
        if (t - m.lastOffer > 5000) {
          m.lastOffer = t;
          unawaited(_send(endpoint, <String, Object>{
            't': 'mo',
            'id': m.id,
            'k': m.kind,
            'n': m.bytes.length,
            'c': m.chunks,
          }));
        }
        continue;
      }
      m.inflight.removeWhere((int _, int sentAt) => t - sentAt > 8000);
      for (int i = 0; i < m.chunks && m.inflight.length < 6; i++) {
        if (m.acked.contains(i) || m.inflight.containsKey(i)) {
          continue;
        }
        m.inflight[i] = t;
        final int start = i * _chunkBytes;
        final int end = math.min(start + _chunkBytes, m.bytes.length);
        unawaited(_send(endpoint, <String, Object>{
          't': 'mc',
          'id': m.id,
          'i': i,
          'd': base64Encode(m.bytes.sublist(start, end)),
        }));
      }
    }
  }

  void _finishIfDone(_OutMedia m) {
    media?.setProgress(m.id, m.acked.length / m.chunks);
    if (m.acked.length >= m.chunks) {
      _outMedia.remove(m.id);
      media?.clearProgress(m.id);
      _logLine('média ${m.id} : envoyé');
    }
  }

  void _onMediaPayload(String endpointId, String type, Map<dynamic, dynamic> data) {
    final Object? rawId = data['id'];
    if (rawId is! String || !_mediaIdPattern.hasMatch(rawId)) {
      return;
    }
    final String id = rawId;
    if (type == 'mo') {
      _onMediaOffer(endpointId, id, data);
    } else if (type == 'moa') {
      final _OutMedia? m = _outMedia[id];
      if (m == null) {
        return;
      }
      m.offerAcked = true;
      final Object? have = data['h'];
      if (have is List) {
        for (final Object? i in have) {
          if (i is int && i >= 0 && i < m.chunks) {
            m.acked.add(i);
          }
        }
      }
      _finishIfDone(m);
      _pumpMedia();
    } else if (type == 'mc') {
      unawaited(_onMediaChunk(endpointId, id, data));
    } else if (type == 'ma') {
      final _OutMedia? m = _outMedia[id];
      final Object? index = data['i'];
      if (m == null || index is! int || index < 0 || index >= m.chunks) {
        return;
      }
      m.acked.add(index);
      m.inflight.remove(index);
      _finishIfDone(m);
      _pumpMedia();
    }
  }

  void _onMediaOffer(String endpointId, String id, Map<dynamic, dynamic> data) {
    final MediaStore? store = media;
    final Object? kind = data['k'];
    final Object? size = data['n'];
    final Object? chunks = data['c'];
    if (store == null || (kind != 'photo' && kind != 'video')) {
      return;
    }
    if (size is! int || chunks is! int) {
      return;
    }
    if (size < 1 ||
        size > MediaStore.maxBytes ||
        chunks != (size + _chunkBytes - 1) ~/ _chunkBytes) {
      return;
    }
    final String? peer = _personFor(endpointId)?.deviceId;
    if (peer == null) {
      return;
    }
    if (store.has(id)) {
      // Déjà reçu en entier : on le dit pour que l'envoi s'arrête.
      unawaited(_send(endpointId, <String, Object>{
        't': 'moa',
        'id': id,
        'h': List<int>.generate(chunks, (int i) => i),
      }));
      return;
    }
    if (!_inMedia.containsKey(id) && _inMedia.length >= 3) {
      return; // trop de réceptions en même temps
    }
    final _InMedia incoming = _inMedia.putIfAbsent(
      id,
      () => _InMedia(id: id, size: size, chunks: chunks, peerId: peer),
    );
    store.setProgress(id, incoming.parts.length / incoming.chunks);
    unawaited(_send(endpointId, <String, Object>{
      't': 'moa',
      'id': id,
      'h': incoming.parts.keys.toList(),
    }));
  }

  Uint8List? _decode64(String text) {
    try {
      return base64Decode(text);
    } catch (_) {
      return null;
    }
  }

  Future<void> _onMediaChunk(
    String endpointId,
    String id,
    Map<dynamic, dynamic> data,
  ) async {
    final MediaStore? store = media;
    final Object? index = data['i'];
    final Object? encoded = data['d'];
    if (store == null || index is! int || encoded is! String) {
      return;
    }
    if (store.has(id)) {
      unawaited(_send(endpointId, <String, Object>{'t': 'ma', 'id': id, 'i': index}));
      return;
    }
    final _InMedia? incoming = _inMedia[id];
    if (incoming == null || index < 0 || index >= incoming.chunks) {
      return;
    }
    final Uint8List? part = _decode64(encoded);
    final int expected = index < incoming.chunks - 1
        ? _chunkBytes
        : incoming.size - (incoming.chunks - 1) * _chunkBytes;
    if (part == null || part.length != expected) {
      return;
    }
    incoming.parts[index] = part;
    unawaited(_send(endpointId, <String, Object>{'t': 'ma', 'id': id, 'i': index}));
    store.setProgress(id, incoming.parts.length / incoming.chunks);
    if (incoming.parts.length < incoming.chunks) {
      return;
    }
    _inMedia.remove(id);
    final Uint8List all = Uint8List(incoming.size);
    for (int i = 0; i < incoming.chunks; i++) {
      final Uint8List? p = incoming.parts[i];
      if (p == null) {
        store.clearProgress(id);
        return;
      }
      all.setRange(i * _chunkBytes, i * _chunkBytes + p.length, p);
    }
    try {
      await store.fileFor(id).writeAsBytes(all, flush: true);
      _logLine('média $id : reçu (${all.length} o)');
    } catch (e) {
      _logLine('média $id : écriture impossible ($e)');
    }
    store.clearProgress(id);
  }

  bool _allowFrom(String id) {
    final int t = _store.now;
    final List<int> times = _arrivals.putIfAbsent(id, () => <int>[]);
    times.removeWhere((int x) => t - x > 60000);
    if (times.length >= 60) {
      return false;
    }
    times.add(t);
    return true;
  }

  /// Range un message reçu. Renvoie true s'il faut accuser réception
  /// (message accepté ou déjà connu), false s'il est rejeté.
  bool _receive(Post? post, String from) {
    if (post == null) {
      return false;
    }
    if (post.kind == PostKind.dm ||
        (post.kind == PostKind.del && post.toId.isNotEmpty)) {
      // Privé : on ne garde que ce qui m'est adressé, et on ne relaie jamais.
      if (post.toId != _deviceId) {
        _logLine('message privé ignoré (pas pour moi)');
        return false;
      }
      if (_store.add(post)) {
        _logLine('message privé reçu de ${post.author}');
      }
      return true;
    }
    if (!_store.add(post)) {
      return true; // déjà connu : l'accusé part quand même
    }
    _logLine('nouveau message ${post.kind.name} de ${post.author}');
    if ((_relay || relayPoint) && post.ttl > 0) {
      final Post next = post.copyWith(ttl: post.ttl - 1, hops: post.hops + 1);
      for (final String id in _connected.toList()) {
        if (id != from) {
          unawaited(_send(id, <String, Object>{'t': 'post', 'p': next.toJson()}));
        }
      }
    }
    return true;
  }

  /// Envoie des paquets compacts (<= 8 Ko, max 15 messages) pour éviter les
  /// coupures lorsque la portée est limite.
  void _sendBatch(String id) {
    List<Map<String, Object>> batch = <Map<String, Object>>[];
    int size = 0;
    for (final Post post in _store.recent(relayPoint ? 150 : 45)) {
      if (post.kind == PostKind.dm ||
          (post.kind == PostKind.del && post.toId.isNotEmpty)) {
        continue; // jamais dans les lots : privé entre deux personnes
      }
      final bool mine = post.authorId == _deviceId;
      if (!mine && (!_relay || post.ttl <= 0)) {
        continue;
      }
      final Post sent =
          mine ? post : post.copyWith(ttl: post.ttl - 1, hops: post.hops + 1);
      final Map<String, Object> json = sent.toJson();
      final int length = utf8.encode(jsonEncode(json)).length;
      if (batch.length >= 15 || size + length > 8000) {
        if (batch.isNotEmpty) {
          unawaited(_send(id, <String, Object>{'t': 'batch', 'posts': batch}));
        }
        batch = <Map<String, Object>>[];
        size = 0;
      }
      size += length;
      batch.add(json);
    }
    if (batch.isNotEmpty) {
      unawaited(_send(id, <String, Object>{'t': 'batch', 'posts': batch}));
    }
  }

  Future<bool> _send(String id, Map<String, Object> message) async {
    final Uint8List bytes = Uint8List.fromList(utf8.encode(jsonEncode(message)));
    if (bytes.length > 30000) {
      return false;
    }
    try {
      await _nearby.sendBytesPayload(id, bytes);
      _sendFails.remove(id);
      return true;
    } catch (_) {
      final int fails = (_sendFails[id] ?? 0) + 1;
      _sendFails[id] = fails;
      if (fails >= 3 && _connected.contains(id)) {
        _sendFails.remove(id);
        _logLine("3 échecs d'envoi : lien coupé avec $id");
        unawaited(_dropLink(id));
      }
      return false;
    }
  }

  // ------------------------------------------------------ santé de la liaison

  /// Attente avant de réessayer : 3, 6, 12, 24 puis 45 s au maximum, plus un
  /// peu de hasard pour que deux téléphones ne se rappellent pas ensemble.
  Duration _backoff(String id) {
    final int n = _attempts[id] ?? 0;
    final int seconds = math.min(45, 3 * (1 << math.min(n, 4)));
    return Duration(seconds: seconds, milliseconds: _random.nextInt(1500));
  }

  void _startHealthTimer() {
    _healthTimer ??= Timer.periodic(const Duration(seconds: 15), (Timer _) {
      unawaited(_healthCheck());
    });
  }

  Future<void> _healthCheck({bool force = false}) async {
    if (_disposed || !_foreground) {
      return;
    }
    final int t = _store.now;

    // Démarrage raté (ex. Bluetooth éteint puis rallumé) : on réessaie seul.
    if (state == ServiceState.error && errorCode == 'start') {
      if (force || t - _lastRecoverTry > 30000) {
        _lastRecoverTry = t;
        await _autoRecover();
      }
      return;
    }
    if (state != ServiceState.running) {
      return;
    }

    // 1. Signe de vie vers chaque voisin, et coupure des liens muets.
    for (final String id in _connected.toList()) {
      final int heard = _lastHeard[id] ?? t;
      if (t - heard > 50000) {
        _logLine('lien muet avec $id depuis ${(t - heard) ~/ 1000} s : vérification');
        unawaited(_probe(id));
      } else {
        unawaited(_send(id, <String, Object>{'t': 'ping'}));
      }
    }

    // 2. Relancer la radio : seul depuis 2 min, ou toutes les 5 min.
    final int since = t - _lastRadioRefresh;
    final bool alone = _connected.isEmpty;
    if (_pending.isEmpty &&
        ((alone && since > 120000) ||
            since > 300000 ||
            (force && alone && since > 20000))) {
      await _refreshRadio();
    }

    // 3. Personne vue mais pas reliée et rien de prévu : on replanifie.
    for (final String id in _found.keys.toList()) {
      if (!_connected.contains(id) &&
          !_pending.contains(id) &&
          !_connectTimers.containsKey(id)) {
        _scheduleConnect(id, after: _backoff(id));
      }
    }
    notifyListeners(); // met à jour l'indicateur de signal
  }

  Future<void> _dropLink(String id) async {
    try {
      await _nearby.disconnectFromEndpoint(id);
    } catch (_) {}
    _onDisconnected(id);
  }

  /// Arrête puis relance la découverte et l'annonce. Les liens existants restent.
  Future<void> _refreshRadio() async {
    if (_refreshing || state != ServiceState.running) {
      return;
    }
    _refreshing = true;
    _lastRadioRefresh = _store.now;
    try {
      _logLine('relance de la radio (découverte + annonce)');
      try {
        await _nearby.stopDiscovery();
      } catch (_) {}
      if (!_invisible) {
        try {
          await _nearby.stopAdvertising();
        } catch (_) {}
        _advertising = false;
      }
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final bool ok = await _nearby.startDiscovery(
        _advertisedName,
        Strategy.P2P_CLUSTER,
        onEndpointFound: _onFound,
        onEndpointLost: _onLost,
        serviceId: serviceId,
      );
      if (!ok) {
        _logLine('relance : découverte refusée');
      }
      if (!_invisible) {
        await _startAdvertising();
      }
    } catch (e) {
      _logLine('relance échouée : $e');
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _autoRecover() async {
    _logLine('nouvelle tentative de démarrage automatique');
    await _stopEverything(clearQueue: false);
    state = ServiceState.stopped;
    await start(
      name: _name,
      deviceId: _deviceId,
      invisible: _invisible,
      relay: _relay,
      offlineMode: _offlineMode,
    );
  }

  /// À appeler quand l'appli revient au premier plan : vérifie les liens tout de suite.
  void onResume() {
    if (_disposed || state != ServiceState.running) {
      return;
    }
    _foreground = true;
    _logLine('retour au premier plan');
    unawaited(_checkLocationService());
    // En arrière-plan tout s'est arrêté : on vérifie tout de suite chaque lien
    // (réponse en quelques secondes) au lieu d'attendre qu'il soit déclaré muet.
    for (final String id in _connected.toList()) {
      unawaited(_probe(id));
    }
    unawaited(_healthCheck(force: true));
    _flushQueue();
  }

  Future<void> _startForegroundService() async {
    if (_serviceActive || !Platform.isAndroid) {
      return;
    }
    try {
      await _platform.invokeMethod<bool>('start', <String, String>{
        'title': 'Prulse',
        'text': relayPoint
            ? "Point relais actif : Prulse reste à l'écoute"
            : "Prulse reste à l'écoute des téléphones autour de toi",
      });
      _serviceActive = true;
      _foreground = true;
      _logLine('service au premier plan démarré');
      // Android 13+ : sans cette autorisation, la notification est cachée
      // (le service tourne quand même).
      unawaited(Permission.notification.request());
    } catch (e) {
      _logLine('service au premier plan indisponible : $e');
    }
  }

  Future<void> _stopForegroundService() async {
    if (!_serviceActive) {
      return;
    }
    _serviceActive = false;
    try {
      await _platform.invokeMethod<bool>('stop');
    } catch (_) {}
  }

  /// L'appli passe au premier plan (true) ou en arrière-plan (false).
  void setForeground(bool value) {
    if (_foreground == value) {
      return;
    }
    _foreground = value || _serviceActive;
    if (!_foreground) {
      _logLine('arrière-plan : liaison en pause');
    }
  }

  /// Vérifie qu'un lien répond vraiment (message d'essai + réponse en 4 s).
  /// Sans réponse, le lien est coupé proprement puis refait.
  Future<void> _probe(String id) async {
    if (!_connected.contains(id) || !_probing.add(id)) {
      return;
    }
    try {
      final String key = '$id-sonde-${_store.now}';
      final Completer<void> waiter = Completer<void>();
      _echoWaiters[key] = waiter;
      final bool sent = await _send(id, <String, Object>{'t': 'echo', 'k': key});
      bool alive = false;
      if (sent) {
        try {
          await waiter.future.timeout(const Duration(seconds: 4));
          alive = true;
        } on TimeoutException {
          alive = false;
        }
      }
      _echoWaiters.remove(key);
      if (alive) {
        _lastHeard[id] = _store.now;
        _sendFails.remove(id);
      } else if (_connected.contains(id)) {
        _logLine('lien mort (sonde sans réponse) avec $id : on le refait');
        await _dropLink(id);
      }
    } finally {
      _probing.remove(id);
    }
  }

  Future<void> _probeThenSync(String id) async {
    await _probe(id);
    if (_connected.contains(id)) {
      _sendBatch(id);
      _flushQueueForEndpoint(id);
    }
  }

  Future<void> _checkLocationService() async {
    String? next;
    try {
      final bool gps = await Permission.location.serviceStatus.isEnabled;
      if (!gps) {
        next = 'location_off';
        _logLine('ATTENTION : la localisation du téléphone est désactivée');
      }
    } catch (_) {}
    if (next != warningCode) {
      warningCode = next;
      notifyListeners();
    }
  }

  /// 'good' (entendu récemment), 'weak' (silence de plus de 20 s) ou 'none'.
  String linkQuality(String endpointId) {
    if (!_connected.contains(endpointId)) {
      return 'none';
    }
    final int heard = _lastHeard[endpointId] ?? _store.now;
    return _store.now - heard > 20000 ? 'weak' : 'good';
  }

  String linkQualityOfDevice(String deviceId) {
    final String? id = endpointForDevice(deviceId);
    return id == null ? 'none' : linkQuality(id);
  }

  /// Test de liaison : envoie un message d'essai à chaque voisin relié, attend
  /// la réponse, et explique en clair où ça bloque.
  Future<List<String>> runLinkTest() async {
    final List<String> out = <String>[];
    out.add('Service : ${state.name}');
    out.add('Personnes vues : ${_found.length}');
    out.add('Personnes reliées : ${_connected.length}');
    if (state != ServiceState.running) {
      out.add("→ Le service ne tourne pas. Ouvre Explorer et accepte les autorisations.");
      return out;
    }
    await _checkLocationService();
    if (warningCode == 'location_off') {
      out.add("→ La localisation du téléphone est éteinte : allume-la.");
    }
    if (_found.isEmpty && _connected.isEmpty) {
      out.add("→ Aucun téléphone trouvé. Mets l'autre téléphone à 1 ou 2 mètres, "
          "Prulse ouvert, Bluetooth et localisation allumés sur les deux.");
      return out;
    }
    if (_connected.isEmpty) {
      out.add("→ Téléphone vu mais pas encore relié. Reste proche et attends 20 secondes, "
          "puis refais le test.");
      return out;
    }
    for (final String id in _connected.toList()) {
      final String name = _personFor(id)?.name ?? id;
      final String key = '$id-${_store.now}';
      final Completer<void> waiter = Completer<void>();
      _echoWaiters[key] = waiter;
      final int startedAt = _store.now;
      final bool sent = await _send(id, <String, Object>{'t': 'echo', 'k': key});
      if (!sent) {
        _echoWaiters.remove(key);
        out.add('✗ $name : envoi impossible, le lien est coupé.');
        continue;
      }
      try {
        await waiter.future.timeout(const Duration(seconds: 6));
        out.add('✓ $name : message aller-retour en ${_store.now - startedAt} ms. La liaison marche.');
      } on TimeoutException {
        _echoWaiters.remove(key);
        out.add("✗ $name : envoyé, mais aucune réponse en 6 s. Il ne reçoit pas, "
            "ou son Prulse est trop ancien (il faut la v7 sur les deux téléphones).");
      }
    }
    for (final String line in out) {
      _logLine('test : $line');
    }
    return out;
  }

  /// Un résumé lisible des liens actifs, pour l'écran Diagnostic.
  List<String> get linkReport {
    final int t = _store.now;
    return _connected.map((String id) {
      final String name = _personFor(id)?.name ?? id;
      final int ago = (t - (_lastHeard[id] ?? t)) ~/ 1000;
      return 'LIEN $name : entendu il y a $ago s';
    }).toList();
  }

  // ------------------------------------------------------------------ divers

  bool _isPermissionError(Object e) {
    final String text = e.toString().toLowerCase();
    return text.contains('missing_permission') || text.contains('permission');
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
    _healthTimer?.cancel();
    _healthTimer = null;
    _stopEverything(clearQueue: true);
    super.dispose();
  }
}

/// Un fichier en cours d'envoi (côté expéditeur).
class _OutMedia {
  _OutMedia({
    required this.id,
    required this.peerId,
    required this.kind,
    required this.bytes,
    required this.chunks,
    required this.startedAt,
  });

  final String id;
  final String peerId;
  final String kind;
  final Uint8List bytes;
  final int chunks;
  final int startedAt;
  bool offerAcked = false;
  int lastOffer = 0;
  final Set<int> acked = <int>{};
  final Map<int, int> inflight = <int, int>{};
}

/// Un fichier en cours de réception (côté destinataire).
class _InMedia {
  _InMedia({
    required this.id,
    required this.size,
    required this.chunks,
    required this.peerId,
  });

  final String id;
  final int size;
  final int chunks;
  final String peerId;
  final Map<int, Uint8List> parts = <int, Uint8List>{};
}
