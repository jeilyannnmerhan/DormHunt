import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/dorm.dart';
import '../services/app_repository.dart';
import '../services/cloud_repository.dart';
import '../theme.dart';
import '../widgets/dorm_image.dart';
import 'student_shell_screen.dart' show StudentChatScreen;

class DormDetailScreen extends StatelessWidget {
  final Dorm dorm;
  const DormDetailScreen({super.key, required this.dorm});

  bool get _hasCloudOwner =>
      !AppRepository.isCloud || (dorm.id.isNotEmpty && dorm.ownerId.isNotEmpty);

  bool get _isOwnListing =>
      AppRepository.isCloud &&
          dorm.ownerId.isNotEmpty &&
          dorm.ownerId == CloudRepository.userId;

  bool get _canTakeReservations => _hasCloudOwner && !_isOwnListing;

  String? get _unavailableReason {
    if (!AppRepository.isCloud) return null;
    if (dorm.id.isEmpty || dorm.ownerId.isEmpty) {
      return 'Sample listing — messages and reservations open as soon as a Dorm Owner account is registered.';
    }
    if (_isOwnListing) {
      return 'This is your own listing.';
    }
    return null;
  }

  Future<void> _message(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    if (AppRepository.isCloud) {
      try {
        // Sample dorms get an owner after the list was loaded, so check the
        // database before saying messaging isn't available.
        var target = dorm;
        if (target.id.isNotEmpty && target.ownerId.isEmpty) {
          final ownerId = await CloudRepository.currentOwnerId(target.id);
          if (ownerId.isNotEmpty) target = target.copyWith(ownerId: ownerId);
        }
        if (target.id.isEmpty || target.ownerId.isEmpty) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'This sample listing has no Dorm Owner account yet. '
                'Messaging opens once an owner signs up.',
              ),
            ),
          );
          return;
        }
        if (target.ownerId == CloudRepository.userId) {
          messenger.showSnackBar(
            const SnackBar(content: Text('This is your own listing.')),
          );
          return;
        }
        final conversationId = await CloudRepository.conversationFor(target);
        await navigator.push(
          MaterialPageRoute(
            builder: (_) => StudentChatScreen(
              peerName: dorm.hostName,
              conversationId: conversationId,
              subtitle: dorm.name,
            ),
          ),
        );
      } catch (e) {
        messenger.showSnackBar(
          SnackBar(
              content: Text(
                  'Could not open chat. ${CloudRepository.describe(e)}')),
        );
      }
      return;
    }

    await navigator.push(
      MaterialPageRoute(builder: (_) => ChatScreen(dorm: dorm)),
    );
  }

  Future<void> _reserve(BuildContext context, Room room) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!_canTakeReservations) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _unavailableReason ?? 'This listing cannot take reservations.',
          ),
        ),
      );
      return;
    }
    final request = await showModalBottomSheet<_ReserveRequest>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.pal.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReserveSheet(dorm: dorm, room: room),
    );
    if (request == null) return;
    String? problem;
    try {
      problem = await AppRepository.reserveRoom(
        dorm: dorm,
        room: room,
        moveInDate: request.moveInDate,
        note: request.note,
      );
    } catch (e) {
      problem = CloudRepository.describe(e);
    }
    messenger.showSnackBar(SnackBar(
      content: Text(
          problem ?? 'Request sent. Track it under Reservations in the menu.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final s = scaleOf(context);
    return Scaffold(
      backgroundColor: context.pal.bg,
      body: SafeArea(
        child: wide ? _wide(context, s) : _narrow(context, s),
      ),
    );
  }

  // ---------- Mobile (Draggable details sheet over hero image) ----------
  Widget _narrow(BuildContext context, double s) {
    return Stack(
      children: [
        // Top Hero Photo
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 310 * s,
          child: DormImage(dorm.image, width: double.infinity),
        ),
        // Clean centered title + floating back button (no blue bar)
        Positioned(
          top: 10 * s,
          left: 14 * s,
          right: 14 * s,
          child: Row(
            children: [
              Material(
                color: context.pal.surface.withValues(alpha: 0.92),
                shape: const CircleBorder(),
                elevation: 2,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pop(),
                  child: Padding(
                    padding: EdgeInsets.all(9 * s),
                    child: Icon(
                      Icons.arrow_back_ios_new,
                      size: 18 * s,
                      color: context.pal.ink,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 14 * s, vertical: 6 * s),
                    decoration: BoxDecoration(
                      color: context.pal.surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Dorm Details',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16 * s,
                        fontWeight: FontWeight.w800,
                        color: context.pal.ink,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 36 * s),
            ],
          ),
        ),
        // Draggable details container that moves up and down smoothly
        DraggableScrollableSheet(
          initialChildSize: 0.62,
          minChildSize: 0.48,
          maxChildSize: 0.92,
          snap: true,
          snapSizes: const [0.48, 0.62, 0.92],
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: context.pal.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(28 * s),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24000000),
                    blurRadius: 18,
                    offset: Offset(0, -6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Drag handle area
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragUpdate: (details) {
                      final current = scrollController.offset;
                      scrollController.jumpTo(
                        (current - details.delta.dy).clamp(
                          0.0,
                          scrollController.position.maxScrollExtent,
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding:
                      EdgeInsets.only(top: 12 * s, bottom: 8 * s),
                      child: Center(
                        child: Container(
                          width: 44 * s,
                          height: 5 * s,
                          decoration: BoxDecoration(
                            color: context.pal.divider,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                          20 * s, 6 * s, 20 * s, 18 * s),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeaderPriceBlock(dorm: dorm, s: s),
                          SizedBox(height: 12 * s),
                          _TypeAndSlotsRow(dorm: dorm, s: s),
                          SizedBox(height: 18 * s),
                          _DescriptionAndInclusions(dorm: dorm, s: s),
                          SizedBox(height: 18 * s),
                          _ContactOwnerCard(dorm: dorm, s: s),
                          SizedBox(height: 18 * s),
                          _Availability(
                            dorm: dorm,
                            s: s,
                            notice: _unavailableReason,
                            onReserve: _canTakeReservations
                                ? (room) => _reserve(context, room)
                                : null,
                          ),
                          SizedBox(height: 18 * s),
                          _MapPlaceholder(dorm: dorm, s: s),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(
                        20 * s, 10 * s, 20 * s, 14 * s),
                    decoration: BoxDecoration(
                      color: context.pal.surface,
                      border: Border(
                        top: BorderSide(
                            color: context.pal.divider, width: 1),
                      ),
                    ),
                    child: _MessageButton(
                      s: s,
                      maxWidth: 340,
                      muted: _isOwnListing,
                      onTap: () => _message(context),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // ---------- Wide ----------
  Widget _wide(BuildContext context, double s) {
    final t = s * 1.06;
    return Column(
      children: [
        _TopBar(title: 'Dorm Details', s: t),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(36, 28, 36, 36),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 11,
                                  // Fixed photo shape: no huge tall image
                                  // and no empty space beside it.
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
                                    child: AspectRatio(
                                      aspectRatio: 4 / 3,
                                      child: DormImage(
                                        dorm.image,
                                        width: double.infinity,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 44),
                                Expanded(
                                  flex: 10,
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      _HeaderPriceBlock(dorm: dorm, s: t),
                                      const SizedBox(height: 14),
                                      _TypeAndSlotsRow(dorm: dorm, s: t),
                                      const SizedBox(height: 18),
                                      _ContactOwnerCard(dorm: dorm, s: t),
                                      const SizedBox(height: 20),
                                      _DescriptionAndInclusions(
                                          dorm: dorm, s: t),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 11,
                                  child: _LocationPanel(
                                    dorm: dorm,
                                    s: t,
                                    mapHeight: (90.0 +
                                        dorm.rooms.length * 62.0 * t)
                                        .clamp(220.0, 520.0),
                                  ),
                                ),
                                const SizedBox(width: 44),
                                Expanded(
                                  flex: 10,
                                  child: _Availability(
                                    dorm: dorm,
                                    s: t,
                                    notice: _unavailableReason,
                                    onReserve: _canTakeReservations
                                        ? (room) => _reserve(context, room)
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 30),
                            _MessageButton(
                              s: t,
                              maxWidth: 460,
                              muted: _isOwnListing,
                              onTap: () => _message(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ================= Top Bar (Wide) & Header Pieces =================

class _TopBar extends StatelessWidget {
  final String title;
  final double s;
  const _TopBar({required this.title, required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.pal.surface,
      height: 60 * s,
      padding: EdgeInsets.symmetric(horizontal: 12 * s),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: context.pal.ink,
              size: 20 * s,
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.pal.ink,
                fontSize: 19 * s,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(width: 40 * s),
        ],
      ),
    );
  }
}

class _HeaderPriceBlock extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _HeaderPriceBlock({required this.dorm, required this.s});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dorm.name,
                style: TextStyle(
                  fontSize: 22 * s,
                  fontWeight: FontWeight.w800,
                  color: context.pal.ink,
                ),
              ),
              SizedBox(height: 4 * s),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16 * s,
                    color: context.pal.muted,
                  ),
                  SizedBox(width: 4 * s),
                  Expanded(
                    child: Text(
                      dorm.address,
                      style: TextStyle(
                        fontSize: 13 * s,
                        fontWeight: FontWeight.w500,
                        color: context.pal.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(width: 12 * s),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '₱${_fmt(dorm.price)}',
              style: TextStyle(
                fontSize: 21 * s,
                fontWeight: FontWeight.w800,
                color: context.pal.accent,
              ),
            ),
            Text(
              '/month',
              style: TextStyle(
                fontSize: 12 * s,
                fontWeight: FontWeight.w600,
                color: context.pal.muted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TypeAndSlotsRow extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _TypeAndSlotsRow({required this.dorm, required this.s});

  @override
  Widget build(BuildContext context) {
    final slotsText = dorm.slotsAvailable > 0
        ? '${dorm.slotsAvailable} ${dorm.slotsAvailable == 1 ? 'slot' : 'slots'} available'
        : 'Fully booked';

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 9 * s),
            decoration: BoxDecoration(
              color: context.pal.fieldFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.pal.divider, width: 1.2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.meeting_room_outlined,
                    size: 16 * s, color: context.pal.accent),
                SizedBox(width: 6 * s),
                Flexible(
                  child: Text(
                    dorm.roomType,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5 * s,
                      fontWeight: FontWeight.w700,
                      color: context.pal.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 10 * s),
        Expanded(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 9 * s),
            decoration: BoxDecoration(
              color: context.pal.fieldFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.pal.divider, width: 1.2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bed_outlined, size: 16 * s, color: context.pal.accent),
                SizedBox(width: 6 * s),
                Flexible(
                  child: Text(
                    slotsText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5 * s,
                      fontWeight: FontWeight.w700,
                      color: context.pal.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ================= Description & Dorm Inclusions List =================

class _DescriptionAndInclusions extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _DescriptionAndInclusions({required this.dorm, required this.s});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle('Description', s),
        SizedBox(height: 6 * s),
        Text(
          dorm.description.isNotEmpty
              ? dorm.description
              : 'Comfortable student dormitory with easy access to nearby schools and daily essentials.',
          style: TextStyle(
            fontSize: 13.5 * s,
            height: 1.5,
            color: context.pal.muted,
          ),
        ),
        if (dorm.inclusions.isNotEmpty) ...[
          SizedBox(height: 16 * s),
          _SectionTitle('Dorm Inclusions', s),
          SizedBox(height: 8 * s),
          ...dorm.inclusions.map(
                (item) => Padding(
              padding: EdgeInsets.only(bottom: 6 * s),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 6 * s, right: 8 * s),
                    child: Icon(
                      Icons.circle,
                      size: 6 * s,
                      color: context.pal.accent,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: 13.5 * s,
                        height: 1.4,
                        color: context.pal.ink,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ================= Contact Owner Card (No chat icon) =================

class _ContactOwnerCard extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _ContactOwnerCard({
    required this.dorm,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12 * s),
      decoration: BoxDecoration(
        color: context.pal.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.pal.divider, width: 1.3),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22 * s,
            backgroundColor: AppColors.blue,
            child: Icon(Icons.person, color: Colors.white, size: 24 * s),
          ),
          SizedBox(width: 12 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dorm.hostName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15 * s,
                    fontWeight: FontWeight.w700,
                    color: context.pal.ink,
                  ),
                ),
                SizedBox(height: 2 * s),
                Text(
                  dorm.isVerifiedHost
                      ? 'Contact Owner  •  Verified Host'
                      : 'Contact Owner',
                  style: TextStyle(
                    fontSize: 12 * s,
                    fontWeight: FontWeight.w600,
                    color: context.pal.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ================= Existing Availability, Reserve, & Badge Pieces =================

BoxDecoration _panel(BuildContext context, {Color? fill, double r = 14}) =>
    BoxDecoration(
      color: fill ?? context.pal.fieldFill,
      borderRadius: BorderRadius.circular(r),
      border: Border.all(color: context.pal.outline, width: 1.5),
    );

String _fmt(int n) => formatPeso(n);

class _SectionTitle extends StatelessWidget {
  final String text;
  final double s;
  const _SectionTitle(this.text, this.s);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 16 * s,
      fontWeight: FontWeight.w700,
      color: context.pal.ink,
    ),
  );
}

class _Availability extends StatelessWidget {
  final Dorm dorm;
  final double s;
  final ValueChanged<Room>? onReserve;
  final String? notice;
  const _Availability({
    required this.dorm,
    required this.s,
    this.onReserve,
    this.notice,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12 * s),
      decoration: _panel(context, r: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(left: 4 * s, bottom: 10 * s),
            child: _SectionTitle('Dorm Room Availability', s),
          ),
          if (notice != null)
            Padding(
              padding: EdgeInsets.fromLTRB(4 * s, 0, 4 * s, 10 * s),
              child: Text(
                notice!,
                style: TextStyle(
                  fontSize: 12 * s,
                  color: context.pal.slate,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          if (dorm.rooms.isEmpty)
            Padding(
              padding: EdgeInsets.all(8 * s),
              child: Text('No rooms listed yet.',
                  style: TextStyle(fontSize: 13 * s, color: context.pal.muted)),
            ),
          for (final room in dorm.rooms)
            _RoomRow(
              room: room,
              s: s,
              onReserve: onReserve == null ? null : () => onReserve!(room),
            ),
        ],
      ),
    );
  }
}

class _RoomRow extends StatelessWidget {
  final Room room;
  final double s;
  final VoidCallback? onReserve;
  const _RoomRow({required this.room, required this.s, this.onReserve});

  bool get _canReserve =>
      onReserve != null &&
          room.status != RoomStatus.full &&
          room.availableSlots > 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 10 * s),
      padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 10 * s),
      decoration: BoxDecoration(
        color: context.pal.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.pal.outline, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13 * s,
                    fontWeight: FontWeight.w700,
                    color: context.pal.ink,
                  ),
                ),
                SizedBox(height: 3 * s),
                Text(
                  '${room.capacityLabel}  |  ₱${_fmt(room.price)} / month',
                  style: TextStyle(fontSize: 11.5 * s, color: context.pal.slate),
                ),
              ],
            ),
          ),
          SizedBox(width: 8 * s),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _StatusBadge(room: room, s: s),
              if (_canReserve) ...[
                SizedBox(height: 6 * s),
                SizedBox(
                  height: 28 * s,
                  child: TextButton(
                    onPressed: onReserve,
                    style: TextButton.styleFrom(
                      foregroundColor: context.pal.accent,
                      padding: EdgeInsets.symmetric(horizontal: 10 * s),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Reserve',
                      style: TextStyle(
                        fontSize: 12.5 * s,
                        fontWeight: FontWeight.w800,
                        decoration: TextDecoration.underline,
                        decorationColor: context.pal.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ReserveRequest {
  final DateTime? moveInDate;
  final String note;
  const _ReserveRequest(this.moveInDate, this.note);
}

class _ReserveSheet extends StatefulWidget {
  final Dorm dorm;
  final Room room;
  const _ReserveSheet({required this.dorm, required this.room});

  @override
  State<_ReserveSheet> createState() => _ReserveSheetState();
}

class _ReserveSheetState extends State<_ReserveSheet> {
  final _note = TextEditingController();
  DateTime? _moveIn;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _moveIn ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Preferred move-in date',
    );
    if (picked != null) setState(() => _moveIn = picked);
  }

  String _dateLabel(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    final room = widget.room;
    return Padding(
      padding: EdgeInsets.only(
        left: 20 * s,
        right: 20 * s,
        top: 18 * s,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20 * s,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reserve ${room.name}',
              style: headlineStyle(22 * s, color: context.pal.deep)),
          SizedBox(height: 4 * s),
          Text(
            '${widget.dorm.name}  |  ${room.capacityLabel}  |  ₱${_fmt(room.price)} / month',
            style: TextStyle(fontSize: 13 * s, color: context.pal.slate),
          ),
          SizedBox(height: 16 * s),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(_moveIn == null
                ? 'Add a move-in date (optional)'
                : 'Move-in: ${_dateLabel(_moveIn!)}'),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.pal.accent,
              side: BorderSide(color: context.pal.outline, width: 1.5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              padding: EdgeInsets.symmetric(
                  horizontal: 14 * s, vertical: 12 * s),
            ),
          ),
          SizedBox(height: 12 * s),
          TextField(
            controller: _note,
            maxLength: 500,
            maxLines: 3,
            minLines: 2,
            decoration: InputDecoration(
              hintText: 'Message to the owner (optional)',
              hintStyle: TextStyle(color: context.pal.hint),
              filled: true,
              fillColor: context.pal.fieldFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.pal.outline, width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.pal.outline, width: 1.5),
              ),
            ),
          ),
          SizedBox(height: 4 * s),
          Text(
            'The owner confirms or declines your request. Your slot is held once it\'s approved.',
            style: TextStyle(fontSize: 12 * s, color: context.pal.muted),
          ),
          SizedBox(height: 14 * s),
          SizedBox(
            width: double.infinity,
            height: 50 * s,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context)
                  .pop(_ReserveRequest(_moveIn, _note.text.trim())),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.red,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: Text('Send reservation request',
                  style: TextStyle(
                      fontSize: 16 * s, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final Room room;
  final double s;
  const _StatusBadge({required this.room, required this.s});

  @override
  Widget build(BuildContext context) {
    final filled =
        room.status == RoomStatus.limited || room.status == RoomStatus.full;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 3 * s),
      decoration: BoxDecoration(
        color: filled ? AppColors.red : AppColors.blue,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        room.status == RoomStatus.full
            ? 'Full'
            : room.status == RoomStatus.limited
            ? 'Limited'
            : 'Available',
        style: TextStyle(
          fontSize: 11 * s,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _LocationPanel extends StatelessWidget {
  final Dorm dorm;
  final double s;
  final double mapHeight;
  const _LocationPanel({
    required this.dorm,
    required this.s,
    this.mapHeight = 240,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14 * s),
      decoration: _panel(context, fill: context.pal.surface, r: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle('Location', s),
          SizedBox(height: 6 * s),
          Text(
            dorm.address,
            style: TextStyle(fontSize: 13 * s, color: context.pal.slate),
          ),
          SizedBox(height: 12 * s),
          _MapPlaceholder(dorm: dorm, s: s, height: mapHeight),
        ],
      ),
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  final Dorm dorm;
  final double s;
  final double height;
  const _MapPlaceholder({
    required this.dorm,
    required this.s,
    this.height = 190,
  });

  @override
  Widget build(BuildContext context) {
    final center = LatLng(dorm.latitude, dorm.longitude);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: height * s,
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border.all(color: context.pal.outline, width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: 15.5,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.dormhunt.app',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: center,
                  width: 44 * s,
                  height: 44 * s,
                  child: Icon(
                    Icons.location_on,
                    color: AppColors.red,
                    size: 38 * s,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageButton extends StatelessWidget {
  final double s;
  final double maxWidth;
  final bool muted;
  final VoidCallback onTap;
  const _MessageButton({
    required this.s,
    required this.maxWidth,
    required this.muted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          height: 50 * s,
          child: ElevatedButton.icon(
            onPressed: onTap,
            icon: Icon(
              Icons.chat_bubble_outline_rounded,
              size: 19 * s,
              color: muted ? context.pal.muted : Colors.white,
            ),
            label: Text(
              'Contact Owner',
              style: TextStyle(
                fontSize: 15.5 * s,
                fontWeight: FontWeight.w700,
                color: muted ? context.pal.muted : Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: muted ? context.pal.fieldFill : AppColors.blue,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
          ),
        ),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final Dorm dorm;
  const ChatScreen({super.key, required this.dorm});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  late final List<(String text, bool isMe)> _messages = [
    (
    'Hi! Ask me anything about ${widget.dorm.name} or room availability.',
    false
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add((text, true));
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return Scaffold(
      backgroundColor: context.pal.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.blue,
              padding: EdgeInsets.fromLTRB(10 * s, 12 * s, 14 * s, 12 * s),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                      size: 21 * s,
                    ),
                  ),
                  SizedBox(width: 4 * s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.dorm.hostName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17 * s,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          widget.dorm.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12 * s,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.all(14 * s),
                itemCount: _messages.length,
                separatorBuilder: (_, __) => SizedBox(height: 10 * s),
                itemBuilder: (_, i) {
                  final (text, isMe) = _messages[i];
                  return Align(
                    alignment:
                    isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: 280 * s),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14 * s,
                        vertical: 10 * s,
                      ),
                      decoration: BoxDecoration(
                        color: isMe ? AppColors.blue : context.pal.fieldFill,
                        borderRadius: BorderRadius.circular(16 * s),
                      ),
                      child: Text(
                        text,
                        style: TextStyle(
                          color: isMe ? Colors.white : context.pal.ink,
                          fontSize: 14 * s,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(12 * s, 8 * s, 12 * s, 12 * s),
              decoration: BoxDecoration(
                color: context.pal.surface,
                border: Border(top: BorderSide(color: context.pal.divider)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Write a message...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14 * s,
                          vertical: 10 * s,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24 * s),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8 * s),
                  IconButton(
                    onPressed: _send,
                    icon: Icon(Icons.send, color: context.pal.accent, size: 26 * s),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}