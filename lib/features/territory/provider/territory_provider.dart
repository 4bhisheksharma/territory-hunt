import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:territory_hunt/features/map/provider/map_provider.dart';
import 'package:territory_hunt/features/map/utils/player_color.dart';

import '../model/territory.dart';
import '../services/geometry_service.dart';
import '../services/territory_service.dart';

/// Persists the local player's closed loops as territories and exposes every
/// player's territories for rendering (feature.md F5 create + F6 render).
///
/// Driven by a `ChangeNotifierProxyProvider`: [sync] runs on auth/map changes.
class TerritoryProvider extends ChangeNotifier {
  TerritoryProvider({
    TerritoryService? service,
    GeometryService? geometry,
  })  : _service = service ?? TerritoryService(),
        _geometry = geometry ?? const GeometryService();

  final TerritoryService _service;
  final GeometryService _geometry;

  /// Ignore accidental micro-loops below this area.
  static const double _minAreaSqMeters = 25;

  StreamSubscription<List<Territory>>? _subscription;
  String? _uid;

  List<Territory> _territories = const [];
  int _version = 0;
  int _lastHandledLoopVersion = 0;
  bool _creating = false;

  /// All known territories. Listen via [version] for cheap rebuilds.
  List<Territory> get territories => _territories;
  int get version => _version;

  double ownedAreaSqMeters(String? uid) {
    if (uid == null) return 0;
    return _territories
        .where((t) => t.ownerId == uid)
        .fold(0, (sum, t) => sum + t.areaSqMeters);
  }

  int ownedCount(String? uid) {
    if (uid == null) return 0;
    return _territories.where((t) => t.ownerId == uid).length;
  }

  void sync({required String? uid, required MapProvider map}) {
    if (uid != _uid) {
      _uid = uid;
      _lastHandledLoopVersion = map.closedLoopVersion;
      _resubscribe();
    }
    if (uid == null) return;
    _maybePersistLoop(uid, map);
  }

  void _resubscribe() {
    _subscription?.cancel();
    _territories = const [];
    _version++;
    Future.microtask(notifyListeners);

    if (_uid == null) return;

    _subscription = _service.watchTerritories().listen(
      _onTerritories,
      onError: (Object error) {
        debugPrint('TerritoryProvider: failed to read territories/ -> $error');
      },
    );
  }

  void _onTerritories(List<Territory> all) {
    _territories = [
      for (final territory in all)
        if (territory.isRenderable) territory,
    ];
    _version++;
    notifyListeners();
  }

  void _maybePersistLoop(String uid, MapProvider map) {
    if (map.closedLoopVersion == _lastHandledLoopVersion) return;
    _lastHandledLoopVersion = map.closedLoopVersion;

    final loop = map.closedLoop;
    if (loop == null || loop.length < 3 || _creating) return;

    final area = _geometry.areaSqMeters(loop);
    if (area < _minAreaSqMeters) return;

    final territory = Territory(
      id: '',
      ownerId: uid,
      colorHex: PlayerColor.hexFromUid(uid),
      areaSqMeters: area,
      polygon: List<LatLng>.of(loop),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    unawaited(_safeCreate(territory));
  }

  Future<void> _safeCreate(Territory territory) async {
    _creating = true;
    try {
      await _service.create(territory);
    } catch (error) {
      debugPrint('TerritoryProvider: failed to create territory -> $error');
    } finally {
      _creating = false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
