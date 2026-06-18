enum LocationPermissionState {
  unknown,
  serviceDisabled,
  denied,
  deniedForever,
  whileInUse,
  always,
}

extension LocationPermissionStateX on LocationPermissionState {
  bool get canTrack =>
      this == LocationPermissionState.whileInUse ||
      this == LocationPermissionState.always;

  String get message {
    return switch (this) {
      LocationPermissionState.unknown => 'Checking location access...',
      LocationPermissionState.serviceDisabled =>
        'Location services are turned off on this device.',
      LocationPermissionState.denied =>
        'Location permission is required to track your territory.',
      LocationPermissionState.deniedForever =>
        'Location permission is permanently denied. Enable it in Settings.',
      LocationPermissionState.whileInUse =>
        'Location access granted while using the app.',
      LocationPermissionState.always =>
        'Location access granted, including in the background.',
    };
  }
}
