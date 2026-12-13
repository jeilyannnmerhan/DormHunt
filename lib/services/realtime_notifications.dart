import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme.dart';
import 'app_repository.dart';
import 'cloud_repository.dart';
import 'supabase_config.dart';

enum NoticeKind { message, reservation }

class RealtimeNotice {
  final NoticeKind kind;
  final String title;
  final String body;
  final String? conversationId;

  const RealtimeNotice({
    required this.kind,
    required this.title,
    required this.body,
    this.conversationId,
  });
}

/// Lightweight in-app real-time notification listener for chat messages and
/// reservation updates. Uses Supabase Realtime channels plus a light fallback
/// poll for reservations in case `public.reservations` is not yet in the
/// `supabase_realtime` publication.
class RealtimeNotifier {
  /// Set by the active chat screen so we don't pop a banner for the exact
  /// conversation the user is already reading.
  static String? activeConversationId;

  final bool isOwner;
  final void Function(RealtimeNotice notice) onNotify;
  final VoidCallback? onMessagesChanged;
  final VoidCallback? onReservationsChanged;

  RealtimeChannel? _channel;
  Timer? _resPollTimer;
  final Map<String, String> _knownResStatus = {};
  final Set<String> _seenKeys = {};
  bool _seeded = false;
  bool _disposed = false;

  RealtimeNotifier({
    required this.isOwner,
    required this.onNotify,
    this.onMessagesChanged,
    this.onReservationsChanged,
  });

  void start() {
    if (!AppRepository.isCloud) return;
    final uid = CloudRepository.userId;
    if (uid == null || uid.isEmpty) return;

    _seedReservations();

    final channelName =
        'dormhunt-notif-${isOwner ? 'owner' : 'student'}-${uid.substring(0, 8)}';
    _channel = SupabaseConfig.client
        .channel(channelName)
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) => _handleNewMessage(payload.newRecord, uid),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'reservations',
          callback: (payload) => _handleReservationInsert(payload.newRecord),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'reservations',
          callback: (payload) => _handleReservationUpdate(payload.newRecord),
        )
        .subscribe();

    // Light fallback poll so reservation alerts still fire even if
    // `public.reservations` has not been added to `supabase_realtime` yet.
    _resPollTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _pollReservations(),
    );
  }

  Future<void> _seedReservations() async {
    try {
      final list = await CloudRepository.reservations(owner: isOwner);
      if (_disposed) return;
      for (final r in list) {
        _knownResStatus[r.id] = r.status.toLowerCase();
      }
      _seeded = true;
    } catch (_) {
      _seeded = true;
    }
  }

  Future<void> _pollReservations() async {
    if (_disposed || !_seeded) return;
    try {
      final list = await CloudRepository.reservations(owner: isOwner);
      if (_disposed) return;
      for (final r in list) {
        final status = r.status.toLowerCase();
        final prev = _knownResStatus[r.id];
        if (prev == null) {
          _knownResStatus[r.id] = status;
          if (isOwner && status == 'pending') {
            final who = r.studentName.isNotEmpty ? r.studentName : 'A student';
            await _emitOnce(
              'res:${r.id}:pending',
              RealtimeNotice(
                kind: NoticeKind.reservation,
                title: 'New Reservation Request',
                body: '$who requested ${r.roomName} at ${r.dormName}',
              ),
            );
            onReservationsChanged?.call();
          }
        } else if (prev != status) {
          _knownResStatus[r.id] = status;
          await _notifyStatusChange(
            id: r.id,
            status: status,
            dormName: r.dormName,
            roomName: r.roomName,
            studentName: r.studentName,
          );
          onReservationsChanged?.call();
        }
      }
    } catch (_) {}
  }

  Future<void> _handleNewMessage(
      Map<String, dynamic> row, String myUid) async {
    if (_disposed) return;
    final senderId = row['sender_id'] as String? ?? '';
    if (senderId.isEmpty || senderId == myUid) return;

    final convId = row['conversation_id'] as String? ?? '';
    final msgId = row['id'] as String? ?? '${convId}_${row['created_at']}';
    final body = (row['body'] as String? ?? '').trim();

    onMessagesChanged?.call();

    if (convId.isNotEmpty && convId == activeConversationId) return;

    await _emitOnce(
      'msg:$msgId',
      RealtimeNotice(
        kind: NoticeKind.message,
        title: isOwner ? 'New Student Inquiry' : 'New Message',
        body: body.isNotEmpty ? body : 'You received a new message.',
        conversationId: convId.isNotEmpty ? convId : null,
      ),
    );
  }

  Future<void> _handleReservationInsert(Map<String, dynamic> row) async {
    if (_disposed || !isOwner) return;
    final id = row['id'] as String? ?? '';
    final status = (row['status'] as String? ?? 'pending').toLowerCase();
    if (id.isEmpty || status != 'pending') return;
    _knownResStatus[id] = status;
    final who = (row['student_name'] as String? ?? '').trim();
    final label = who.isNotEmpty ? who : 'A student';
    onReservationsChanged?.call();
    await _emitOnce(
      'res:$id:pending',
      RealtimeNotice(
        kind: NoticeKind.reservation,
        title: 'New Reservation Request',
        body: '$label submitted a new reservation request.',
      ),
    );
  }

  Future<void> _handleReservationUpdate(Map<String, dynamic> row) async {
    if (_disposed) return;
    final id = row['id'] as String? ?? '';
    final status = (row['status'] as String? ?? '').toLowerCase();
    if (id.isEmpty || status.isEmpty) return;
    if (_knownResStatus[id] == status) return;
    _knownResStatus[id] = status;
    onReservationsChanged?.call();
    await _notifyStatusChange(
      id: id,
      status: status,
      studentName: (row['student_name'] as String? ?? '').trim(),
    );
  }

  Future<void> _notifyStatusChange({
    required String id,
    required String status,
    String dormName = '',
    String roomName = '',
    String studentName = '',
  }) async {
    if (!isOwner && (status == 'approved' || status == 'declined')) {
      final approved = status == 'approved';
      final where = dormName.isNotEmpty
          ? ' for ${roomName.isNotEmpty ? '$roomName ($dormName)' : dormName}'
          : '';
      await _emitOnce(
        'res:$id:$status',
        RealtimeNotice(
          kind: NoticeKind.reservation,
          title: approved ? 'Reservation Approved!' : 'Reservation Declined',
          body: approved
              ? 'Your reservation$where was approved by the owner.'
              : 'Your reservation$where was declined.',
        ),
      );
    } else if (isOwner && status == 'cancelled') {
      final who = studentName.isNotEmpty ? studentName : 'A student';
      await _emitOnce(
        'res:$id:cancelled',
        RealtimeNotice(
          kind: NoticeKind.reservation,
          title: 'Reservation Cancelled',
          body: '$who cancelled their reservation request.',
        ),
      );
    }
  }

  Future<void> _emitOnce(String key, RealtimeNotice notice) async {
    if (_disposed || !_seenKeys.add(key)) return;
    final settings = await AppRepository.getSettings();
    if (_disposed || settings['push'] == false) return;
    onNotify(notice);
  }

  void dispose() {
    _disposed = true;
    _resPollTimer?.cancel();
    _resPollTimer = null;
    if (_channel != null) {
      SupabaseConfig.client.removeChannel(_channel!);
      _channel = null;
    }
  }
}

OverlayEntry? _activeBanner;
Timer? _bannerTimer;

/// Shows a sleek floating in-app notification banner at the top of the screen.
void showRealtimeBanner(
  BuildContext context,
  RealtimeNotice notice, {
  VoidCallback? onView,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _bannerTimer?.cancel();
  _activeBanner?.remove();
  _activeBanner = null;

  void dismiss() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
    _activeBanner?.remove();
    _activeBanner = null;
  }

  final isMsg = notice.kind == NoticeKind.message;
  final entry = OverlayEntry(
    builder: (ctx) {
      final pal = ctx.pal;
      return Positioned(
        top: MediaQuery.paddingOf(ctx).top + 12,
        left: 16,
        right: 16,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(16),
              color: pal.surface,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  dismiss();
                  onView?.call();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isMsg ? AppColors.blue : AppColors.yellow,
                      width: 1.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor:
                            isMsg ? AppColors.blue : AppColors.yellow,
                        child: Icon(
                          isMsg
                              ? Icons.chat_bubble_rounded
                              : Icons.event_available_rounded,
                          size: 20,
                          color: isMsg ? Colors.white : AppColors.ink,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              notice.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: bodyStyle(14,
                                  color: pal.ink, weight: FontWeight.w900),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              notice.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: bodyStyle(12.5,
                                  color: pal.muted, weight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      if (onView != null)
                        TextButton(
                          onPressed: () {
                            dismiss();
                            onView();
                          },
                          child: Text(
                            'View',
                            style: bodyStyle(13,
                                color: pal.accent, weight: FontWeight.w900),
                          ),
                        ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: dismiss,
                        icon: Icon(Icons.close, size: 18, color: pal.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  _activeBanner = entry;
  overlay.insert(entry);
  _bannerTimer = Timer(const Duration(seconds: 5), dismiss);
}
