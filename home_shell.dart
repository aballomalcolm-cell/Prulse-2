import 'dart:async';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../dm_reads.dart';
import '../media.dart';
import '../media_store.dart';
import '../models.dart';
import '../nearby_service.dart';
import '../post_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../widgets/name_dialog.dart';
import 'chats_screen.dart';
import 'home_screen.dart';
import 'dm_screen.dart';
import 'explorer_screen.dart';
import 'me_screen.dart';
import 'wall_screen.dart';

/// La barre du bas et les 5 onglets. C'est aussi ici qu'on démarre le réseau.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final PostStore _store = PostStore();
  final DmReads _reads = DmReads();
  final MediaStore _media = MediaStore();
  final ValueNotifier<int> _chatSegment = ValueNotifier<int>(0);
  late final NearbyService _mesh = NearbyService(_store);

  Timer? _tick;
  bool _ready = false;
  bool _started = false;
  int _tab = 0;

  // Les réglages tels qu'ils ont été donnés au réseau.
  String _appliedName = '';
  bool _appliedInvisible = false;
  bool _appliedRelay = true;
  bool _appliedOfflineMode = true;

  AppSettings get _settings => widget.settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settings.addListener(_onSettings);
    _init();
  }

  Future<void> _init() async {
    await _store.load();
    await _reads.load();
    await _media.init();
    _mesh.media = _media;
    _store.onRemoved = _onPostRemoved;
    if (!mounted) {
      return;
    }
    setState(() => _ready = true);

    if (_settings.name.isEmpty) {
      final String? chosen = await askName(context);
      if (!mounted) {
        return;
      }
      if (chosen != null && chosen.isNotEmpty) {
        await _settings.setName(chosen);
      }
    }
    if (_settings.name.isNotEmpty) {
      await _startMesh();
    }
    // Chaque minute : on retire les messages expirés et on met les durées à jour.
    _tick = Timer.periodic(
      const Duration(minutes: 1),
      (Timer _) => _store.purge(),
    );
  }

  void _applyRelayPoint() {
    _mesh.relayPoint = _settings.relayPoint;
    _store.maxPosts = _settings.relayPoint ? 900 : 300;
  }

  Future<void> _startMesh() async {
    _started = true;
    _applyRelayPoint();
    _appliedName = _settings.name;
    _appliedInvisible = _settings.invisible;
    _appliedRelay = _settings.relay;
    _appliedOfflineMode = _settings.offlineMode;
    await _mesh.start(
      name: _settings.name,
      deviceId: _settings.deviceId,
      invisible: _settings.invisible,
      relay: _settings.relay,
      offlineMode: _settings.offlineMode,
    );
  }

  /// La personne a changé un réglage : on le donne au réseau.
  void _onSettings() {
    _applyRelayPoint();
    if (!_started || _settings.name.isEmpty) {
      return;
    }
    if (_settings.name != _appliedName) {
      _appliedName = _settings.name;
      _appliedInvisible = _settings.invisible;
      _appliedRelay = _settings.relay;
      _appliedOfflineMode = _settings.offlineMode;
      _mesh.restart(
        name: _settings.name,
        deviceId: _settings.deviceId,
        invisible: _settings.invisible,
        relay: _settings.relay,
        offlineMode: _settings.offlineMode,
      );
      return;
    }
    if (_settings.invisible != _appliedInvisible) {
      _appliedInvisible = _settings.invisible;
      _mesh.setInvisible(_settings.invisible);
    }
    if (_settings.relay != _appliedRelay) {
      _appliedRelay = _settings.relay;
      _mesh.setRelay(_settings.relay);
    }
    if (_settings.offlineMode != _appliedOfflineMode) {
      _appliedOfflineMode = _settings.offlineMode;
      _mesh.setOfflineMode(_settings.offlineMode);
    }
  }

  Future<void> _retry() async {
    if (_settings.name.isEmpty) {
      return;
    }
    final PermissionStatus location = await Permission.location.status;
    if (location.isPermanentlyDenied) {
      await openAppSettings();
      return;
    }
    await _mesh.start(
      name: _settings.name,
      deviceId: _settings.deviceId,
      invisible: _settings.invisible,
      relay: _settings.relay,
      offlineMode: _settings.offlineMode,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _mesh.setForeground(
      state == AppLifecycleState.resumed || state == AppLifecycleState.inactive,
    );
    if (state == AppLifecycleState.resumed &&
        _started &&
        (_mesh.state == ServiceState.needsPermission ||
            _mesh.state == ServiceState.error)) {
      _mesh.start(
        name: _settings.name,
        deviceId: _settings.deviceId,
        invisible: _settings.invisible,
        relay: _settings.relay,
        offlineMode: _settings.offlineMode,
      );
    }
    if (state == AppLifecycleState.resumed &&
        _started &&
        _mesh.state == ServiceState.running) {
      _mesh.onResume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.removeListener(_onSettings);
    _tick?.cancel();
    _mesh.dispose();
    _store.dispose();
    _reads.dispose();
    _media.dispose();
    _chatSegment.dispose();
    super.dispose();
  }

  /// Un message disparaît de ce téléphone : on efface sa photo ou sa vidéo.
  void _onPostRemoved(Post post) {
    final MediaRef? ref = MediaRef.parse(post.text);
    if (ref != null) {
      _mesh.cancelMedia(ref.id);
      _media.delete(ref.id);
    }
  }

  void _openDm(String peerId, String peerName) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => DmScreen(
          peerId: peerId,
          peerName: peerName,
          mesh: _mesh,
          store: _store,
          reads: _reads,
          media: _media,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: <Widget>[
          HomeScreen(
            mesh: _mesh,
            store: _store,
            onGoTab: (int tab) => setState(() => _tab = tab),
            onOpenDm: _openDm,
          ),
          ExplorerScreen(
            mesh: _mesh,
            store: _store,
            onRetry: _retry,
            onGoTab: (int tab) => setState(() => _tab = tab),
            onOpenDm: _openDm,
            onOpenBubbles: () => setState(() {
              _chatSegment.value = 1;
              _tab = 2;
            }),
          ),
          ChatsScreen(
            mesh: _mesh,
            store: _store,
            reads: _reads,
            segment: _chatSegment,
            onOpenDm: _openDm,
          ),
          WallScreen(mesh: _mesh, store: _store, onOpenDm: _openDm),
          MeScreen(mesh: _mesh),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (int i) => setState(() => _tab = i),
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: l.t('nav.home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            label: l.t('nav.around'),
          ),
          NavigationDestination(
            icon: ListenableBuilder(
              listenable: Listenable.merge(<Listenable>[_reads, _store]),
              builder: (BuildContext _, Widget? __) {
                final int unread =
                    _reads.totalUnread(_store, _settings.deviceId);
                return Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.chat_bubble_outline),
                );
              },
            ),
            label: l.t('nav.chats'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            label: l.t('nav.wall'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: l.t('nav.me'),
          ),
        ],
      ),
    );
  }
}
