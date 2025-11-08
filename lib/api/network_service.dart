import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'dart:async';

class NetworkService extends ChangeNotifier {
  static final NetworkService _instance = NetworkService._internal();

  factory NetworkService() => _instance;

  NetworkService._internal();

  final Connectivity _connectivity = Connectivity();
  final InternetConnectionChecker _internetChecker = InternetConnectionChecker();

  late StreamSubscription<ConnectivityResult> _connectivitySubscription;
  late StreamSubscription<InternetConnectionStatus> _internetSubscription;

  bool _isConnected = false;
  bool _hasInternetAccess = false;
  ConnectivityResult _connectionType = ConnectivityResult.none;

  // Getters
  bool get isConnected => _isConnected && _hasInternetAccess;

  bool get isOffline => !isConnected;

  bool get hasWifi => _connectionType == ConnectivityResult.wifi;

  bool get hasMobile => _connectionType == ConnectivityResult.mobile;

  ConnectivityResult get connectionType => _connectionType;

  // For backward compatibility
  List<ConnectivityResult> get connectionTypes => [_connectionType];

  // Callbacks for connectivity changes
  final List<VoidCallback> _onlineCallbacks = [];
  final List<VoidCallback> _offlineCallbacks = [];

  Future<void> initialize() async {
    await _checkInitialConnection();
    _startListening();
  }

  Future<void> _checkInitialConnection() async {
    try {
      _connectionType = await _connectivity.checkConnectivity();
      _isConnected = _connectionType != ConnectivityResult.none;

      if (_isConnected) {
        _hasInternetAccess = await _internetChecker.hasConnection;
      } else {
        _hasInternetAccess = false;
      }

      if (kDebugMode) {
        print(
            'NetworkService: Initial connection status - Connected: $_isConnected, Internet: $_hasInternetAccess, Type: $_connectionType');
      }

      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('NetworkService: Error checking initial connection: $e');
      }
      _isConnected = false;
      _hasInternetAccess = false;
      _connectionType = ConnectivityResult.none;
      notifyListeners();
    }
  }

  void _startListening() {
    // Listen to connectivity changes
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
          (ConnectivityResult result) async {
        _connectionType = result;
        _isConnected = _connectionType != ConnectivityResult.none;

        if (_isConnected) {
          // Double-check internet access
          _hasInternetAccess = await _internetChecker.hasConnection;
        } else {
          _hasInternetAccess = false;
        }

        if (kDebugMode) {
          print(
              'NetworkService: Connectivity changed - Connected: $_isConnected, Internet: $_hasInternetAccess, Type: $_connectionType');
        }

        _notifyConnectionChange();
        notifyListeners();
      },
    );

    // Listen to internet connection status
    _internetSubscription = _internetChecker.onStatusChange.listen(
          (InternetConnectionStatus status) {
        final hadInternetAccess = _hasInternetAccess;
        _hasInternetAccess = status == InternetConnectionStatus.connected;

        if (kDebugMode) {
          print(
              'NetworkService: Internet status changed - Has Internet: $_hasInternetAccess');
        }

        // Only notify if the overall connection status changed
        if (hadInternetAccess != _hasInternetAccess) {
          _notifyConnectionChange();
          notifyListeners();
        }
      },
    );
  }

  void _notifyConnectionChange() {
    if (isConnected) {
      // Notify all online callbacks
      for (final callback in _onlineCallbacks) {
        try {
          callback();
        } catch (e) {
          if (kDebugMode) {
            print('NetworkService: Error in online callback: $e');
          }
        }
      }
    } else {
      // Notify all offline callbacks
      for (final callback in _offlineCallbacks) {
        try {
          callback();
        } catch (e) {
          if (kDebugMode) {
            print('NetworkService: Error in offline callback: $e');
          }
        }
      }
    }
  }

  // Register callbacks for connection status changes
  void addOnlineCallback(VoidCallback callback) {
    _onlineCallbacks.add(callback);
  }

  void addOfflineCallback(VoidCallback callback) {
    _offlineCallbacks.add(callback);
  }

  void removeOnlineCallback(VoidCallback callback) {
    _onlineCallbacks.remove(callback);
  }

  void removeOfflineCallback(VoidCallback callback) {
    _offlineCallbacks.remove(callback);
  }

  // Force check connection status
  Future<bool> checkConnection() async {
    try {
      _connectionType = await _connectivity.checkConnectivity();
      _isConnected = _connectionType != ConnectivityResult.none;

      if (_isConnected) {
        _hasInternetAccess = await _internetChecker.hasConnection;
      } else {
        _hasInternetAccess = false;
      }

      notifyListeners();
      return isConnected;
    } catch (e) {
      if (kDebugMode) {
        print('NetworkService: Error checking connection: $e');
      }
      return false;
    }
  }

  // Get connection status as string for UI display
  String get connectionStatusText {
    if (isConnected) {
      if (_connectionType == ConnectivityResult.wifi) {
        return 'Connected via WiFi';
      } else if (_connectionType == ConnectivityResult.mobile) {
        return 'Connected via Mobile Data';
      } else if (_connectionType == ConnectivityResult.ethernet) {
        return 'Connected via Ethernet';
      } else if (_connectionType == ConnectivityResult.bluetooth) {
        return 'Connected via Bluetooth';
      } else {
        return 'Connected';
      }
    } else if (_isConnected && !_hasInternetAccess) {
      return 'No Internet Access';
    } else {
      return 'Offline';
    }
  }

  // Get connection quality indicator
  ConnectionQuality get connectionQuality {
    if (!isConnected) return ConnectionQuality.none;

    if (_connectionType == ConnectivityResult.ethernet) {
      return ConnectionQuality.excellent;
    } else if (_connectionType == ConnectivityResult.wifi) {
      return ConnectionQuality.good;
    } else if (_connectionType == ConnectivityResult.mobile) {
      return ConnectionQuality.fair;
    } else {
      return ConnectionQuality.poor;
    }
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _internetSubscription.cancel();
    _onlineCallbacks.clear();
    _offlineCallbacks.clear();
    super.dispose();
  }
}

enum ConnectionQuality {
  none,
  poor,
  fair,
  good,
  excellent,
}

extension ConnectionQualityExtension on ConnectionQuality {
  String get displayName {
    switch (this) {
      case ConnectionQuality.none:
        return 'No Connection';
      case ConnectionQuality.poor:
        return 'Poor';
      case ConnectionQuality.fair:
        return 'Fair';
      case ConnectionQuality.good:
        return 'Good';
      case ConnectionQuality.excellent:
        return 'Excellent';
    }
  }

  int get signalBars {
    switch (this) {
      case ConnectionQuality.none:
        return 0;
      case ConnectionQuality.poor:
        return 1;
      case ConnectionQuality.fair:
        return 2;
      case ConnectionQuality.good:
        return 3;
      case ConnectionQuality.excellent:
        return 4;
    }
  }
}