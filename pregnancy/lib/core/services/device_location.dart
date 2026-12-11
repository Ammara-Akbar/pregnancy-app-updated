import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

enum DeviceLocationAccess { unknown, granted, denied, deniedForever }

class DevicePlace {
  const DevicePlace({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// Current-device location used to rank public local offers.
class DeviceLocation {
  DeviceLocation._();

  static final DeviceLocation instance = DeviceLocation._();

  DevicePlace? _cached;
  DeviceLocationAccess access = DeviceLocationAccess.unknown;

  DevicePlace? get cached => _cached;

  /// Asks for location the first time the mother home opens, then remembers it.
  Future<DevicePlace?> prepare() => current(request: true);

  bool get isGranted => access == DeviceLocationAccess.granted;

  /// Reads the permission the user already chose. This does not wait for a GPS fix.
  Future<DeviceLocationAccess> refreshAccess({bool request = false}) async {
    var permission = await Geolocator.checkPermission();
    if (request &&
        (permission == LocationPermission.denied ||
            permission == LocationPermission.unableToDetermine)) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse) {
      access = DeviceLocationAccess.granted;
    } else if (permission == LocationPermission.deniedForever) {
      access = DeviceLocationAccess.deniedForever;
    } else {
      access = DeviceLocationAccess.denied;
    }
    return access;
  }

  Future<DevicePlace?> current({bool request = true}) async {
    await refreshAccess(request: request);
    if (access != DeviceLocationAccess.granted) return _cached;

    final position = await _readPosition();
    if (position == null) return _cached;
    _cached = DevicePlace(
      latitude: position.latitude,
      longitude: position.longitude,
    );
    return _cached;
  }

  /// Last fix the phone already has, without waiting for a new GPS reading.
  Future<DevicePlace?> lastKnown() async {
    await refreshAccess(request: false);
    if (access != DeviceLocationAccess.granted) return _cached;
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last == null) return _cached;
      _cached = DevicePlace(
        latitude: last.latitude,
        longitude: last.longitude,
      );
      return _cached;
    } catch (_) {
      return _cached;
    }
  }

  /// Where the mother is right now, used to list same-place and nearest offers.
  Future<DevicePlace?> hereNow() async {
    await refreshAccess(request: false);
    if (access != DeviceLocationAccess.granted) return _cached;
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return _cached;
    } catch (_) {
      return _cached;
    }
    final position = await _readFreshPosition();
    if (position != null) {
      _cached = DevicePlace(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      return _cached;
    }
    return current(request: false);
  }

  /// Fresh fix for a new offer. Saved latitude/longitude come from this.
  Future<DevicePlace> capture() async {
    await refreshAccess(request: true);
    if (access == DeviceLocationAccess.deniedForever) {
      throw StateError(
        'Location is blocked. Allow it in settings so this offer can be found nearby.',
      );
    }
    if (access != DeviceLocationAccess.granted) {
      throw StateError(
        'Allow location so mothers near you can see this offer.',
      );
    }
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw StateError(
        'Turn on location on your phone, then publish the offer again.',
      );
    }

    final position = await _readFreshPosition();
    if (position == null) {
      throw StateError(
        'Could not read your current location. Keep location on and try again.',
      );
    }
    _cached = DevicePlace(
      latitude: position.latitude,
      longitude: position.longitude,
    );
    return _cached!;
  }

  Future<Position?> _readFreshPosition() async {
    try {
      final current = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 12));
      return current;
    } catch (_) {}

    try {
      final current = await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          forceLocationManager: true,
        ),
      ).timeout(const Duration(seconds: 12));
      return current;
    } catch (_) {}

    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      return null;
    }
  }

  Future<Position?> _readPosition() async {
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return last;
    } catch (_) {}

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
        ),
      ).timeout(const Duration(seconds: 8));
    } catch (_) {}

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.low,
          forceLocationManager: true,
        ),
      ).timeout(const Duration(seconds: 8));
    } catch (_) {}
    return null;
  }

  /// Opens the system screen where location can be turned on.
  /// Device location services first, then this app's permission page.
  Future<void> openSettings() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      await Geolocator.openLocationSettings();
      return;
    }
    await Geolocator.openAppSettings();
  }

  static double kilometers({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
  }) {
    const earthKm = 6371.0;
    final dLat = _radians(toLat - fromLat);
    final dLng = _radians(toLng - fromLng);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_radians(fromLat)) *
            math.cos(_radians(toLat)) *
            math.pow(math.sin(dLng / 2), 2);
    return earthKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _radians(double degrees) => degrees * math.pi / 180;
}
