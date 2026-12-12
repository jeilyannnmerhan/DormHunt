import 'package:flutter/material.dart';

import '../models/reservation.dart';
import '../services/app_repository.dart';
import '../theme.dart';

/// Students see their own requests and can cancel them.
/// Owners see requests for their dorms and can approve, decline or cancel.
class ReservationsScreen extends StatefulWidget {
  final bool owner;
  const ReservationsScreen({super.key, required this.owner});

  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<ReservationsScreen> {
  List<Reservation> _items = [];
  bool _loading = true;
  String? _error;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AppRepository.getReservations(owner: widget.owner);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load reservations. Check your connection.';
      });
    }
  }

  Future<void> _change(Reservation r, String status) async {
    final needsConfirm = status == ReservationStatus.declined ||
        status == ReservationStatus.cancelled;
    if (needsConfirm) {
      final verb = status == ReservationStatus.declined ? 'Decline' : 'Cancel';
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('$verb reservation'),
          content: Text(widget.owner
              ? '$verb ${r.studentName.isEmpty ? 'this student' : r.studentName}\'s request for ${r.roomName}?'
              : '$verb your request for ${r.roomName}?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Keep')),
            TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(verb)),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _busy.add(r.id));
    final problem = await AppRepository.setReservationStatus(r, status);
    if (!mounted) return;
    setState(() => _busy.remove(r.id));
    if (problem != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Reservation ${status.toLowerCase()}.')));
    await _load();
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
              padding: EdgeInsets.fromLTRB(10 * s, 14 * s, 14 * s, 16 * s),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back_ios_new,
                        color: Colors.white, size: 22 * s),
                  ),
                  Expanded(
                    child: Text(
                      widget.owner ? 'Reservation Requests' : 'My Reservations',
                      textAlign: TextAlign.center,
                      style: bodyStyle(18 * s,
                          color: Colors.white, weight: FontWeight.w900),
                    ),
                  ),
                  SizedBox(width: 42 * s),
                ],
              ),
            ),
            Expanded(child: _body(s)),
          ],
        ),
      ),
    );
  }

  Widget _body(double s) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _Empty(
        s: s,
        icon: Icons.wifi_off_rounded,
        title: 'Couldn\'t load',
        subtitle: _error!,
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    if (_items.isEmpty) {
      return _Empty(
        s: s,
        icon: Icons.event_available_outlined,
        title: 'No reservations yet',
        subtitle: widget.owner
            ? 'Requests from students will show up here.'
            : 'Open a dorm and tap Reserve on a room to send a request.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView.separated(
            padding: EdgeInsets.all(14 * s),
            itemCount: _items.length,
            separatorBuilder: (_, __) => SizedBox(height: 10 * s),
            itemBuilder: (_, i) => _card(s, _items[i]),
          ),
        ),
      ),
    );
  }

  Widget _card(double s, Reservation r) {
    final busy = _busy.contains(r.id);
    final title = widget.owner
        ? (r.studentName.isEmpty ? 'Student' : r.studentName)
        : r.dormName;
    final subtitle = widget.owner ? '${r.dormName}  |  ${r.roomName}' : r.roomName;

    final actions = <Widget>[];
    if (r.status == ReservationStatus.pending && widget.owner) {
      actions
        ..add(_action(s, 'Decline', AppColors.red, false,
            () => _change(r, ReservationStatus.declined)))
        ..add(SizedBox(width: 8 * s))
        ..add(_action(s, 'Approve', AppColors.blue, true,
            () => _change(r, ReservationStatus.approved)));
    } else if (r.isOpen) {
      actions.add(_action(s, 'Cancel', AppColors.red, false,
          () => _change(r, ReservationStatus.cancelled)));
    }

    return Container(
      padding: EdgeInsets.all(12 * s),
      decoration: BoxDecoration(
        color: context.pal.card,
        borderRadius: BorderRadius.circular(16 * s),
        border: Border.all(color: context.pal.outline, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: bodyStyle(16 * s, weight: FontWeight.w900)),
                    SizedBox(height: 2 * s),
                    Text(subtitle,
                        style: bodyStyle(13 * s,
                            color: context.pal.slate, weight: FontWeight.w700)),
                  ],
                ),
              ),
              SizedBox(width: 8 * s),
              _StatusChip(status: r.status, s: s),
            ],
          ),
          SizedBox(height: 8 * s),
          Text(
            [
              'Requested ${_date(r.createdAt)}',
              if (r.moveInDate != null) 'Move-in ${_date(r.moveInDate!)}',
            ].join('   '),
            style: bodyStyle(12 * s, color: context.pal.muted, weight: FontWeight.w700),
          ),
          if (r.note.isNotEmpty) ...[
            SizedBox(height: 6 * s),
            Text('"${r.note}"',
                style: bodyStyle(13 * s, weight: FontWeight.w600)),
          ],
          if (actions.isNotEmpty) ...[
            SizedBox(height: 10 * s),
            busy
                ? const Align(
                    alignment: Alignment.centerRight,
                    child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5)),
                  )
                : Row(mainAxisAlignment: MainAxisAlignment.end, children: actions),
          ],
        ],
      ),
    );
  }

  Widget _action(double s, String label, Color color, bool filled,
      VoidCallback onTap) {
    return SizedBox(
      height: 36 * s,
      child: filled
          ? ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: Text(label,
                  style: bodyStyle(13 * s,
                      color: Colors.white, weight: FontWeight.w900)),
            )
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color, width: 1.4),
                shape: const StadiumBorder(),
              ),
              child: Text(label,
                  style: bodyStyle(13 * s, color: color, weight: FontWeight.w900)),
            ),
    );
  }

  static String _date(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  final double s;
  const _StatusChip({required this.status, required this.s});

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color text) = switch (status) {
      ReservationStatus.approved => (AppColors.blue, Colors.white),
      ReservationStatus.pending => (AppColors.yellow, AppColors.ink),
      ReservationStatus.declined => (AppColors.red, Colors.white),
      _ => (
        Theme.of(context).brightness == Brightness.dark
            ? context.pal.fieldFill
            : const Color(0xFFE5E7EB),
        context.pal.slate
      ),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 3 * s),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status,
          style: bodyStyle(11.5 * s, color: text, weight: FontWeight.w800)),
    );
  }
}

class _Empty extends StatelessWidget {
  final double s;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _Empty({
    required this.s,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24 * s),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56 * s, color: context.pal.accent),
            SizedBox(height: 10 * s),
            Text(title,
                textAlign: TextAlign.center,
                style: headlineStyle(22 * s, weight: FontWeight.w700)),
            SizedBox(height: 6 * s),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: bodyStyle(14 * s,
                    color: context.pal.muted, weight: FontWeight.w700)),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: 14 * s),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  shape: const StadiumBorder(),
                ),
                child: Text(actionLabel!,
                    style: bodyStyle(14 * s,
                        color: Colors.white, weight: FontWeight.w900)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
