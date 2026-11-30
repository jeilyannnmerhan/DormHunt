import 'package:shared_preferences/shared_preferences.dart';

class AppRepository {
  AppRepository._();

  static const _savedDorms = 'saved_dorms';
  static const _activeRole = 'active_role';
  static const _studentName = 'student_name';
  static const _studentEmail = 'student_email';
  static const _studentMobile = 'student_mobile';
  static const _ownerName = 'owner_name';
  static const _ownerEmail = 'owner_email';
  static const _ownerMobile = 'owner_mobile';
  static const _roomStatusPrefix = 'room_status:';
  static const _chatPrefix = 'chat:';
  static const _pushNotifications = 'settings_push_notifications';
  static const _emailAlerts = 'settings_email_alerts';
  static const _locationServices = 'settings_location_services';
  static const _darkMode = 'settings_dark_mode';

  static Future<SharedPreferences> get _prefs =>
      SharedPreferences.getInstance();

  static Future<List<String>> getSavedDorms() async {
    final prefs = await _prefs;
    return prefs.getStringList(_savedDorms) ??
        const ['Happy House Dorm'];
  }

  static Future<void> setSavedDorms(List<String> names) async {
    final prefs = await _prefs;
    await prefs.setStringList(_savedDorms, names);
  }

  static Future<String?> getActiveRole() async {
    final prefs = await _prefs;
    return prefs.getString(_activeRole);
  }

  static Future<void> setActiveRole(String? role) async {
    final prefs = await _prefs;
    if (role == null) {
      await prefs.remove(_activeRole);
    } else {
      await prefs.setString(_activeRole, role);
    }
  }

  static Future<Map<String, String>> getProfile(bool owner) async {
    final prefs = await _prefs;
    return {
      'name': prefs.getString(owner ? _ownerName : _studentName) ??
          (owner ? 'Kate Nicole Hepuller' : 'Jeily Ann Merhan'),
      'email': prefs.getString(owner ? _ownerEmail : _studentEmail) ??
          (owner ? 'katenicole@gmail.com' : 'jeilyann@gmail.com'),
      'mobile': prefs.getString(owner ? _ownerMobile : _studentMobile) ??
          '0912 - 345 - 6789',
    };
  }

  static Future<void> setProfile(
    bool owner, {
    required String name,
    required String email,
    required String mobile,
  }) async {
    final prefs = await _prefs;
    await prefs.setString(owner ? _ownerName : _studentName, name);
    await prefs.setString(owner ? _ownerEmail : _studentEmail, email);
    await prefs.setString(owner ? _ownerMobile : _studentMobile, mobile);
  }

  static Future<String?> getRoomStatus(String roomName) async {
    final prefs = await _prefs;
    return prefs.getString('$_roomStatusPrefix$roomName');
  }

  static Future<void> setRoomStatus(String roomName, String status) async {
    final prefs = await _prefs;
    await prefs.setString('$_roomStatusPrefix$roomName', status);
  }

  static Future<List<String>> getChat(String peerName) async {
    final prefs = await _prefs;
    return prefs.getStringList('$_chatPrefix$peerName') ??
        const ['Message...'];
  }

  static Future<void> setChat(String peerName, List<String> messages) async {
    final prefs = await _prefs;
    await prefs.setStringList('$_chatPrefix$peerName', messages);
  }

  static Future<Map<String, bool>> getSettings() async {
    final prefs = await _prefs;
    return {
      'push': prefs.getBool(_pushNotifications) ?? true,
      'email': prefs.getBool(_emailAlerts) ?? true,
      'location': prefs.getBool(_locationServices) ?? true,
      'dark': prefs.getBool(_darkMode) ?? false,
    };
  }

  static Future<void> setSetting(String key, bool value) async {
    final prefs = await _prefs;
    switch (key) {
      case 'push':
        await prefs.setBool(_pushNotifications, value);
      case 'email':
        await prefs.setBool(_emailAlerts, value);
      case 'location':
        await prefs.setBool(_locationServices, value);
      case 'dark':
        await prefs.setBool(_darkMode, value);
    }
  }
}
