import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/dorm.dart';
import '../models/reservation.dart';
import 'supabase_config.dart';

/// One row in a chat list (student "Messages" tab or owner "Inquiries" tab).
class ChatSummary {
  final String conversationId;
  final String dormName;
  final String peerName;
  final String preview;
  final DateTime? lastAt;
  final bool unread;

  const ChatSummary({
    required this.conversationId,
    required this.dormName,
    required this.peerName,
    required this.preview,
    required this.lastAt,
    required this.unread,
  });

  String get initials {
    final parts = peerName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  String get timeLabel => CloudRepository.formatTime(lastAt);
}

class ChatMessage {
  final String id;
  final String senderId;
  final String body;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.body,
    required this.createdAt,
  });

  factory ChatMessage.fromRow(Map<String, dynamic> row) => ChatMessage(
        id: row['id'] as String,
        senderId: row['sender_id'] as String,
        body: row['body'] as String,
        createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      );
}

/// All Supabase calls live here. Screens never talk to Supabase directly;
/// they go through [AppRepository], which delegates to this class when
/// Supabase is configured.
class CloudRepository {
  CloudRepository._();

  static SupabaseClient get _db => SupabaseConfig.client;

  static String? get userId => _db.auth.currentUser?.id;

  static String? get userEmail => _db.auth.currentUser?.email;

  static String? get userName {
    final raw = _db.auth.currentUser?.userMetadata?['name'] as String?;
    final trimmed = raw?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static const _networkError =
      'Could not reach the server. Check your connection and try again.';

  // ---------------------------------------------------------------- auth

  static Future<String?> register({
    required String role,
    required String name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    try {
      final res = await _db.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'role': role, 'name': name.trim(), 'mobile': mobile.trim()},
      );
      // With "Confirm email" on, Supabase does not report a duplicate email as
      // an error: it returns a user with no identities instead.
      final identities = res.user?.identities;
      if (res.user != null && identities != null && identities.isEmpty) {
        return 'An account with this email already exists. Sign in instead.';
      }
      // With "Confirm email" enabled in Supabase there is no session yet.
      if (res.session == null) {
        return 'Account created. Check your email to confirm it, then sign in.';
      }
      // The login screen expects the user to sign in themselves.
      await _db.auth.signOut();
      return null;
    } on AuthException catch (e) {
      return friendlyAuthError(e.message);
    } on PostgrestException catch (e) {
      return _friendly(e);
    } catch (_) {
      return _networkError;
    }
  }

  /// Signs in and checks the account's role.
  /// Returns the profile on success, or an error message the user can act on
  /// (wrong password, email not confirmed, wrong role tab, no connection...).
  static Future<({Map<String, dynamic>? profile, String? error})> login({
    required String role,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _db.auth
          .signInWithPassword(email: email.trim(), password: password);
      final user = res.user;
      if (user == null) {
        return (profile: null, error: 'Wrong email or password.');
      }
      var profile = await _fetchProfile(user.id);
      // Accounts created before schema.sql was run have no profile row.
      // Create it from the sign-up details so they can still sign in.
      profile ??= await _createMissingProfile(user);
      if (profile == null) {
        await _db.auth.signOut();
        return (
          profile: null,
          error: 'Your account has no profile yet. Run supabase/schema.sql '
              'in the Supabase SQL Editor, then try again.',
        );
      }
      if (profile['role'] != role) {
        await _db.auth.signOut();
        final other = profile['role'] == 'owner' ? 'Dorm Owner' : 'Student';
        return (
          profile: null,
          error: 'This is a $other account. Switch to the $other tab to sign in.',
        );
      }
      return (profile: profile, error: null);
    } on AuthException catch (e) {
      return (profile: null, error: friendlyAuthError(e.message));
    } on PostgrestException catch (e) {
      try {
        await _db.auth.signOut();
      } catch (_) {}
      return (profile: null, error: _friendly(e));
    } catch (_) {
      return (profile: null, error: _networkError);
    }
  }

  /// Sets a new password for the signed-in (or recovering) user.
  static Future<String?> updatePassword(String password) async {
    try {
      await _db.auth.updateUser(UserAttributes(password: password));
      return null;
    } on AuthException catch (e) {
      return friendlyAuthError(e.message);
    } catch (_) {
      return _networkError;
    }
  }

  /// Turns Supabase Auth messages into plain instructions.
  static String friendlyAuthError(String message) {
    final m = message.toLowerCase();
    if (m.contains('invalid login credentials')) {
      return 'Wrong email or password.';
    }
    if (m.contains('email not confirmed')) {
      return 'Confirm your email first: open the link Supabase sent you, '
          'then sign in.';
    }
    if (m.contains('already registered') || m.contains('already exists')) {
      return 'An account with this email already exists. Sign in instead.';
    }
    if (m.contains('rate limit') || m.contains('too many')) {
      return 'Too many attempts. Wait a few minutes and try again.';
    }
    if (m.contains('should be different')) {
      return 'Your new password must be different from your old one.';
    }
    if (m.contains('session missing') ||
        m.contains('session_not_found') ||
        m.contains('expired') ||
        m.contains('invalid flow state')) {
      return 'This reset link has expired or was already used. Go back to '
          'sign in and request a new one.';
    }
    if (m.contains('weak password') || m.contains('password should be')) {
      return 'Choose a stronger password (at least 6 characters).';
    }
    if (m.contains('database error saving new user')) {
      return 'The server could not create your profile. Make sure '
          'supabase/schema.sql was run in the SQL Editor.';
    }
    if (m.contains('failed host lookup') ||
        m.contains('socketexception') ||
        m.contains('clientexception') ||
        m.contains('xmlhttprequest')) {
      return _networkError;
    }
    return message;
  }

  static Future<Map<String, dynamic>?> _createMissingProfile(User user) async {
    final meta = user.userMetadata ?? const <String, dynamic>{};
    try {
      return await _db
          .from('profiles')
          .insert({
            'id': user.id,
            'role': meta['role'] == 'owner' ? 'owner' : 'student',
            'name': (meta['name'] as String?) ?? '',
            'email': user.email ?? '',
            'mobile': (meta['mobile'] as String?) ?? '',
          })
          .select()
          .maybeSingle();
    } catch (_) {
      return null;
    }
  }

  static Future<void> signOut() => _db.auth.signOut();

  /// 'student' / 'owner' for the signed-in user, or null when signed out.
  static Future<String?> currentRole() async {
    final uid = userId;
    if (uid == null) return null;
    try {
      final profile = await _fetchProfile(uid);
      return profile?['role'] as String?;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> sendPasswordReset(String email) async {
    try {
      // On web the link comes back to this app, which then asks for the new
      // password. Add this URL under Authentication > URL Configuration >
      // Redirect URLs in Supabase.
      await _db.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: kIsWeb ? Uri.base.origin : null,
      );
      return null;
    } on AuthException catch (e) {
      return friendlyAuthError(e.message);
    } catch (_) {
      return _networkError;
    }
  }

  /// Checks the code from the password-reset email. On success Supabase
  /// opens a short recovery session, so [updatePassword] can set the new
  /// password next. Returns an error message or null.
  static Future<String?> verifyRecoveryCode(String email, String code) async {
    try {
      await _db.auth.verifyOTP(
        email: email.trim(),
        token: code.trim(),
        type: OtpType.recovery,
      );
      return null;
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('expired') ||
          m.contains('invalid') ||
          m.contains('otp') ||
          m.contains('token')) {
        return 'That code is wrong or has expired. Check the newest email, '
            'or send a new code.';
      }
      return friendlyAuthError(e.message);
    } catch (_) {
      return _networkError;
    }
  }

  // ------------------------------------------------------------- profile

  static Future<Map<String, dynamic>?> _fetchProfile(String uid) {
    return _db.from('profiles').select().eq('id', uid).maybeSingle();
  }

  static Future<Map<String, String>?> getProfile() async {
    final uid = userId;
    if (uid == null) return null;
    final p = await _fetchProfile(uid);
    final authEmail = userEmail ?? '';
    final metaName = userName ?? '';
    if (p == null) {
      return {
        'name': metaName,
        'email': authEmail,
        'mobile': (_db.auth.currentUser?.userMetadata?['mobile'] as String?) ?? '',
      };
    }
    final dbName = (p['name'] as String? ?? '').trim();
    final dbEmail = (p['email'] as String? ?? '').trim();
    return {
      'name': dbName.isNotEmpty ? dbName : metaName,
      'email': dbEmail.isNotEmpty ? dbEmail : authEmail,
      'mobile': p['mobile'] as String? ?? '',
    };
  }

  /// Saves name + mobile. A changed email goes through Supabase's
  /// confirmation flow, so it only takes effect after the user confirms it.
  static Future<String?> updateProfile({
    required String name,
    required String email,
    required String mobile,
  }) async {
    final uid = userId;
    if (uid == null) return 'You are signed out.';
    try {
      await _db
          .from('profiles')
          .update({'name': name, 'mobile': mobile}).eq('id', uid);
      final currentEmail = _db.auth.currentUser?.email;
      if (currentEmail != null &&
          email.trim().toLowerCase() != currentEmail.toLowerCase()) {
        await _db.auth.updateUser(UserAttributes(email: email.trim()));
        return 'Check your new email address to confirm the change.';
      }
      return null;
    } on AuthException catch (e) {
      return friendlyAuthError(e.message);
    } on PostgrestException catch (e) {
      return _friendly(e);
    } catch (_) {
      return _networkError;
    }
  }

  // --------------------------------------------------------------- dorms

  static const _dormSelect = '*, rooms(*)';

  static List<Dorm> _dorms(dynamic rows) => (rows as List<dynamic>)
      .map((r) => dormFromRow(Map<String, dynamic>.from(r as Map)))
      .toList();

  /// Every listing, for the student Explore tab.
  static Future<List<Dorm>> allDorms() async {
    final rows =
        await _db.from('dorms').select(_dormSelect).order('created_at');
    return _dorms(rows);
  }

  /// Only the signed-in owner's listings.
  static Future<List<Dorm>> myDorms() async {
    final uid = userId;
    if (uid == null) return [];
    final rows = await _db
        .from('dorms')
        .select(_dormSelect)
        .eq('owner_id', uid)
        .order('created_at');
    return _dorms(rows);
  }

  /// Inserts (no id) or updates (has id) a dorm and its rooms, then returns
  /// the fresh row so the caller gets real ids.
  static Future<Dorm> saveDorm(Dorm dorm) async {
    final uid = userId;
    if (uid == null) throw StateError('Not signed in');
    var dormId = dorm.id;
    if (dormId.isEmpty) {
      final row =
          await _db.from('dorms').insert(dorm.toRow(uid)).select('id').single();
      dormId = row['id'] as String;
    } else {
      await _db.from('dorms').update(dorm.toRow(uid)).eq('id', dormId);
    }
    // Remove rooms that were taken out in the editor, so they don't
    // reappear on the next load. Rooms with a new (empty) id are inserted
    // below; everything else listed here is kept.
    if (dorm.id.isNotEmpty) {
      final keepIds =
          dorm.rooms.map((r) => r.id).where((id) => id.isNotEmpty).toList();
      final removeQuery = _db.from('rooms').delete().eq('dorm_id', dormId);
      if (keepIds.isEmpty) {
        await removeQuery;
      } else {
        await removeQuery.not('id', 'in', keepIds);
      }
    }
    for (final room in dorm.rooms) {
      if (room.id.isEmpty) {
        await _db.from('rooms').insert(room.toRow(dormId));
      } else {
        await _db.from('rooms').update(room.toRow(dormId)).eq('id', room.id);
      }
    }
    final fresh =
        await _db.from('dorms').select(_dormSelect).eq('id', dormId).single();
    return dormFromRow(Map<String, dynamic>.from(fresh));
  }

  /// Uploads one dorm photo to the public `dorm-photos` Storage bucket
  /// (see supabase/storage.sql) under the signed-in owner's folder and
  /// returns its public URL.
  static Future<String> uploadDormPhoto(
    Uint8List bytes, {
    required String extension,
    required String contentType,
  }) async {
    final uid = userId;
    if (uid == null) throw StateError('Not signed in');
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$extension';
    await _db.storage.from('dorm-photos').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType),
        );
    return _db.storage.from('dorm-photos').getPublicUrl(path);
  }

  static Future<void> deleteDorm(String dormId) async {
    await _db.from('dorms').delete().eq('id', dormId);
  }

  /// Applies the owner's room editor values and derives slots/status.
  static Future<void> updateRoom(
    Room room, {
    String? name,
    required bool active,
    required int occupied,
    required int rate,
  }) async {
    final total = room.totalSlots;
    final occ = occupied.clamp(0, total);
    final available = active ? total - occ : 0;
    final status = available == 0
        ? 'full'
        : (available < total ? 'limited' : 'available');
    final trimmedName = name?.trim();
    await _db.from('rooms').update({
      if (trimmedName != null && trimmedName.isNotEmpty) 'name': trimmedName,
      'price': rate,
      'available_slots': available,
      'status': status,
    }).eq('id', room.id);
  }

  // --------------------------------------------------------------- saved

  static Future<List<String>> savedDormIds() async {
    final uid = userId;
    if (uid == null) return [];
    final rows =
        await _db.from('saved_dorms').select('dorm_id').eq('user_id', uid);
    return (rows as List<dynamic>)
        .map((r) => (r as Map)['dorm_id'] as String)
        .toList();
  }

  static Future<void> setSaved(String dormId, bool saved) async {
    final uid = userId;
    if (uid == null) return;
    if (saved) {
      await _db
          .from('saved_dorms')
          .upsert({'user_id': uid, 'dorm_id': dormId});
    } else {
      await _db
          .from('saved_dorms')
          .delete()
          .eq('user_id', uid)
          .eq('dorm_id', dormId);
    }
  }

  // ---------------------------------------------------------------- chat

  /// Reads the dorm's current owner id straight from the database.
  /// Sample dorms start with no owner and are handed to the first Dorm
  /// Owner account (see `supabase/schema.sql`), so a list loaded earlier
  /// can be out of date. Returns '' when the dorm still has no owner.
  static Future<String> currentOwnerId(String dormId) async {
    if (dormId.isEmpty) return '';
    final row = await _db
        .from('dorms')
        .select('owner_id')
        .eq('id', dormId)
        .maybeSingle();
    return row?['owner_id'] as String? ?? '';
  }

  /// Finds or creates the student's conversation with a dorm's owner.
  static Future<String> conversationFor(Dorm dorm) async {
    final uid = userId;
    if (uid == null) throw StateError('Not signed in');
    final existing = await _db
        .from('conversations')
        .select('id')
        .eq('dorm_id', dorm.id)
        .eq('student_id', uid)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;
    if (dorm.ownerId.isEmpty) {
      throw StateError('This listing has no owner account yet.');
    }
    if (dorm.ownerId == uid) {
      throw StateError('You cannot message yourself on your own listing.');
    }
    final profile = await _fetchProfile(uid);
    final rawName = (profile?['name'] as String? ?? '').trim();
    final fallbackName = userName ??
        ((userEmail ?? '').contains('@')
            ? userEmail!.split('@').first.trim()
            : '');
    final studentName = rawName.isNotEmpty ? rawName : fallbackName;
    try {
      final row = await _db
          .from('conversations')
          .insert({
            'dorm_id': dorm.id,
            'student_id': uid,
            'owner_id': dorm.ownerId,
            'student_name': studentName,
          })
          .select('id')
          .single();
      return row['id'] as String;
    } on PostgrestException catch (e) {
      // Double tap: the other request already created it.
      if (e.code != '23505') rethrow;
      final again = await _db
          .from('conversations')
          .select('id')
          .eq('dorm_id', dorm.id)
          .eq('student_id', uid)
          .single();
      return again['id'] as String;
    }
  }

  static Future<List<ChatMessage>> messages(String conversationId) async {
    final rows = await _db
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at');
    return (rows as List<dynamic>)
        .map((r) => ChatMessage.fromRow(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  /// Live updates: emits the full message list whenever it changes.
  static Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _db
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ChatMessage.fromRow).toList());
  }

  static Future<void> sendMessage(String conversationId, String body) async {
    final uid = userId;
    if (uid == null) throw StateError('Not signed in');
    await _db.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': uid,
      'body': body.trim(),
    });
  }

  /// Conversations that have at least one message, newest first.
  /// [owner] true  -> inquiries on the owner's dorms
  /// [owner] false -> the student's own conversations
  static Future<List<ChatSummary>> conversations({required bool owner}) async {
    final uid = userId;
    if (uid == null) return [];
    final rows = await _db
        .from('conversations')
        .select('id, student_name, owner_last_read_at, '
            'dorms(name, host_name), messages(body, sender_id, created_at)')
        .eq(owner ? 'owner_id' : 'student_id', uid);

    final out = <ChatSummary>[];
    for (final raw in rows as List<dynamic>) {
      final row = Map<String, dynamic>.from(raw as Map);
      final msgs = ((row['messages'] as List<dynamic>?) ?? const [])
          .map((m) => Map<String, dynamic>.from(m as Map))
          .toList()
        ..sort((a, b) =>
            (a['created_at'] as String).compareTo(b['created_at'] as String));
      if (msgs.isEmpty) continue;
      final last = msgs.last;
      final lastAt = DateTime.parse(last['created_at'] as String).toLocal();
      final dorm = Map<String, dynamic>.from((row['dorms'] as Map?) ?? {});
      final readAtRaw = row['owner_last_read_at'] as String?;
      final readAt =
          readAtRaw == null ? null : DateTime.parse(readAtRaw).toLocal();
      final unread = owner &&
          last['sender_id'] != uid &&
          (readAt == null || lastAt.isAfter(readAt));
      final studentName = (row['student_name'] as String? ?? '').trim();
      final hostName = (dorm['host_name'] as String? ?? '').trim();
      out.add(ChatSummary(
        conversationId: row['id'] as String,
        dormName: dorm['name'] as String? ?? '',
        peerName: owner
            ? (studentName.isNotEmpty ? studentName : 'Student')
            : (hostName.isNotEmpty ? hostName : 'Dorm Owner'),
        preview: last['body'] as String,
        lastAt: lastAt,
        unread: unread,
      ));
    }
    out.sort((a, b) => (b.lastAt ?? DateTime(0)).compareTo(a.lastAt ?? DateTime(0)));
    return out;
  }

  static Future<void> markRead(String conversationId) async {
    await _db
        .from('conversations')
        .update({'owner_last_read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', conversationId);
  }

  // -------------------------------------------------------- reservations

  static const _reservationSelect =
      'id, dorm_id, room_id, status, note, move_in_date, created_at, '
      'student_name, dorms(name), rooms(name)';

  /// Sends a reservation request. Returns an error message or null.
  /// The database sets status, student_name and timestamps itself.
  static Future<String?> createReservation({
    required Dorm dorm,
    required Room room,
    DateTime? moveInDate,
    String note = '',
  }) async {
    final uid = userId;
    if (uid == null) return 'You are signed out.';
    if (dorm.id.isEmpty || room.id.isEmpty) {
      return 'This listing can\'t take reservations yet.';
    }
    try {
      await _db.from('reservations').insert({
        'student_id': uid,
        'dorm_id': dorm.id,
        'room_id': room.id,
        'note': note.trim(),
        if (moveInDate != null) 'move_in_date': _dateOnly(moveInDate),
      });
      return null;
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        return 'You already have an open reservation for this room.';
      }
      return _friendly(e);
    } catch (_) {
      return _networkError;
    }
  }

  /// Student: their own requests. Owner: requests for their dorms
  /// (row-level security decides which rows come back). Newest first.
  static Future<List<Reservation>> reservations({required bool owner}) async {
    final uid = userId;
    if (uid == null) return [];
    var query = _db.from('reservations').select(_reservationSelect);
    if (!owner) query = query.eq('student_id', uid);
    final rows = await query.order('created_at', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => Reservation.fromRow(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  /// Approve / decline / cancel. Returns an error message or null.
  /// Approving takes a slot from the room; the database does that too.
  static Future<String?> setReservationStatus(
      String reservationId, String status) async {
    try {
      await _db
          .from('reservations')
          .update({'status': status}).eq('id', reservationId);
      return null;
    } on PostgrestException catch (e) {
      return _friendly(e);
    } catch (_) {
      return _networkError;
    }
  }

  static String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Messages raised by our own SQL triggers are written for users
  /// (code P0001). Common setup problems get a hint; anything else gets a
  /// generic message with the error code so it can be looked up.
  static String _friendly(PostgrestException e) => friendlyDbError(e.code, e.message);

  static String friendlyDbError(String? code, String message) {
    switch (code) {
      case 'P0001':
        return message;
      case '42501':
        return 'You don\'t have permission to do that with this account.';
      case '42P01':
      case 'PGRST205':
        return 'The database tables are missing. Run supabase/schema.sql in '
            'the Supabase SQL Editor.';
      case '42703':
      case 'PGRST204':
        return 'The database is out of date. Re-run supabase/schema.sql in '
            'the Supabase SQL Editor.';
      case '23505':
        return 'That already exists.';
      case '23514':
        return 'Some values are not allowed (check prices and slot numbers).';
    }
    return 'Something went wrong (${code ?? 'unknown'}). Please try again.';
  }

  /// Short, user-facing text for any error thrown by the calls above.
  static String describe(Object error) {
    if (error is PostgrestException) return _friendly(error);
    if (error is AuthException) return friendlyAuthError(error.message);
    if (error is StateError) return error.message;
    if (error is StorageException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('bucket not found')) {
        return 'Photo storage is not set up yet. Run supabase/storage.sql '
            'in the Supabase SQL Editor.';
      }
      if (msg.contains('row-level security') || msg.contains('unauthorized')) {
        return 'You don\'t have permission to upload photos with this account.';
      }
      return 'Could not upload the photo. Please try again.';
    }
    return _networkError;
  }

  // -------------------------------------------------------------- helpers

  static String formatTime(DateTime? t) {
    if (t == null) return '';
    final now = DateTime.now();
    if (t.year == now.year && t.month == now.month && t.day == now.day) {
      final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
      final m = t.minute.toString().padLeft(2, '0');
      return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
    }
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[t.month - 1]} ${t.day}';
  }
}
