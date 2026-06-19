import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:territory_hunt/features/map/provider/map_provider.dart';
import 'package:territory_hunt/features/map/utils/player_color.dart';

import '../model/territory.dart';
import '../services/geometry_service.dart';
import '../services/territory_service.dart';

/// Persists closed loops with F7 capture logic and exposes all territories.
class TerritoryProvider extends ChangeNotifier {
  TerritoryProvider({
    TerritoryService? service,
    GeometryService? geometry,
  })  : _service = service ?? TerritoryService(),
        _geometry = geometry ?? const GeometryService();

  final TerritoryService _service;
  final GeometryService _geometry;

  static const double _minAreaSqMeters = 25;

  StreamSubscription<List<Territory>>? _subscription;
  String? _uid;

  List<Territory> _territories = const [];
  int _version = 0;
  int _lastHandledLoopVersion = 0;
  bool _capturing = false;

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

  Territory? territoryAt(LatLng point) {
    for (final territory in _territories) {
      if (_geometry.contains(point, territory.polygon)) return territory;
    }
    return null;
  }

  void sync({required String? uid, required MapProvider map}) {
    if (uid != _uid) {
      _uid = uid;
      _lastHandledLoopVersion = map.closedLoopVersion;
      _resubscribe();
    }
    if (uid == null) return;
    _maybeCaptureLoop(uid, map);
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

  void _maybeCaptureLoop(String uid, MapProvider map) {
    if (map.closedLoopVersion == _lastHandledLoopVersion) return;
    _lastHandledLoopVersion = map.closedLoopVersion;

    final loop = map.closedLoop;
    if (loop == null || loop.length < 3 || _capturing) return;

    final area = _geometry.areaSqMeters(loop);
    if (area < _minAreaSqMeters) return;

    unawaited(_applyCapture(uid, loop));
  }

  Future<void> _applyCapture(String uid, List<LatLng> loop) async {
    _capturing = true;
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final colorHex = PlayerColor.hexFromUid(uid);
      final overlapping = _territories
          .where((t) => _geometry.overlaps(loop, t.polygon))
          .toList();

      final upserts = <String, Object?>{};
      final deletes = <String>[];

      var attackerPoly = List<LatLng>.of(loop);

      for (final victim in overlapping) {
        if (victim.ownerId == uid) {
          attackerPoly = _geometry.union(attackerPoly, victim.polygon);
          deletes.add(victim.id);
        } else {
          final remaining = _geometry.difference(victim.polygon, loop);
          final remainingArea = _geometry.areaSqMeters(remaining);
          if (remaining.length < 3 || remainingArea < _minAreaSqMeters) {
            deletes.add(victim.id);
          } else {
            upserts[victim.id] = victim
                .copyWith(
                  polygon: remaining,
                  areaSqMeters: remainingArea,
                  updatedAt: now,
                )
                .toJson();
          }
        }
      }

      final finalArea = _geometry.areaSqMeters(attackerPoly);
      if (attackerPoly.length >= 3 && finalArea >= _minAreaSqMeters) {
        final ref = _service.newRef();
        upserts[ref.key!] = Territory(
          id: ref.key!,
          ownerId: uid,
          colorHex: colorHex,
          areaSqMeters: finalArea,
          polygon: attackerPoly,
          updatedAt: now,
        ).toJson();
      }

      await _service.applyBatch(upserts: upserts, deleteIds: deletes);
    } catch (error) {
      debugPrint('TerritoryProvider: capture failed -> $error');
    } finally {
      _capturing = false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
