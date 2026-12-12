import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/dorm.dart';
import '../models/reservation.dart';
import 'cloud_repository.dart';
import 'supabase_config.dart';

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

  /// True when Supabase keys were supplied. Otherwise the app runs in the
  /// original on-device demo mode (also what widget tests use).
  static bool get isCloud => SupabaseConfig.enabled;

  /// Part of [email] before `@`, or empty string if missing.
  static String emailPrefix(String? email) {
    final trimmed = (email ?? '').trim();
    if (trimmed.isEmpty) return '';
    final at = trimmed.indexOf('@');
    return (at > 0 ? trimmed.substring(0, at) : trimmed).trim();
  }

  /// First name for the home-screen greeting, falling back to the email
  /// prefix before `@`, or `'there'` if both are empty.
  static String greetingName({String? name, String? email}) {
    final trimmedName = (name ?? '').trim();
    if (trimmedName.isNotEmpty) {
      return trimmedName.split(RegExp(r'\s+')).first;
    }
    final prefix = emailPrefix(email);
    if (prefix.isNotEmpty) return prefix;
    return 'there';
  }

  /// Display name for profile screens: [name] when present, otherwise the
  /// email prefix before `@`.
  static String displayName({String? name, String? email}) {
    final trimmedName = (name ?? '').trim();
    if (trimmedName.isNotEmpty) return trimmedName;
    return emailPrefix(email);
  }

  /// One- or two-letter avatar initials from [name], falling back to [email].
  static String initialsFor({String? name, String? email}) {
    final source = displayName(name: name, email: email);
    final parts = source
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  static Future<List<String>> getSavedDorms() async {
    if (isCloud) {
      try {
        return await CloudRepository.savedDormIds();
      } catch (_) {
        return [];
      }
    }
    final prefs = await _prefs;
    return prefs.getStringList(_savedDorms) ??
        const ['Happy House Dorm'];
  }

  /// Cloud: save/unsave one dorm by id. Returns an error message or null.
  static Future<String?> setDormSaved(String dormId, bool saved) async {
    try {
      await CloudRepository.setSaved(dormId, saved);
      return null;
    } catch (_) {
      return 'Could not update saved dorms. Check your connection.';
    }
  }

  static Future<void> setSavedDorms(List<String> names) async {
    final prefs = await _prefs;
    await prefs.setStringList(_savedDorms, names);
  }

  static Future<String?> getActiveRole() async {
    if (isCloud) return CloudRepository.currentRole();
    final prefs = await _prefs;
    return prefs.getString(_activeRole);
  }

  static Future<void> setActiveRole(String? role) async {
    if (isCloud) {
      // The Supabase session is the source of truth; only logout needs action.
      // signOut clears the local session even when the server can't be reached,
      // so never let a network error keep the user stuck signed in.
      if (role == null) {
        try {
          await CloudRepository.signOut();
        } catch (_) {}
      }
      return;
    }
    final prefs = await _prefs;
    if (role == null) {
      await prefs.remove(_activeRole);
    } else {
      await prefs.setString(_activeRole, role);
    }
  }

  static Future<Map<String, String>> getProfile(bool owner) async {
    if (isCloud) {
      // Never show the local demo names for a real account.
      try {
        final profile = await CloudRepository.getProfile();
        if (profile != null) return profile;
      } catch (_) {}
      return {'name': '', 'email': '', 'mobile': ''};
    }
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

  /// Returns an error/info message (cloud mode) or null on success.
  static Future<String?> setProfile(
    bool owner, {
    required String name,
    required String email,
    required String mobile,
  }) async {
    if (isCloud) {
      return CloudRepository.updateProfile(
          name: name, email: email, mobile: mobile);
    }
    final prefs = await _prefs;
    await prefs.setString(owner ? _ownerName : _studentName, name);
    await prefs.setString(owner ? _ownerEmail : _studentEmail, email);
    await prefs.setString(owner ? _ownerMobile : _studentMobile, mobile);
    return null;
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
    if (isCloud) return;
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
    if (isCloud) {
      return CloudRepository.register(
        role: role,
        name: name,
        email: email,
        mobile: mobile,
        password: password,
      );
    }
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

  /// Returns the account on success, or an error message to show.
  static Future<({Map<String, dynamic>? account, String? error})> loginAccount({
    required String role,
    required String email,
    required String password,
  }) async {
    if (isCloud) {
      final result =
          await CloudRepository.login(role: role, email: email, password: password);
      return (account: result.profile, error: result.error);
    }
    final local = await _localLogin(role: role, email: email, password: password);
    return (
      account: local,
      error: local == null ? 'Invalid email, password, or role' : null,
    );
  }

  static Future<Map<String, dynamic>?> _localLogin({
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

  /// Cloud: sets a new password after the reset link. Error message or null.
  static Future<String?> updatePassword(String password) =>
      CloudRepository.updatePassword(password);

  /// Cloud: emails a reset link. Returns an error message or null.
  static Future<String?> sendPasswordReset(String email) =>
      CloudRepository.sendPasswordReset(email);

  /// Cloud: checks the 6-digit code from the reset email. Error or null.
  static Future<String?> verifyRecoveryCode(String email, String code) =>
      CloudRepository.verifyRecoveryCode(email, code);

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

  /// Every listing students can browse. Cloud: all rows in `dorms`
  /// (falls back to the bundled samples if the server is unreachable).
  /// Cloud: throws when the server can't be reached, so the screen can show
  /// an error with a retry button (it used to show fake sample dorms that
  /// could not be saved, messaged or reserved).
  static Future<List<Dorm>> getAllDorms() async {
    if (isCloud) return CloudRepository.allDorms();
    return [...await getProperties(), ...sampleDorms];
  }

  /// Cloud: insert/update one property (and its rooms). Returns the saved
  /// dorm with real ids. Throws on failure so the caller can show an error.
  static Future<Dorm> saveProperty(Dorm dorm) => CloudRepository.saveDorm(dorm);

  /// Stores a picked dorm photo and returns the value for `Dorm.image`.
  /// Cloud: uploads to Supabase Storage and returns the public URL.
  /// Local demo mode: returns a small base64 data URI.
  static Future<String> uploadPropertyPhoto(
    Uint8List bytes, {
    required String extension,
    required String contentType,
  }) async {
    if (isCloud) {
      return CloudRepository.uploadDormPhoto(
        bytes,
        extension: extension,
        contentType: contentType,
      );
    }
    if (bytes.length > 700 * 1024) {
      throw StateError('Demo mode can only keep photos under 700 KB. '
          'Choose a smaller photo or sign in with Supabase.');
    }
    return 'data:$contentType;base64,${base64Encode(bytes)}';
  }

  static Future<void> deleteProperty(Dorm dorm) async {
    if (dorm.id.isNotEmpty) await CloudRepository.deleteDorm(dorm.id);
  }

  /// Cloud: apply the owner's room editor values. Throws on failure.
  static Future<void> updateRoom(
    Room room, {
    String? name,
    required bool active,
    required int occupied,
    required int rate,
  }) =>
      CloudRepository.updateRoom(room,
          name: name, active: active, occupied: occupied, rate: rate);

  /// The signed-in owner's properties (cloud) or the on-device list (local).
  /// Cloud: throws on failure (it used to look like "No properties yet").
  static Future<List<Dorm>> getProperties() async {
    if (isCloud) return CloudRepository.myDorms();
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

  static Future<List<String>> getReadInquiries() async {
    final prefs = await _prefs;
    return prefs.getStringList(_readInquiries) ?? const [];
  }

  static Future<void> setReadInquiries(List<String> names) async {
    final prefs = await _prefs;
    await prefs.setStringList(_readInquiries, names);
  }

  // ------------------------------------------------------- reservations

  static Future<List<Reservation>> _localReservations() async {
    final prefs = await _prefs;
    final encoded = prefs.getString(_reservations);
    if (encoded == null) return [];
    return (jsonDecode(encoded) as List<dynamic>)
        .map((item) =>
            Reservation.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  static Future<void> _saveLocalReservations(List<Reservation> items) async {
    final prefs = await _prefs;
    await prefs.setString(
        _reservations, jsonEncode(items.map((r) => r.toJson()).toList()));
  }

  /// Student: own requests. Owner: requests for their dorms.
  /// Local demo mode keeps one shared list on the device. Newest first.
  static Future<List<Reservation>> getReservations({required bool owner}) async {
    if (isCloud) return CloudRepository.reservations(owner: owner);
    final items = await _localReservations();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  /// Sends a reservation request. Returns an error message or null.
  static Future<String?> reserveRoom({
    required Dorm dorm,
    required Room room,
    DateTime? moveInDate,
    String note = '',
  }) async {
    if (isCloud) {
      return CloudRepository.createReservation(
          dorm: dorm, room: room, moveInDate: moveInDate, note: note);
    }
    if (room.status == RoomStatus.full || room.availableSlots <= 0) {
      return 'This room is already full.';
    }
    final items = await _localReservations();
    final duplicate = items.any((r) =>
        r.isOpen && r.dormName == dorm.name && r.roomName == room.name);
    if (duplicate) return 'You already have an open reservation for this room.';
    final profile = await getProfile(false);
    final now = DateTime.now();
    items.add(Reservation(
      id: now.microsecondsSinceEpoch.toString(),
      dormId: dorm.key,
      dormName: dorm.name,
      roomId: room.id,
      roomName: room.name,
      studentName: profile['name'] ?? '',
      status: ReservationStatus.pending,
      note: note.trim(),
      moveInDate: moveInDate,
      createdAt: now,
    ));
    await _saveLocalReservations(items);
    return null;
  }

  /// Approve / decline / cancel. Returns an error message or null.
  static Future<String?> setReservationStatus(
      Reservation reservation, String status) async {
    if (isCloud) {
      return CloudRepository.setReservationStatus(reservation.id, status);
    }
    final items = await _localReservations();
    final index = items.indexWhere((r) => r.id == reservation.id);
    if (index < 0) return 'This reservation no longer exists.';
    items[index] = items[index].copyWith(status: status);
    await _saveLocalReservations(items);
    return null;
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
