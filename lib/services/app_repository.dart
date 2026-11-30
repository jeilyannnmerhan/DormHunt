import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/dorm.dart';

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
  static const _accounts = 'local_accounts';
  static const _properties = 'local_properties';
  static const _reservations = 'local_reservations';
  static const _readInquiries = 'read_inquiries';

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

  static Future<Map<String, dynamic>> getRoomDetails(String roomName) async {
    final prefs = await _prefs;
    final encoded = prefs.getString('room_details:$roomName');
    if (encoded == null) return {};
    return Map<String, dynamic>.from(jsonDecode(encoded) as Map);
  }

  static Future<void> setRoomDetails(
    String roomName, {
    required int occupied,
    required int rate,
  }) async {
    final prefs = await _prefs;
    await prefs.setString(
      'room_details:$roomName',
      jsonEncode({'occupied': occupied, 'rate': rate}),
    );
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

  static String hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  static Future<void> ensureDemoAccounts() async {
    final prefs = await _prefs;
    if (prefs.getString(_accounts) != null) return;
    await prefs.setString(_accounts, jsonEncode([
      {
        'role': 'student',
        'name': 'Jeily Ann Merhan',
        'email': 'student@example.com',
        'mobile': '0912 - 345 - 6789',
        'passwordHash': hashPassword('123456'),
      },
      {
        'role': 'owner',
        'name': 'Edmar Visto',
        'email': 'owner@example.com',
        'mobile': '0912 - 345 - 6789',
        'passwordHash': hashPassword('123456'),
      },
    ]));
  }

  static Future<String?> registerAccount({
    required String role,
    required String name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final prefs = await _prefs;
    final normalizedEmail = email.trim().toLowerCase();
    final accounts = jsonDecode(prefs.getString(_accounts) ?? '[]') as List<dynamic>;
    final exists = accounts.any((item) {
      final account = item as Map<String, dynamic>;
      return (account['email'] as String).toLowerCase() == normalizedEmail;
    });
    if (exists) return 'An account with this email already exists';

    accounts.add({
      'role': role,
      'name': name.trim(),
      'email': normalizedEmail,
      'mobile': mobile.trim(),
      'passwordHash': hashPassword(password),
    });
    await prefs.setString(_accounts, jsonEncode(accounts));
    await setProfile(role == 'owner',
        name: name.trim(), email: normalizedEmail, mobile: mobile.trim());
    return null;
  }

  static Future<Map<String, dynamic>?> loginAccount({
    required String role,
    required String email,
    required String password,
  }) async {
    final prefs = await _prefs;
    final accounts = jsonDecode(prefs.getString(_accounts) ?? '[]') as List<dynamic>;
    for (final item in accounts) {
      final account = item as Map<String, dynamic>;
      if ((account['email'] as String).toLowerCase() == email.trim().toLowerCase() &&
          account['role'] == role &&
          account['passwordHash'] == hashPassword(password)) {
        return Map<String, dynamic>.from(account);
      }
    }
    return null;
  }

  static Future<bool> resetLocalPassword({
    required String role,
    required String email,
    required String newPassword,
  }) async {
    final prefs = await _prefs;
    final accounts = jsonDecode(prefs.getString(_accounts) ?? '[]') as List<dynamic>;
    var updated = false;
    for (var i = 0; i < accounts.length; i++) {
      final account = accounts[i] as Map<String, dynamic>;
      if (account['role'] == role &&
          (account['email'] as String).toLowerCase() == email.trim().toLowerCase()) {
        account['passwordHash'] = hashPassword(newPassword);
        accounts[i] = account;
        updated = true;
        break;
      }
    }
    if (updated) await prefs.setString(_accounts, jsonEncode(accounts));
    return updated;
  }

  static Future<List<Dorm>> getProperties() async {
    final prefs = await _prefs;
    final encoded = prefs.getString(_properties);
    if (encoded == null) return [];
    final items = jsonDecode(encoded) as List<dynamic>;
    return items
        .map((item) => Dorm.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<void> setProperties(List<Dorm> properties) async {
    final prefs = await _prefs;
    await prefs.setString(
      _properties,
      jsonEncode(properties.map((property) => property.toJson()).toList()),
    );
  }

  static Future<List<Map<String, dynamic>>> getReservations() async {
    final prefs = await _prefs;
    final encoded = prefs.getString(_reservations);
    if (encoded == null) return [];
    return (jsonDecode(encoded) as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  static Future<List<String>> getReadInquiries() async {
    final prefs = await _prefs;
    return prefs.getStringList(_readInquiries) ?? const [];
  }

  static Future<void> setReadInquiries(List<String> names) async {
    final prefs = await _prefs;
    await prefs.setStringList(_readInquiries, names);
  }

  static Future<void> addReservation({
    required String dormName,
    required String roomName,
  }) async {
    final prefs = await _prefs;
    final reservations = await getReservations();
    reservations.add({
      'dormName': dormName,
      'roomName': roomName,
      'status': 'Pending',
      'createdAt': DateTime.now().toIso8601String(),
    });
    await prefs.setString(_reservations, jsonEncode(reservations));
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
