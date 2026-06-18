import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart' as permissions;

import '../model/location_permission_state.dart';
import '../services/location_service.dart';

class MapProvider extends ChangeNotifier {
  final LocationService _locationService;
  StreamSubscription<Position>? _positionSubscription;

  LatLng? _currentPosition;
  double? _accuracyMeters;
  double? _speedMps;
  LocationPermissionState _permissionState = LocationPermissionState.unknown;
  bool _isInitializing = false;
  bool _isTracking = false;
  String? _error;

  MapProvider({LocationService? locationService})
      : _locationService = locationService ?? LocationService();

  LatLng? get currentPosition => _currentPosition;
  double? get accuracyMeters => _accuracyMeters;
  double? get speedMps => _speedMps;
  LocationPermissionState get permissionState => _permissionState;
  bool get isInitializing => _isInitializing;
  bool get isTracking => _isTracking;
  String? get error => _error;
  bool get canTrack => _permissionState.canTrack;

  Future<void> initializeTracking() async {
    if (_isInitializing) return;

    _isInitializing = true;
    _error = null;
    notifyListeners();

    try {
      _permissionState = await _locationService.requestPermissions();

      if (_permissionState == LocationPermissionState.serviceDisabled) {
        _error = _permissionState.message;
        return;
      }

      if (!_permissionState.canTrack) {
        _error = _permissionState.message;
        return;
      }

      await _startPositionStream();
    } catch (e) {
      _error = 'Failed to start location tracking.';
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> retryPermissionRequest() async {
    await stopTracking();
    await initializeTracking();
  }

  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
    await retryPermissionRequest();
  }

  Future<void> openAppSettings() async {
    await permissions.openAppSettings();
    await retryPermissionRequest();
  }

  Future<void> _startPositionStream() async {
    await _positionSubscription?.cancel();

    final backgroundAllowed =
        _permissionState == LocationPermissionState.always;

    _positionSubscription = _locationService
        .positionStream(backgroundAllowed: backgroundAllowed)
        .listen(
      _onPosition,
      onError: (_) {
        _error = 'Location stream error. Check permissions and GPS.';
        _isTracking = false;
        notifyListeners();
      },
    );

    _isTracking = true;
    notifyListeners();
  }

  void _onPosition(Position position) {
    _currentPosition = LatLng(position.latitude, position.longitude);
    _accuracyMeters = position.accuracy;
    _speedMps = position.speed;
    _error = null;
    notifyListeners();
  }

  Future<void> stopTracking() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _isTracking = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }
}
