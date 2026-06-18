import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';

import '../model/location_permission_state.dart';

class LocationService {
  static const int distanceFilterMeters = 5;

  Future<bool> isLocationServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }

  Future<LocationPermissionState> checkPermissionState() async {
    if (!await isLocationServiceEnabled()) {
      return LocationPermissionState.serviceDisabled;
    }

    final permission = await Geolocator.checkPermission();
    return _mapGeolocatorPermission(permission);
  }

  /// Requests while-in-use first, then background (always) per Android 10+ rules.
  Future<LocationPermissionState> requestPermissions() async {
    if (!await isLocationServiceEnabled()) {
      return LocationPermissionState.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      return LocationPermissionState.denied;
    }
    if (permission == LocationPermission.deniedForever) {
      return LocationPermissionState.deniedForever;
    }

    if (Platform.isAndroid) {
      await Permission.notification.request();
    }

    if (permission == LocationPermission.whileInUse) {
      final background = await Permission.locationAlways.request();
      if (background.isGranted) {
        return LocationPermissionState.always;
      }
      return LocationPermissionState.whileInUse;
    }

    return LocationPermissionState.always;
  }

  Future<LatLng?> getCurrentPosition() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: _foregroundSettings(),
    );
    return LatLng(position.latitude, position.longitude);
  }

  Stream<Position> positionStream({required bool backgroundAllowed}) {
    return Geolocator.getPositionStream(
      locationSettings: backgroundAllowed
          ? _backgroundSettings()
          : _foregroundSettings(),
    );
  }

  LocationSettings _foregroundSettings() {
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: distanceFilterMeters,
    );
  }

  LocationSettings _backgroundSettings() {
    if (Platform.isAndroid) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Territory Hunt',
          notificationText: 'Tracking your location for territory capture.',
          enableWakeLock: true,
        ),
      );
    }

    if (Platform.isIOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      );
    }

    return _foregroundSettings();
  }

  LocationPermissionState _mapGeolocatorPermission(
    LocationPermission permission,
  ) {
    return switch (permission) {
      LocationPermission.always => LocationPermissionState.always,
      LocationPermission.whileInUse => LocationPermissionState.whileInUse,
      LocationPermission.denied => LocationPermissionState.denied,
      LocationPermission.deniedForever => LocationPermissionState.deniedForever,
      LocationPermission.unableToDetermine => LocationPermissionState.unknown,
    };
  }
}
