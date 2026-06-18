import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart' as permissions;

import '../model/location_permission_state.dart';
import '../services/location_service.dart';

class MapProvider extends ChangeNotifier {
  MapProvider({LocationService? locationService})
      : _locationService = locationService ?? LocationService();

  final LocationService _locationService;
  StreamSubscription<Position>? _positionSubscription;

  /// Ignore sub-[_minSegmentMeters] GPS jitter so the trail stays clean.
  static const double _minSegmentMeters = 4;
  static const Distance _distance = Distance();

  LatLng? _currentPosition;
  double? _accuracyMeters;
  double? _speedMps;
  LocationPermissionState _permissionState = LocationPermissionState.unknown;
  bool _isInitializing = false;
  bool _isTracking = false;
  String? _error;

  final List<LatLng> _trail = <LatLng>[];
  int _trailVersion = 0;
  bool _isRecording = true;
  double _trailDistanceMeters = 0;

  LatLng? get currentPosition => _currentPosition;
  double? get accuracyMeters => _accuracyMeters;
  double? get speedMps => _speedMps;
  LocationPermissionState get permissionState => _permissionState;
  bool get isInitializing => _isInitializing;
  bool get isTracking => _isTracking;
  String? get error => _error;
  bool get canTrack => _permissionState.canTrack;

  /// Live points of the active trail. The list is mutated in place; listen to
  /// [trailVersion] (e.g. via a `Selector`) to rebuild only when it changes.
  List<LatLng> get trail => _trail;
  int get trailVersion => _trailVersion;
  int get trailPointCount => _trail.length;
  bool get isRecording => _isRecording;
  double get trailDistanceMeters => _trailDistanceMeters;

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

  void setRecording(bool value) {
    if (_isRecording == value) return;
    _isRecording = value;
    notifyListeners();
  }

  void toggleRecording() => setRecording(!_isRecording);

  void clearTrail() {
    if (_trail.isEmpty && _trailDistanceMeters == 0) return;
    _trail.clear();
    _trailDistanceMeters = 0;
    _trailVersion++;
    notifyListeners();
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
    final point = LatLng(position.latitude, position.longitude);
    _currentPosition = point;
    _accuracyMeters = position.accuracy;
    _speedMps = position.speed;
    _error = null;
    _appendToTrail(point);
    notifyListeners();
  }

  void _appendToTrail(LatLng point) {
    if (!_isRecording) return;

    if (_trail.isEmpty) {
      _trail.add(point);
      _trailVersion++;
      return;
    }

    final meters = _distance.as(LengthUnit.Meter, _trail.last, point);
    if (meters < _minSegmentMeters) return;

    _trail.add(point);
    _trailDistanceMeters += meters;
    _trailVersion++;
  }

  Future<void> stopTracking() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _isTracking = false;
    _trail.clear();
    _trailDistanceMeters = 0;
    _trailVersion++;
    notifyListeners();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }
}
