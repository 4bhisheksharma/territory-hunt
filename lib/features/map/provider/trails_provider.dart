import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../model/player_trail.dart';
import '../services/trail_sync_service.dart';
import '../utils/player_color.dart';
import 'map_provider.dart';

/// Bridges the local [MapProvider] trail to the Realtime Database and exposes
/// other players' live trails (feature.md F3 publish + F4 subscribe).
///
/// Designed to be driven by a `ChangeNotifierProxyProvider`: [sync] is called
/// whenever auth or map state changes. Writes are throttled to limit cost.
class TrailsProvider extends ChangeNotifier {
  TrailsProvider({TrailSyncService? service})
      : _service = service ?? TrailSyncService();

  final TrailSyncService _service;

  /// Minimum gap between trail writes to the database.
  static const Duration _minPublishInterval = Duration(milliseconds: 1200);

  StreamSubscription<List<PlayerTrail>>? _subscription;
  String? _uid;

  List<PlayerTrail> _otherTrails = const [];
  int _version = 0;

  PlayerTrail? _pendingTrail;
  Timer? _flushTimer;
  DateTime _lastPublish = DateTime.fromMillisecondsSinceEpoch(0);
  int _lastQueuedTrailVersion = -1;
  bool _publishing = false;
  bool _hasPublishedPoints = false;

  /// Other players' renderable trails. Listen via [version] for cheap rebuilds.
  List<PlayerTrail> get otherTrails => _otherTrails;
  int get version => _version;

  /// Called by the proxy provider on every auth/map change.
  void sync({required String? uid, required MapProvider map}) {
    if (uid != _uid) {
      _uid = uid;
      _resubscribe();
    }
    if (uid == null) return;
    _queuePublish(uid, map);
  }

  void _resubscribe() {
    _subscription?.cancel();
    _otherTrails = const [];
    _bumpVersionAsync();

    final uid = _uid;
    if (uid == null) return;

    _subscription = _service.watchTrails().listen(
      _onRemoteTrails,
      onError: (Object error) {
        // Surface read failures (e.g. denied database rules) while tolerating
        // them so the rest of the app keeps working.
        debugPrint('TrailsProvider: failed to read trails/ -> $error');
      },
    );
  }

  void _onRemoteTrails(List<PlayerTrail> all) {
    _otherTrails = [
      for (final trail in all)
        if (trail.uid != _uid && trail.isRenderable) trail,
    ];
    _version++;
    notifyListeners();
  }

  void _queuePublish(String uid, MapProvider map) {
    final points = map.trail;

    // Trail cleared or tracking stopped: remove the node once.
    if (points.isEmpty) {
      if (_hasPublishedPoints) {
        _hasPublishedPoints = false;
        _lastQueuedTrailVersion = -1;
        unawaited(_safeClear(uid));
      }
      return;
    }

    if (map.trailVersion == _lastQueuedTrailVersion) return;
    _lastQueuedTrailVersion = map.trailVersion;

    _pendingTrail = PlayerTrail(
      uid: uid,
      colorHex: PlayerColor.hexFromUid(uid),
      points: List<LatLng>.of(points),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    _scheduleFlush();
  }

  void _scheduleFlush() {
    if (_publishing || _pendingTrail == null || _flushTimer != null) return;

    final elapsed = DateTime.now().difference(_lastPublish);
    if (elapsed >= _minPublishInterval) {
      unawaited(_flush());
    } else {
      _flushTimer = Timer(_minPublishInterval - elapsed, () {
        _flushTimer = null;
        unawaited(_flush());
      });
    }
  }

  Future<void> _flush() async {
    if (_publishing) return;
    final trail = _pendingTrail;
    if (trail == null) return;

    _pendingTrail = null;
    _publishing = true;
    _lastPublish = DateTime.now();
    _hasPublishedPoints = true;

    try {
      await _service.publish(trail);
    } catch (_) {
      // Tolerate transient database errors; next movement retries.
    } finally {
      _publishing = false;
      if (_pendingTrail != null) _scheduleFlush();
    }
  }

  Future<void> _safeClear(String uid) async {
    try {
      await _service.clear(uid);
    } catch (_) {
      // Ignore; node will expire on next session anyway.
    }
  }

  /// Notify outside the current build frame (sync may run during widget build).
  void _bumpVersionAsync() {
    _version++;
    Future.microtask(notifyListeners);
  }

  @override
  void dispose() {
    _flushTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }
}
