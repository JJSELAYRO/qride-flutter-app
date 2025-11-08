import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async'; // Add missing import for StreamSubscription

class LocationService extends ChangeNotifier {
  Position? _currentPosition;
  String? _currentAddress;
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasPermission = false;

  // Getters
  Position? get currentPosition => _currentPosition;

  String? get currentAddress => _currentAddress;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool get hasPermission => _hasPermission;

  LocationService() {
    _checkPermissions();
  }

  /// Check and request location permissions
  Future<void> _checkPermissions() async {
    try {
      final status = await Permission.location.status;

      if (status.isGranted) {
        _hasPermission = true;
      } else if (status.isDenied) {
        final result = await Permission.location.request();
        _hasPermission = result.isGranted;
      } else if (status.isPermanentlyDenied) {
        _hasPermission = false;
        _setError(
            'Location permission permanently denied. Please enable in settings.');
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error checking location permissions: $e');
      _setError('Failed to check location permissions');
    }
  }

  /// Get current location
  Future<Map<String, dynamic>?> getCurrentLocation() async {
    if (!_hasPermission) {
      await _checkPermissions();
      if (!_hasPermission) {
        _setError('Location permission required');
        return null;
      }
    }

    try {
      _setLoading(true);
      _clearError();

      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setError('Location services are disabled. Please enable GPS.');
        return null;
      }

      // Get current position
      _currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      // Get address from coordinates
      await _getAddressFromCoordinates(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );

      final locationData = {
        'latitude': _currentPosition!.latitude,
        'longitude': _currentPosition!.longitude,
        'accuracy': _currentPosition!.accuracy,
        'timestamp': _currentPosition!.timestamp.toIso8601String(),
        'address': _currentAddress ?? 'Address not found',
        'shareUrl': _generateShareUrl(
            _currentPosition!.latitude, _currentPosition!.longitude),
      };

      debugPrint('LocationService: Location obtained - ${_currentPosition!
          .latitude}, ${_currentPosition!.longitude}');
      return locationData;
    } catch (e) {
      debugPrint('Error getting current location: $e');
      _setError('Failed to get location: ${e.toString()}');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Get address from coordinates (reverse geocoding)
  Future<void> _getAddressFromCoordinates(double latitude,
      double longitude) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
          latitude, longitude);

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        _currentAddress = _formatAddress(place);
      } else {
        _currentAddress = 'Address not found';
      }
    } catch (e) {
      debugPrint('Error getting address: $e');
      _currentAddress = 'Address not available';
    }
  }

  /// Format address from placemark
  String _formatAddress(Placemark place) {
    List<String> addressParts = [];

    if (place.street != null && place.street!.isNotEmpty) {
      addressParts.add(place.street!);
    }

    if (place.subLocality != null && place.subLocality!.isNotEmpty) {
      addressParts.add(place.subLocality!);
    }

    if (place.locality != null && place.locality!.isNotEmpty) {
      addressParts.add(place.locality!);
    }

    if (place.administrativeArea != null &&
        place.administrativeArea!.isNotEmpty) {
      addressParts.add(place.administrativeArea!);
    }

    if (place.country != null && place.country!.isNotEmpty) {
      addressParts.add(place.country!);
    }

    return addressParts.join(', ');
  }

  /// Generate shareable location URL
  String _generateShareUrl(double latitude, double longitude) {
    // Generate Google Maps URL for sharing
    return 'https://maps.google.com/maps?q=$latitude,$longitude';
  }

  /// Get distance between two points
  double calculateDistance(double startLatitude,
      double startLongitude,
      double endLatitude,
      double endLongitude,) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  /// Check if location is within a certain radius (in meters)
  bool isWithinRadius(double centerLat,
      double centerLng,
      double targetLat,
      double targetLng,
      double radiusMeters,) {
    final distance = calculateDistance(
        centerLat, centerLng, targetLat, targetLng);
    return distance <= radiusMeters;
  }

  /// Start location tracking (for continuous updates)
  StreamSubscription<Position>? _positionStream;

  void startLocationTracking({
    int intervalSeconds = 30,
    Function(Map<String, dynamic>)? onLocationUpdate,
  }) {
    if (!_hasPermission) return;

    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Update when moved 10 meters
    );

    _positionStream = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((Position position) {
      _currentPosition = position;

      // Get address for new position
      _getAddressFromCoordinates(position.latitude, position.longitude).then((
          _) {
        final locationData = {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracy': position.accuracy,
          'timestamp': position.timestamp.toIso8601String(),
          'address': _currentAddress ?? 'Address not found',
          'shareUrl': _generateShareUrl(position.latitude, position.longitude),
        };

        notifyListeners();

        // Callback for external handling
        if (onLocationUpdate != null) {
          onLocationUpdate(locationData);
        }
      });
    });
  }

  /// Stop location tracking
  void stopLocationTracking() {
    _positionStream?.cancel();
    _positionStream = null;
  }

  /// Get location for emergency (high priority)
  Future<Map<String, dynamic>?> getEmergencyLocation() async {
    try {
      _setLoading(true);

      // Use high accuracy and longer timeout for emergency
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
        timeLimit: const Duration(seconds: 15),
      );

      // Get address
      await _getAddressFromCoordinates(position.latitude, position.longitude);

      final emergencyLocationData = {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracy': position.accuracy,
        'timestamp': DateTime.now().toIso8601String(),
        'address': _currentAddress ?? 'Emergency location',
        'shareUrl': _generateShareUrl(position.latitude, position.longitude),
        'emergency': true,
        'priority': 'high',
      };

      debugPrint('LocationService: Emergency location obtained');
      return emergencyLocationData;
    } catch (e) {
      debugPrint('Error getting emergency location: $e');

      // Return last known location if available
      if (_currentPosition != null) {
        return {
          'latitude': _currentPosition!.latitude,
          'longitude': _currentPosition!.longitude,
          'accuracy': _currentPosition!.accuracy,
          'timestamp': DateTime.now().toIso8601String(),
          'address': _currentAddress ?? 'Last known location',
          'shareUrl': _generateShareUrl(
              _currentPosition!.latitude, _currentPosition!.longitude),
          'emergency': true,
          'priority': 'high',
          'lastKnown': true,
        };
      }

      _setError('Failed to get emergency location');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Generate location message for SMS
  String generateLocationMessage({
    required double latitude,
    required double longitude,
    String? address,
    bool isEmergency = false,
  }) {
    final shareUrl = _generateShareUrl(latitude, longitude);
    String message = '';

    if (isEmergency) {
      message = '🚨 EMERGENCY LOCATION\n';
    } else {
      message = '📍 Current Location\n';
    }

    message += 'Address: ${address ?? 'Not available'}\n';
    message += 'Coordinates: $latitude, $longitude\n';
    message += 'View on map: $shareUrl\n';
    message += 'Time: ${DateTime.now().toString()}\n';
    message += 'Sent via QRide Safety App';

    return message;
  }

  /// Request location permission (for settings)
  Future<bool> requestLocationPermission() async {
    try {
      final status = await Permission.location.request();
      _hasPermission = status.isGranted;

      if (!_hasPermission && status.isPermanentlyDenied) {
        _setError('Please enable location permission in app settings');
      }

      notifyListeners();
      return _hasPermission;
    } catch (e) {
      debugPrint('Error requesting location permission: $e');
      _setError('Failed to request location permission');
      return false;
    }
  }

  /// Open location settings
  Future<void> openLocationSettings() async {
    try {
      await openAppSettings();
    } catch (e) {
      debugPrint('Error opening location settings: $e');
    }
  }

  /// Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Set error message
  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }

  /// Clear error message
  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    stopLocationTracking();
    super.dispose();
  }
}