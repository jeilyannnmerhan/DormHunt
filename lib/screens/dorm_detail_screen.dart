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
      return 'Sample listing — only dorms with a registered owner can take messages or reservations.';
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
      if (dorm.id.isEmpty || dorm.ownerId.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'This is a sample listing with no owner account yet, so messaging isn\'t available.',
            ),
          ),
        );
        return;
      }
      if (_isOwnListing) {
        messenger.showSnackBar(
          const SnackBar(content: Text('This is your own listing.')),
        );
        return;
      }
      try {
        final conversationId = await CloudRepository.conversationFor(dorm);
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
          SnackBar(content: Text('Could not open chat. ${CloudRepository.describe(e)}')),
        );
      }
      return;
    }

    // Local demo mode keeps the on-device placeholder chat.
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
      content: Text(problem ??
          'Request sent. Track it under Reservations in the menu.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final s = scaleOf(context);
    return Scaffold(
      backgroundColor: wide ? context.pal.bg : const Color(0xFF0D0D0D),
      body: SafeArea(
        child: wide ? _wide(context, s) : _narrow(context, s),
      ),
    );
  }

  // ---------- Mobile ----------
  Widget _narrow(BuildContext context, double s) {
    return Padding(
      padding: EdgeInsets.all(10 * s),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28 * s),
        child: Container(
          color: context.pal.surface,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Hero(dorm: dorm, s: s),
                      Padding(
                        padding: EdgeInsets.fromLTRB(18 * s, 0, 18 * s, 16 * s),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _TitleRow(dorm: dorm, s: s, stacked: true),
                            SizedBox(height: 14 * s),
                            _HostCard(dorm: dorm, s: s),
                            SizedBox(height: 16 * s),
                            _Inclusions(dorm: dorm, s: s),
                            SizedBox(height: 16 * s),
                            _Availability(
                                dorm: dorm,
                                s: s,
                                notice: _unavailableReason,
                                onReserve: _canTakeReservations
                                    ? (room) => _reserve(context, room)
                                    : null),
                            SizedBox(height: 16 * s),
                            _MapPlaceholder(dorm: dorm, s: s),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(18 * s, 8 * s, 18 * s, 16 * s),
                child: _MessageButton(
                    s: s,
                    maxWidth: 300,
                    muted: !_canTakeReservations,
                    onTap: () => _message(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Wide ----------
  Widget _wide(BuildContext context, double s) {
    final t = s * 1.06; // balanced type scale on wide screens
    return Column(
      children: [
        Container(
          color: AppColors.blue,
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 8),
              const Text(
                'Dorm details',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final photoMin = (c.maxHeight * 0.36).clamp(280.0, 420.0);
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
                            // ROW 1: photo + about  |  title, host, inclusions
                            ConstrainedBox(
                              constraints:
                                  BoxConstraints(minHeight: photoMin + 100),
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      flex: 11,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            child: _Hero(
                                                dorm: dorm,
                                                s: t,
                                                wide: true,
                                                fill: true),
                                          ),
                                          if (dorm.description.isNotEmpty) ...[
                                            const SizedBox(height: 20),
                                            _SectionTitle(
                                                'About this dorm', t),
                                            const SizedBox(height: 6),
                                            Text(
                                              dorm.description,
                                              style: TextStyle(
                                                  fontSize: 14 * t,
                                                  height: 1.5,
                                                  color: context.pal.slate),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 44),
                                    Expanded(
                                      flex: 10,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _TitleRow(dorm: dorm, s: t),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Icon(
                                                  Icons.location_on_outlined,
                                                  size: 20,
                                                  color: context.pal.slate),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  dorm.address,
                                                  style: TextStyle(
                                                      fontSize: 14 * t,
                                                      color: context.pal.slate),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 20),
                                          _HostCard(dorm: dorm, s: t),
                                          const SizedBox(height: 22),
                                          _Inclusions(dorm: dorm, s: t),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            // ROW 2: location panel  |  availability panel.
                            // No IntrinsicHeight here: FlutterMap can't report
                            // an intrinsic size and the whole page failed to
                            // lay out on wide screens (web / desktop).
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
                                          : null),
                                ),
                              ],
                            ),
                            const SizedBox(height: 30),
                            _MessageButton(
                                s: t,
                                maxWidth: 460,
                                muted: !_canTakeReservations,
                                onTap: () => _message(context)),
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

// ================= Pieces =================

BoxDecoration _panel(BuildContext context,
        {Color? fill, double r = 14}) =>
    BoxDecoration(
      color: fill ?? context.pal.fieldFill,
      borderRadius: BorderRadius.circular(r),
      border: Border.all(color: context.pal.outline, width: 1.5),
    );

class _Hero extends StatelessWidget {
  final Dorm dorm;
  final double s;
  final bool wide;
  final bool fill; // fill the height given by the parent (wide layout)
  const _Hero(
      {required this.dorm,
      required this.s,
      this.wide = false,
      this.fill = false});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(
      top: Radius.circular(wide ? 20 : 0),
      bottom: Radius.circular(wide ? 20 : 0),
    );
    final pills = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Pill(text: dorm.roomType, filled: true, s: s),
        SizedBox(width: 8 * s),
        _Pill(
          text: dorm.slotsAvailable > 0
              ? '${dorm.slotsAvailable} slots available'
              : 'Fully booked',
          filled: false,
          s: s,
        ),
      ],
    );
    final photo = DormImage(dorm.image, width: double.infinity);
    if (fill) {
      return Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(borderRadius: radius, child: photo),
          ),
          Positioned(left: 14 * s, bottom: 14, child: pills),
        ],
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: wide ? 0 : 16 * s),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: radius,
            child: AspectRatio(aspectRatio: 1.6, child: photo),
          ),
          if (!wide)
            Positioned(
              top: 10 * s,
              right: 10 * s,
              child: Material(
                color: context.pal.surface,
                shape: const CircleBorder(),
                elevation: 2,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pop(),
                  child: Padding(
                    padding: EdgeInsets.all(8 * s),
                    child: Icon(Icons.arrow_back,
                        size: 20 * s, color: context.pal.deep),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 14 * s,
            bottom: wide ? 14 : -14 * s,
            child: pills,
          ),
        ],
      ),
    );
  }

}

class _Pill extends StatelessWidget {
  final String text;
  final bool filled;
  final double s;
  const _Pill({required this.text, required this.filled, required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 4 * s),
      decoration: BoxDecoration(
        color: filled ? AppColors.blue : context.pal.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.pal.accent, width: 1.2),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11 * s,
          fontWeight: FontWeight.w500,
          color: filled ? Colors.white : context.pal.accent,
        ),
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  final Dorm dorm;
  final double s;
  final bool stacked; // mobile: title on top, price pill below on the right
  const _TitleRow(
      {required this.dorm, required this.s, this.stacked = false});

  @override
  Widget build(BuildContext context) {
    final title = Text(
      dorm.name,
      style: TextStyle(
        fontSize: (stacked ? 24 : 26) * s,
        fontWeight: FontWeight.w800,
        color: context.pal.ink,
      ),
    );
    final price = Container(
      padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 7 * s),
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.pal.outline, width: 1.5),
      ),
      child: Text(
        '₱${_fmt(dorm.price)} /month',
        style: TextStyle(
          fontSize: 14 * s,
          fontWeight: FontWeight.w700,
          color: AppColors.darkBlue,
        ),
      ),
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          SizedBox(height: 8 * s),
          Align(alignment: Alignment.centerRight, child: price),
        ],
      );
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 8 * s,
      spacing: 12 * s,
      children: [title, price],
    );
  }
}

String _fmt(int n) => formatPeso(n);

class _HostCard extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _HostCard({required this.dorm, required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12 * s),
      decoration: _panel(context),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22 * s,
            backgroundColor: AppColors.blue,
            child: Icon(Icons.person, color: Colors.white, size: 26 * s),
          ),
          SizedBox(width: 14 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.only(bottom: 3 * s),
                  decoration: BoxDecoration(
                    border: Border(
                        bottom: BorderSide(color: context.pal.outline, width: 1)),
                  ),
                  child: Text(
                    dorm.hostName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15 * s,
                      fontWeight: FontWeight.w700,
                      color: context.pal.deep,
                    ),
                  ),
                ),
                SizedBox(height: 6 * s),
                Text(
                  dorm.isVerifiedHost
                      ? 'Dorm Owner  •  Verified Host'
                      : 'Dorm Owner',
                  style: TextStyle(fontSize: 12 * s, color: context.pal.slate),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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

class _Inclusions extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _Inclusions({required this.dorm, required this.s});

  Widget _chip(BuildContext context, String item) {
    return Container(
      constraints: BoxConstraints(minHeight: 52 * s),
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 8 * s),
      decoration: BoxDecoration(
        color: context.pal.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.pal.outline, width: 1.5),
      ),
      child: Text(
        item,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13 * s,
          fontWeight: FontWeight.w500,
          color: context.pal.ink,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (dorm.inclusions.isEmpty) return const SizedBox.shrink();
    final items = dorm.inclusions;
    final gap = 12 * s;
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final second = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: gap),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _chip(context, items[i])),
                SizedBox(width: gap),
                Expanded(
                  child: second != null ? _chip(context, second) : const SizedBox(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle('Dorm Inclusions', s),
        SizedBox(height: 10 * s),
        ...rows,
      ],
    );
  }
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
                  style: TextStyle(fontSize: 13 * s)),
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

// ================= Reserve sheet =================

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
              padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 12 * s),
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
              filled: true,
              fillColor: context.pal.fieldFill,
              border: OutlineInputBorder(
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
                  style: TextStyle(fontSize: 16 * s, fontWeight: FontWeight.w600)),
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
    final color = filled ? AppColors.red : context.pal.accent;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 3 * s),
      decoration: BoxDecoration(
        color: filled ? AppColors.red : context.pal.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Text(
        room.badgeLabel,
        style: TextStyle(
          fontSize: 10.5 * s,
          fontWeight: FontWeight.w500,
          color: filled ? Colors.white : context.pal.accent,
        ),
      ),
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _MapPlaceholder({required this.dorm, required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 120 * s,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.pal.surface,
        border: Border.all(color: context.pal.outline, width: 1.5),
      ),
      child: FlutterMap(
        options: MapOptions(
          initialCenter: LatLng(dorm.latitude, dorm.longitude),
          initialZoom: 15,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.dormhunt',
          ),
          MarkerLayer(markers: [
            Marker(
              point: LatLng(dorm.latitude, dorm.longitude),
              width: 36,
              height: 36,
              child: const Icon(Icons.location_on,
                  color: AppColors.red, size: 36),
            ),
          ]),
        ],
      ),
    );
  }
}

/// Map placeholder that fills whatever space its parent gives it.
class _MapFill extends StatelessWidget {
  final Dorm dorm;
  const _MapFill({required this.dorm});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 180),
      decoration: BoxDecoration(
        color: context.pal.surface,
        border: Border.all(color: context.pal.outline, width: 1.5),
      ),
      child: FlutterMap(
        options: MapOptions(
          initialCenter: LatLng(dorm.latitude, dorm.longitude),
          initialZoom: 15,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.dormhunt',
          ),
          MarkerLayer(markers: [
            Marker(
              point: LatLng(dorm.latitude, dorm.longitude),
              width: 36,
              height: 36,
              child: const Icon(Icons.location_on,
                  color: AppColors.red, size: 36),
            ),
          ]),
        ],
      ),
    );
  }
}

/// Plain location block (no panel). Its title lines up with the title of the
/// availability panel and the map spans the same height as the panel's content.
class _LocationPanel extends StatelessWidget {
  final Dorm dorm;
  final double s;
  final double mapHeight;
  const _LocationPanel(
      {required this.dorm, required this.s, required this.mapHeight});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 1.5 + 12 * s, bottom: 10 * s),
          child: _SectionTitle('Dorm Location', s),
        ),
        SizedBox(height: mapHeight, child: _MapFill(dorm: dorm)),
      ],
    );
  }
}

class _MessageButton extends StatelessWidget {
  final double s;
  final double maxWidth;
  final VoidCallback onTap;
  final bool muted;
  const _MessageButton({
    required this.s,
    required this.onTap,
    this.maxWidth = 420,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          height: 52 * s,
          child: ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: muted ? AppColors.slate : AppColors.red,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: Text(
              'Message Owner',
              style: TextStyle(fontSize: 17 * s, fontWeight: FontWeight.w500),
            ),
          ),
        ),
      ),
    );
  }
}

// ================= Simple chat placeholder =================

class ChatScreen extends StatefulWidget {
  final Dorm dorm;
  const ChatScreen({super.key, required this.dorm});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ctrl = TextEditingController();
  final List<String> _sent = [];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _send() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sent.add(_ctrl.text.trim()));
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.blue,
        foregroundColor: Colors.white,
        title: Text(widget.dorm.hostName, style: TextStyle(fontSize: 17 * s)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.all(16 * s),
                  children: [
                    Container(
                      padding: EdgeInsets.all(12 * s),
                      decoration: _panel(context),
                      child: Text(
                        AppRepository.isCloud
                            ? '${widget.dorm.name} is a demo listing without an '
                                'owner account yet, so messages can\'t be delivered.'
                            : 'Say hi to ${widget.dorm.hostName} about '
                                '${widget.dorm.name}. Messaging will be connected soon.',
                        style: TextStyle(fontSize: 13 * s),
                      ),
                    ),
                    for (final m in _sent)
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          margin: EdgeInsets.only(top: 10 * s),
                          padding: EdgeInsets.symmetric(
                              horizontal: 14 * s, vertical: 10 * s),
                          decoration: BoxDecoration(
                            color: AppColors.blue,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(m,
                              style: TextStyle(
                                  color: Colors.white, fontSize: 14 * s)),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12 * s, 6 * s, 12 * s, 10 * s),
                  child: Form(
                    key: _formKey,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _ctrl,
                            maxLength: 300,
                            decoration: InputDecoration(
                              hintText: 'Type a message',
                              counterText: '',
                              filled: true,
                              fillColor: context.pal.fieldFill,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Enter a message'
                                : null,
                            onFieldSubmitted: (_) => _send(),
                          ),
                        ),
                        SizedBox(width: 8 * s),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                              backgroundColor: AppColors.red),
                          onPressed: _send,
                          icon: const Icon(Icons.send, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
