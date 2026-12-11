import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/dorm.dart';
import '../theme.dart';

class DormDetailScreen extends StatelessWidget {
  final Dorm dorm;
  const DormDetailScreen({super.key, required this.dorm});

  void _message(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(dorm: dorm)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final s = scaleOf(context);
    return Scaffold(
      backgroundColor: wide ? Colors.white : const Color(0xFF0D0D0D),
      body: SafeArea(
        child: wide ? _wide(context, s) : _narrow(context, s),
      ),
    );
  }

  Widget _narrow(BuildContext context, double s) {
    return Padding(
      padding: EdgeInsets.all(10 * s),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28 * s),
        child: Container(
          color: Colors.white,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [

                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 310 * s,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          dorm.image != null
                              ? Image.asset(
                            dorm.image!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _noPhoto(),
                          )
                              : _noPhoto(),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.45),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.25),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Positioned(
                      top: 12 * s,
                      left: 12 * s,
                      right: 12 * s,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Material(
                              color: Colors.white.withValues(alpha: 0.92),
                              shape: const CircleBorder(),
                              elevation: 2,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => Navigator.of(context).pop(),
                                child: Padding(
                                  padding: EdgeInsets.all(9 * s),
                                  child: Icon(
                                    Icons.arrow_back,
                                    size: 20 * s,
                                    color: AppColors.darkBlue,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Text(
                            'Dorm details',
                            style: TextStyle(
                              fontSize: 18 * s,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              shadows: const [
                                Shadow(
                                  color: Color(0x66000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    DraggableScrollableSheet(
                      initialChildSize: 0.64,
                      minChildSize: 0.56,
                      maxChildSize: 0.92,
                      snap: true,
                      snapSizes: const [0.64, 0.92],
                      builder: (context, scrollController) {
                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(26 * s),
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x22000000),
                                blurRadius: 14,
                                offset: Offset(0, -4),
                              ),
                            ],
                          ),
                          child: ListView(
                            controller: scrollController,
                            padding: EdgeInsets.fromLTRB(
                                18 * s, 10 * s, 18 * s, 20 * s),
                            children: [
                              // Drag handle pill
                              Center(
                                child: Container(
                                  width: 40 * s,
                                  height: 4 * s,
                                  margin: EdgeInsets.only(bottom: 12 * s),
                                  decoration: BoxDecoration(
                                    color: Colors.black26,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                              _TitleRow(dorm: dorm, s: s, stacked: false),
                              SizedBox(height: 6 * s),
                              _AddressLine(dorm: dorm, s: s),
                              SizedBox(height: 12 * s),
                              _TypeAndSlotsRow(dorm: dorm, s: s),
                              if (dorm.description.isNotEmpty) ...[
                                SizedBox(height: 16 * s),
                                _SectionTitle('Description', s),
                                SizedBox(height: 6 * s),
                                Text(
                                  dorm.description,
                                  style: TextStyle(
                                    fontSize: 13.5 * s,
                                    height: 1.5,
                                    color: AppColors.slate,
                                  ),
                                ),
                              ],
                              SizedBox(height: 16 * s),
                              _Inclusions(dorm: dorm, s: s),
                              SizedBox(height: 16 * s),
                              _HostCard(dorm: dorm, s: s),
                              SizedBox(height: 16 * s),
                              _Availability(dorm: dorm, s: s),
                              SizedBox(height: 16 * s),
                              _MapPlaceholder(dorm: dorm, s: s),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(18 * s, 8 * s, 18 * s, 16 * s),
                child: _MessageButton(
                  s: s,
                  maxWidth: 300,
                  onTap: () => _message(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _wide(BuildContext context, double s) {
    final t = s * 1.06;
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
                                              fill: true,
                                            ),
                                          ),
                                          if (dorm.description.isNotEmpty) ...[
                                            const SizedBox(height: 20),
                                            _SectionTitle('Description', t),
                                            const SizedBox(height: 6),
                                            Text(
                                              dorm.description,
                                              style: TextStyle(
                                                fontSize: 14 * t,
                                                height: 1.5,
                                                color: AppColors.slate,
                                              ),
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
                                          const SizedBox(height: 8),
                                          _AddressLine(dorm: dorm, s: t),
                                          const SizedBox(height: 12),
                                          _TypeAndSlotsRow(dorm: dorm, s: t),
                                          const SizedBox(height: 20),
                                          _Inclusions(dorm: dorm, s: t),
                                          const SizedBox(height: 20),
                                          _HostCard(dorm: dorm, s: t),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    flex: 11,
                                    child: _LocationPanel(dorm: dorm, s: t),
                                  ),
                                  const SizedBox(width: 44),
                                  Expanded(
                                    flex: 10,
                                    child: _Availability(dorm: dorm, s: t),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 30),
                            _MessageButton(
                              s: t,
                              maxWidth: 460,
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

  static Widget _noPhoto() => Container(
    color: AppColors.fieldFill,
    child: const Center(
      child: Icon(
        Icons.home_work_outlined,
        size: 48,
        color: AppColors.darkBlue,
      ),
    ),
  );
}

BoxDecoration _panel({Color fill = AppColors.fieldFill, double r = 14}) =>
    BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(r),
      border: Border.all(color: AppColors.darkBlue, width: 1.5),
    );

class _Hero extends StatelessWidget {
  final Dorm dorm;
  final double s;
  final bool wide;
  final bool fill;
  const _Hero({
    required this.dorm,
    required this.s,
    this.wide = false,
    this.fill = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(wide ? 20 : 0);
    final photo = dorm.image != null
        ? Image.asset(
      dorm.image!,
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (_, __, ___) => DormDetailScreen._noPhoto(),
    )
        : DormDetailScreen._noPhoto();

    if (fill) {
      return ClipRRect(borderRadius: radius, child: photo);
    }
    return ClipRRect(
      borderRadius: radius,
      child: AspectRatio(aspectRatio: 1.6, child: photo),
    );
  }
}

class _TitleRow extends StatelessWidget {
  final Dorm dorm;
  final double s;
  final bool stacked;
  const _TitleRow({
    required this.dorm,
    required this.s,
    this.stacked = false,
  });

  @override
  Widget build(BuildContext context) {
    final title = Text(
      dorm.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: (stacked ? 22 : 24) * s,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
    );

    final priceBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '₱${_fmt(dorm.price)}',
          style: TextStyle(
            fontSize: 21 * s,
            fontWeight: FontWeight.w800,
            color: AppColors.darkBlue,
          ),
        ),
        Text(
          '/month',
          style: TextStyle(
            fontSize: 11.5 * s,
            fontWeight: FontWeight.w600,
            color: AppColors.slate,
          ),
        ),
      ],
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: title),
        SizedBox(width: 12 * s),
        priceBlock,
      ],
    );
  }
}

class _AddressLine extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _AddressLine({required this.dorm, required this.s});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 1 * s),
          child: Icon(
            Icons.location_on_outlined,
            size: 16 * s,
            color: AppColors.slate,
          ),
        ),
        SizedBox(width: 5 * s),
        Expanded(
          child: Text(
            dorm.address,
            style: TextStyle(
              fontSize: 13.5 * s,
              color: AppColors.slate,
              fontWeight: FontWeight.w500,
            ),
          ),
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
        ? '${dorm.slotsAvailable} slots available'
        : 'Fully booked';

    return Wrap(
      spacing: 8 * s,
      runSpacing: 8 * s,
      children: [
        _InfoBadge(
          icon: Icons.king_bed_outlined,
          label: dorm.roomType,
          filled: true,
          s: s,
        ),
        _InfoBadge(
          icon: Icons.event_seat_outlined,
          label: slotsText,
          filled: false,
          s: s,
        ),
      ],
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final double s;
  const _InfoBadge({
    required this.icon,
    required this.label,
    required this.filled,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 11 * s, vertical: 6 * s),
      decoration: BoxDecoration(
        color: filled ? AppColors.fieldFill : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: filled ? AppColors.blue : const Color(0xFFD0D7E2),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15 * s,
            color: filled ? AppColors.blue : AppColors.slate,
          ),
          SizedBox(width: 5 * s),
          Text(
            label,
            style: TextStyle(
              fontSize: 12 * s,
              fontWeight: FontWeight.w600,
              color: filled ? AppColors.blue : AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

String _fmt(int n) {
  final str = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) buf.write(',');
    buf.write(str[i]);
  }
  return buf.toString();
}

class _HostCard extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _HostCard({required this.dorm, required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12 * s),
      decoration: _panel(),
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
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.darkBlue, width: 1),
                    ),
                  ),
                  child: Text(
                    dorm.hostName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15 * s,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkBlue,
                    ),
                  ),
                ),
                SizedBox(height: 6 * s),
                Text(
                  dorm.isVerifiedHost
                      ? 'Contact Owner  •  Verified Host'
                      : 'Contact Owner',
                  style: TextStyle(fontSize: 12 * s, color: AppColors.slate),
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
      color: AppColors.ink,
    ),
  );
}

class _Inclusions extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _Inclusions({required this.dorm, required this.s});

  @override
  Widget build(BuildContext context) {
    if (dorm.inclusions.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle('Dorm Inclusions', s),
        SizedBox(height: 8 * s),
        for (final item in dorm.inclusions)
          Padding(
            padding: EdgeInsets.only(bottom: 6 * s),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 2 * s),
                  child: Icon(
                    Icons.check_circle_outline,
                    size: 16 * s,
                    color: AppColors.blue,
                  ),
                ),
                SizedBox(width: 8 * s),
                Expanded(
                  child: Text(
                    item,
                    style: TextStyle(
                      fontSize: 13.5 * s,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Availability extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _Availability({required this.dorm, required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12 * s),
      decoration: _panel(r: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(left: 4 * s, bottom: 10 * s),
            child: _SectionTitle('Dorm Room Availability', s),
          ),
          if (dorm.rooms.isEmpty)
            Padding(
              padding: EdgeInsets.all(8 * s),
              child: Text(
                'No rooms listed yet.',
                style: TextStyle(fontSize: 13 * s),
              ),
            ),
          for (final room in dorm.rooms) _RoomRow(room: room, s: s),
        ],
      ),
    );
  }
}

class _RoomRow extends StatelessWidget {
  final Room room;
  final double s;
  const _RoomRow({required this.room, required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 10 * s),
      padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 10 * s),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.darkBlue, width: 1.5),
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
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 3 * s),
                Text(
                  '${room.capacityLabel}  |  ₱${_fmt(room.price)} / month',
                  style: TextStyle(fontSize: 11.5 * s, color: AppColors.slate),
                ),
              ],
            ),
          ),
          SizedBox(width: 8 * s),
          _StatusBadge(room: room, s: s),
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
    final color = filled ? AppColors.red : AppColors.blue;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 3 * s),
      decoration: BoxDecoration(
        color: filled ? AppColors.red : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Text(
        room.badgeLabel,
        style: TextStyle(
          fontSize: 10.5 * s,
          fontWeight: FontWeight.w500,
          color: filled ? Colors.white : AppColors.blue,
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
        color: Colors.white,
        border: Border.all(color: AppColors.darkBlue, width: 1.5),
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
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(dorm.latitude, dorm.longitude),
                width: 36,
                height: 36,
                child: const Icon(
                  Icons.location_on,
                  color: AppColors.red,
                  size: 36,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MapFill extends StatelessWidget {
  final Dorm dorm;
  const _MapFill({required this.dorm});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 180),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.darkBlue, width: 1.5),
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
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(dorm.latitude, dorm.longitude),
                width: 36,
                height: 36,
                child: const Icon(
                  Icons.location_on,
                  color: AppColors.red,
                  size: 36,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LocationPanel extends StatelessWidget {
  final Dorm dorm;
  final double s;
  const _LocationPanel({required this.dorm, required this.s});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 1.5 + 12 * s, bottom: 10 * s),
          child: _SectionTitle('Dorm Location', s),
        ),
        Expanded(child: _MapFill(dorm: dorm)),
      ],
    );
  }
}

class _MessageButton extends StatelessWidget {
  final double s;
  final double maxWidth;
  final VoidCallback onTap;
  const _MessageButton({
    required this.s,
    required this.onTap,
    this.maxWidth = 420,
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
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: Text(
              'Contact Owner',
              style: TextStyle(fontSize: 17 * s, fontWeight: FontWeight.w500),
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
                      decoration: _panel(),
                      child: Text(
                        'Say hi to ${widget.dorm.hostName} about '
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
                            horizontal: 14 * s,
                            vertical: 10 * s,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.blue,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            m,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14 * s,
                            ),
                          ),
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
                              fillColor: AppColors.fieldFill,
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
                            backgroundColor: AppColors.red,
                          ),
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