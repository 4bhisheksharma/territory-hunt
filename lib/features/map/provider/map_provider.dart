import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart' as permissions;

import 'package:territory_hunt/features/territory/services/geometry_service.dart';

import '../model/location_permission_state.dart';
import '../services/location_service.dart';

class MapProvider extends ChangeNotifier {
  MapProvider({
    LocationService? locationService,
    GeometryService? geometry,
  })  : _locationService = locationService ?? LocationService(),
        _geometry = geometry ?? const GeometryService();

  final LocationService _locationService;
  final GeometryService _geometry;
  StreamSubscription<Position>? _positionSubscription;

  /// Ignore sub-[_minSegmentMeters] GPS jitter so the trail stays clean.
  static const double _minSegmentMeters = 4;
  static const Distance _distance = Distance();

  /// A loop closes when the trail has at least [_minLoopPoints] points and the
  /// latest point is within [_loopCloseMeters] of the start (feature.md F5).
  static const double _loopCloseMeters = 20;
  static const int _minLoopPoints = 6;

  LatLng? _currentPosition;
  double? _accuracyMeters;
  double? _speedMps;
  double? _headingDegrees;
  LocationPermissionState _permissionState = LocationPermissionState.unknown;
  bool _isInitializing = false;
  bool _isTracking = false;
  String? _error;

  final List<LatLng> _trail = <LatLng>[];
  int _trailVersion = 0;
  bool _isRecording = true;
  double _trailDistanceMeters = 0;

  List<LatLng>? _closedLoop;
  int _closedLoopVersion = 0;
  bool _isSimulating = false;
  Timer? _simulationTimer;
  int _simulationBearingIndex = 0;

  static const double _simulationStepMeters = 12;
  static const List<double> _simulationBearings = <double>[
    0, 45, 90, 135, 180, 225, 270, 315,
  ];

  LatLng? get currentPosition => _currentPosition;
  double? get accuracyMeters => _accuracyMeters;
  double? get speedMps => _speedMps;
  double? get headingDegrees => _headingDegrees;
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
  bool get isSimulating => _isSimulating;

  /// The most recently closed loop polygon, and a counter that increments each
  /// time a new loop closes. Consumers persist a territory when the version
  /// changes (see `TerritoryProvider`).
  List<LatLng>? get closedLoop => _closedLoop;
  int get closedLoopVersion => _closedLoopVersion;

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

  /// Debug-only: seed a starting position so the map can render without a real
  /// GPS fix (useful on emulators). A real fix later will override this.
  void useDemoLocation([LatLng? at]) {
    if (_currentPosition != null) return;
    _updatePosition(
      at ?? const LatLng(27.7172, 85.3240),
      accuracyMeters: 5,
      speedMps: 0,
    );
  }

  /// Moves the player one simulated step for debug/testing (≈12 m).
  void simulateStep(double bearingDegrees) {
    final origin = _currentPosition;
    if (origin == null) return;

    final next = _distance.offset(
      origin,
      _simulationStepMeters,
      bearingDegrees,
    );
    _updatePosition(next, accuracyMeters: 5, speedMps: 1.2);
  }

  void toggleAutoSimulation() {
    if (_isSimulating) {
      stopAutoSimulation();
    } else {
      startAutoSimulation();
    }
  }

  void startAutoSimulation() {
    if (_isSimulating || _currentPosition == null) return;
    _isSimulating = true;
    _simulationTimer = Timer.periodic(
      const Duration(milliseconds: 800),
      (_) {
        simulateStep(_simulationBearings[_simulationBearingIndex]);
        _simulationBearingIndex =
            (_simulationBearingIndex + 1) % _simulationBearings.length;
      },
    );
    notifyListeners();
  }

  void stopAutoSimulation() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
    _isSimulating = false;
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
    _updatePosition(
      LatLng(position.latitude, position.longitude),
      accuracyMeters: position.accuracy,
      speedMps: position.speed,
      headingDegrees: position.heading >= 0 ? position.heading : null,
    );
  }

  void _updatePosition(
    LatLng point, {
    double? accuracyMeters,
    double? speedMps,
    double? headingDegrees,
  }) {
    if (headingDegrees != null) {
      _headingDegrees = headingDegrees;
    } else if (_trail.length >= 2) {
      _headingDegrees = _distance.bearing(_trail[_trail.length - 2], point);
    }

    _currentPosition = point;
    if (accuracyMeters != null) _accuracyMeters = accuracyMeters;
    if (speedMps != null) _speedMps = speedMps;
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
    _maybeCloseLoop();
  }

  /// Closes the active trail into a territory polygon when it loops back near
  /// its start, then resets the trail so a new one can begin.
  void _maybeCloseLoop() {
    List<LatLng>? loop;

    if (_trail.length >= _minLoopPoints) {
      final closeMeters =
          _distance.as(LengthUnit.Meter, _trail.first, _trail.last);
      if (closeMeters <= _loopCloseMeters) {
        loop = List<LatLng>.of(_trail);
      }
    }

    loop ??= _geometry.selfIntersectionLoop(_trail);
    if (loop == null) return;

    _closedLoop = loop;
    _closedLoopVersion++;

    _trail.clear();
    _trailDistanceMeters = 0;
    _trailVersion++;
  }

  Future<void> stopTracking() async {
    stopAutoSimulation();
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
    stopAutoSimulation();
    _positionSubscription?.cancel();
    super.dispose();
  }
}
