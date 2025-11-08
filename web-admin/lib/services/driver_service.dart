import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/driver.dart';

class DriverService extends ChangeNotifier {
  static final DriverService _instance = DriverService._internal();

  factory DriverService() => _instance;

  DriverService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _drivers = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _isOnline = false;
  DateTime? _lastSyncTime; // 🔥 FIX: Add missing lastSyncTime

  List<Map<String, dynamic>> get drivers => _drivers;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isOnline => _isOnline;
  int get totalDrivers => _drivers.length;

  int get activeDrivers =>
      _drivers.where((driver) => driver['isActive'] == true).length;

  DateTime? get lastSyncTime => _lastSyncTime; // 🔥 FIX: Add missing getter

  Future<void> loadDrivers() async {
    try {
      _isLoading = true;
      _isOnline = true;
      notifyListeners();

      final snapshot = await _firestore.collection('drivers').get();
      _drivers = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      _lastSyncTime = DateTime.now(); // 🔥 FIX: Set sync time
      debugPrint('✅ Loaded ${_drivers.length} drivers');
    } catch (e) {
      _errorMessage = 'Failed to load drivers: $e';
      _isOnline = false;
      debugPrint('❌ Driver loading error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addDriver(Map<String, dynamic> driverData) async {
    try {
      await _firestore.collection('drivers').add(driverData);
      await loadDrivers(); // Reload the list
      debugPrint('✅ Driver added successfully');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add driver: $e';
      debugPrint('❌ Add driver error: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateDriver(Driver driver) async {
    try {
      await _firestore
          .collection('drivers')
          .doc(driver.id)
          .update(driver.toFirestore());
      await loadDrivers(); // Reload the list
      debugPrint('✅ Driver updated successfully');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update driver: $e';
      debugPrint('❌ Update driver error: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteDriver(String driverId) async {
    try {
      await _firestore.collection('drivers').doc(driverId).delete();
      await loadDrivers(); // Reload the list
      debugPrint('✅ Driver deleted successfully');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete driver: $e';
      debugPrint('❌ Delete driver error: $e');
      notifyListeners();
      return false;
    }
  }
}