import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification_service.dart';

class AppPreferenceService extends ChangeNotifier {
  AppPreferenceService._();

  static final AppPreferenceService instance = AppPreferenceService._();

  static const _notificationsKey = 'notifications_enabled';
  static const _soundKey = 'sound_enabled';
  static const _vibrationKey = 'vibration_enabled';

  SharedPreferences? _preferences;

  bool _notificationsEnabled = true;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;

  bool get notificationsEnabled => _notificationsEnabled;
  bool get soundEnabled => _soundEnabled;
  bool get vibrationEnabled => _vibrationEnabled;

  Future<void> initialize(SharedPreferences preferences) async {
    _preferences = preferences;
    _notificationsEnabled = preferences.getBool(_notificationsKey) ?? true;
    _soundEnabled = preferences.getBool(_soundKey) ?? true;
    _vibrationEnabled = preferences.getBool(_vibrationKey) ?? true;
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
    notifyListeners();
    await _preferences?.setBool(_notificationsKey, value);
    if (!value) {
      await NotificationService.instance.cancelAllScheduledNotifications();
    }
  }

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    notifyListeners();
    await _preferences?.setBool(_soundKey, value);
  }

  Future<void> setVibrationEnabled(bool value) async {
    _vibrationEnabled = value;
    notifyListeners();
    await _preferences?.setBool(_vibrationKey, value);
  }
}
