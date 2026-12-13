import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../models/dorm.dart';
import '../services/app_repository.dart';
import '../utils/validators.dart';
import '../services/cloud_repository.dart';
import '../services/realtime_notifications.dart';
import '../theme.dart';
import '../widgets/dorm_image.dart';
import '../utils/dispose_later.dart';
import 'reservations_screen.dart';
import 'settings_screen.dart';
import 'student_shell_screen.dart';

class OwnerShellScreen extends StatefulWidget {
  const OwnerShellScreen({super.key});

  @override
  State<OwnerShellScreen> createState() => _OwnerShellScreenState();
}

class _OwnerShellScreenState extends State<OwnerShellScreen> {
  int _tab = 0;
  final List<Dorm> _properties = [];
  final Set<String> _readInquiries = {};
  // Cloud mode starts empty and loads real conversations; local mode keeps
  // the original demo inquiries.
  List<_OwnerInquiry> _inquiries = AppRepository.isCloud
      ? <_OwnerInquiry>[]
      : const [
          _OwnerInquiry('JA', 'Jeily Ann Merhan', 'Pwde po bang mag visit ma...', '9:37 AM'),
          _OwnerInquiry('GP', 'Georgie Paras', "I'm interested po sa dorm.", '7:00 PM'),
          _OwnerInquiry('NH', 'Nicole Hepuller', 'Pwde ka naman mag vis...', '9:37 AM'),
        ];
  String _greetName = AppRepository.isCloud
      ? AppRepository.greetingName(
          name: CloudRepository.userName,
          email: CloudRepository.userEmail,
        )
      : 'Edmar';
  bool _loadingProperties = AppRepository.isCloud;
  String? _propertiesError;
  RealtimeNotifier? _notifier;

  bool _isUnread(_OwnerInquiry i) =>
      i.conversationId != null ? i.unread : !_readInquiries.contains(i.name);

  @override
  void initState() {
    super.initState();
    _loadProperties();
    _loadReadInquiries();
    _loadCloudInquiries();
    _loadGreeting();
    _notifier = RealtimeNotifier(
      isOwner: true,
      onMessagesChanged: _loadCloudInquiries,
      onReservationsChanged: _loadProperties,
      onNotify: (notice) {
        if (!mounted) return;
        showRealtimeBanner(
          context,
          notice,
          onView: () {
            if (!mounted) return;
            if (notice.kind == NoticeKind.message) {
              setState(() => _tab = 1);
              _loadCloudInquiries();
            } else {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ReservationsScreen(owner: true),
                ),
              );
            }
          },
        );
      },
    )..start();
  }

  @override
  void dispose() {
    _notifier?.dispose();
    super.dispose();
  }

  Future<void> _loadGreeting() async {
    if (!AppRepository.isCloud) return;
    final profile = await AppRepository.getProfile(true);
    if (!mounted) return;
    setState(() {
      _greetName = AppRepository.greetingName(
        name: profile['name'],
        email: profile['email'],
      );
    });
  }

  Future<void> _loadCloudInquiries() async {
    if (!AppRepository.isCloud) return;
    try {
      final chats = await CloudRepository.conversations(owner: true);
      if (!mounted) return;
      setState(() {
        _inquiries = chats
            .map((c) => _OwnerInquiry(
                  c.initials,
                  c.peerName,
                  c.preview,
                  c.timeLabel,
                  conversationId: c.conversationId,
                  unread: c.unread,
                  dormName: c.dormName,
                ))
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _loadReadInquiries() async {
    final names = await AppRepository.getReadInquiries();
    if (!mounted) return;
    setState(() {
      _readInquiries
        ..clear()
        ..addAll(names);
    });
  }

  Future<void> _loadProperties() async {
    try {
      final properties = await AppRepository.getProperties();
      if (!mounted) return;
      setState(() {
        _loadingProperties = false;
        _propertiesError = null;
        _properties
          ..clear()
          ..addAll(properties);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingProperties = false;
        _propertiesError = CloudRepository.describe(e);
      });
    }
  }

  Future<void> _saveProperties() async {
    await AppRepository.setProperties(_properties);
  }

  Future<void> _showPropertyDialog({Dorm? existing}) async {
    final ownerName = AppRepository.isCloud && existing == null
        ? (await AppRepository.getProfile(true))['name']
        : null;
    if (!mounted) return;
    // The form saves by itself (so it can show progress and keep the
    // owner's input if something fails) and closes when it succeeds.
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => OwnerPropertyFormScreen(
          existing: existing,
          defaultHostName: ownerName,
          onSave: (dorm, photo) => _savePropertyFromForm(existing, dorm, photo),
        ),
      ),
    );
  }

  /// Uploads the new photo (if any), then saves the property. Throws on
  /// failure so the form can show the error and stay open.
  Future<void> _savePropertyFromForm(
      Dorm? existing, Dorm dorm, PropertyPhoto? photo) async {
    var property = dorm;
    if (photo != null) {
      final url = await AppRepository.uploadPropertyPhoto(
        photo.bytes,
        extension: photo.extension,
        contentType: photo.contentType,
      );
      property = property.copyWith(image: url);
    }
    if (AppRepository.isCloud) {
      await AppRepository.saveProperty(property);
      await _loadProperties();
    } else {
      if (!mounted) return;
      setState(() {
        if (existing == null) {
          _properties.add(property);
        } else {
          final index = _properties.indexOf(existing);
          if (index >= 0) {
            _properties[index] = property;
          }
        }
      });
      await _saveProperties();
    }
  }

  Future<void> _deleteProperty(Dorm property) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete property'),
        content: Text('Remove ${property.name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true) {
      if (AppRepository.isCloud) {
        try {
          await AppRepository.deleteProperty(property);
          await _loadProperties();
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Could not delete property. ${CloudRepository.describe(e)}'),
            ));
          }
        }
      } else {
        setState(() => _properties.remove(property));
        await _saveProperties();
      }
    }
  }

  Future<void> _openMenu() async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black12,
      builder: (context) {
        return Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.only(top: 92, right: 18),
            child: Material(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: 200,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: context.pal.surface,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 16,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _menuItem(Icons.person, 'Profile', () {
                      Navigator.of(context).pop();
                      Navigator.of(context)
                          .push(
                            MaterialPageRoute(builder: (_) => const OwnerProfileScreen()),
                          )
                          .then((_) => _loadGreeting());
                    }),
                    _menuItem(Icons.event_note_outlined, 'Reservations', () {
                      Navigator.of(context).pop();
                      Navigator.of(context)
                          .push(
                            MaterialPageRoute(
                              builder: (_) => const ReservationsScreen(owner: true),
                            ),
                          )
                          .then((_) => _loadProperties());
                    }),
                    _menuItem(Icons.settings, 'Settings', () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(roleLabel: 'Owner'),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _menuItem(IconData icon, String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: context.pal.accent),
            const SizedBox(width: 10),
            Text(title, style: bodyStyle(15, weight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return Scaffold(
      backgroundColor: context.pal.bg,
      body: _tab == 0 ? _roomsBody(s) : _inquiriesBody(s),
      bottomNavigationBar: _bottomNav(s),
    );
  }

  Widget _roomsBody(double s) {
    final properties = _properties.isEmpty && !AppRepository.isCloud
        ? <Dorm>[sampleDorms.first]
        : _properties;
    final rooms = properties
        .expand((property) =>
            property.rooms.map((room) => (dorm: property, room: room)))
        .toList();
    final availableBeds =
        rooms.fold<int>(0, (sum, r) => sum + r.room.availableSlots);
    final totalBeds = rooms.fold<int>(0, (sum, r) => sum + r.room.totalSlots);
    final newInquiries = _inquiries.where(_isUnread).length;

    return SafeArea(
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.blue,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(26 * s),
                bottomRight: Radius.circular(26 * s),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            padding: EdgeInsets.fromLTRB(16 * s, 14 * s, 14 * s, 16 * s),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hi, $_greetName',
                          style: headlineStyle(34 * s,
                              color: Colors.white, weight: FontWeight.w700)),
                      Text('Mars Street  |  Happy House Dorm',
                          style: bodyStyle(13 * s,
                              color: Colors.white, weight: FontWeight.w800)),
                    ],
                  ),
                ),
                IconButton(
                    onPressed: _openMenu,
                    icon: Icon(Icons.menu, color: Colors.white, size: 32 * s)),
              ],
            ),
          ),
          Expanded(
            child: _loadingProperties
                ? const Center(child: CircularProgressIndicator())
                : _propertiesError != null
                ? _OwnerEmptyState(
                    s: s,
                    icon: Icons.wifi_off_rounded,
                    title: 'Couldn\'t load your properties',
                    subtitle: _propertiesError!,
                    action: ElevatedButton(
                      onPressed: () {
                        setState(() => _loadingProperties = true);
                        _loadProperties();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blue,
                        elevation: 0,
                      ),
                      child: Text('Try again',
                          style: bodyStyle(15 * s,
                              color: Colors.white, weight: FontWeight.w900)),
                    ),
                  )
                : properties.isEmpty
                ? _OwnerEmptyState(
                    s: s,
                    icon: Icons.apartment_outlined,
                    title: 'No Properties Yet',
                    subtitle:
                        'Add room entries so students can see your listings.',
                    action: ElevatedButton.icon(
                      onPressed: () => _showPropertyDialog(),
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: Text('Add property',
                          style: bodyStyle(15 * s,
                              color: Colors.white, weight: FontWeight.w900)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        elevation: 0,
                      ),
                    ),
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(14 * s, 12 * s, 14 * s, 100 * s),
                    children: [
                      Text('Quick Metrics', style: headlineStyle(18 * s, weight: FontWeight.w700)),
                      SizedBox(height: 10 * s),
                      Row(
                        children: [
                          Expanded(
                            child: _metricCard(s, '$availableBeds / $totalBeds', 'Available Beds', outlined: true),
                          ),
                          SizedBox(width: 12 * s),
                          Expanded(
                            child: _metricCard(s, '$newInquiries', 'New Inquiries', outlined: false),
                          ),
                        ],
                      ),
                      SizedBox(height: 16 * s),
                      Row(
                        children: [
                          Expanded(
                            child: Text('My Properties',
                                style: headlineStyle(18 * s,
                                    weight: FontWeight.w700)),
                          ),
                          TextButton.icon(
                            onPressed: () => _showPropertyDialog(),
                            icon: Icon(Icons.add, color: context.pal.accent),
                            label: Text('Add',
                                style: bodyStyle(14 * s,
                                    color: context.pal.accent,
                                    weight: FontWeight.w900)),
                          ),
                        ],
                      ),
                      Text('Edit status to sync live with students',
                          style: bodyStyle(13 * s,
                              color: context.pal.muted,
                              weight: FontWeight.w700)),
                      SizedBox(height: 10 * s),
                      if (_properties.isNotEmpty)
                        ..._properties.map((property) => Padding(
                              padding: EdgeInsets.only(bottom: 10 * s),
                              child: Container(
                                padding: EdgeInsets.all(10 * s),
                                decoration: BoxDecoration(
                                  color: context.pal.surface,
                                  borderRadius: BorderRadius.circular(14 * s),
                                  border: Border.all(
                                      color: context.pal.line, width: 1.6),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(property.name,
                                              style: bodyStyle(16 * s,
                                                  weight: FontWeight.w900)),
                                          Text(property.address,
                                              style: bodyStyle(12 * s,
                                                  color: context.pal.muted,
                                                  weight: FontWeight.w700)),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit property',
                                      onPressed: () =>
                                          _showPropertyDialog(existing: property),
                                      icon: Icon(Icons.edit_outlined,
                                          color: context.pal.accent),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete property',
                                      onPressed: () =>
                                          _deleteProperty(property),
                                      icon: const Icon(Icons.delete_outline,
                                          color: AppColors.red),
                                    ),
                                  ],
                                ),
                              ),
                            )),
                      ...rooms.map((entry) => Padding(
                            padding: EdgeInsets.only(bottom: 10 * s),
                            child: _roomCard(s, entry.room, entry.dorm),
                          )),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _metricCard(double s, String value, String label, {required bool outlined}) {
    return Container(
      height: 88 * s,
      decoration: BoxDecoration(
        color: context.pal.surface,
        borderRadius: BorderRadius.circular(14 * s),
        border: Border.all(color: context.pal.line, width: 1.7),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value,
              style: headlineStyle(36 * s,
                  color: context.pal.ink, weight: FontWeight.w700)),
          Text(label,
              style: bodyStyle(14 * s,
                  color: context.pal.soft,
                  weight: outlined ? FontWeight.w800 : FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _roomCard(double s, Room room, Dorm dorm) {
    return Container(
      padding: EdgeInsets.all(10 * s),
      decoration: BoxDecoration(
        color: context.pal.surface,
        borderRadius: BorderRadius.circular(14 * s),
        border: Border.all(color: context.pal.line, width: 1.6),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10 * s),
            child: DormImage(
              dorm.image,
              width: 78 * s,
              height: 78 * s,
            ),
          ),
          SizedBox(width: 10 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(room.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: bodyStyle(16 * s, weight: FontWeight.w900)),
                Text('${room.capacityLabel}  |  \u20B1${formatPeso(room.price)} / month',
                    style: bodyStyle(13 * s,
                        color: context.pal.soft, weight: FontWeight.w700)),
                SizedBox(height: 6 * s),
                Row(
                  children: [
                    Text('Status:',
                        style: bodyStyle(14 * s,
                            color: context.pal.soft, weight: FontWeight.w900)),
                    SizedBox(width: 6 * s),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10 * s, vertical: 2 * s),
                      decoration: BoxDecoration(
                        color: context.pal.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF7CB2FF), width: 1.2),
                      ),
                      child: Text(
                        room.status == RoomStatus.full
                            ? 'Full'
                            : '${room.availableSlots}/${room.totalSlots} free',
                        style: bodyStyle(12 * s,
                            color: context.pal.accent, weight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 8 * s),
          ElevatedButton(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) =>
                        OwnerRoomEditScreen(room: room, dormName: dorm.name)),
              );
              if (mounted) _loadProperties();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8 * s),
                side: BorderSide(color: context.pal.line, width: 1.4),
              ),
            ),
            child: Text('Edit',
                style: bodyStyle(15 * s,
                    color: Colors.white, weight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _inquiriesBody(double s) {
    return SafeArea(
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.blue,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(26 * s),
                bottomRight: Radius.circular(26 * s),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            padding: EdgeInsets.fromLTRB(16 * s, 14 * s, 14 * s, 16 * s),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hi, $_greetName',
                          style: headlineStyle(34 * s,
                              color: Colors.white, weight: FontWeight.w700)),
                      Text('Mars Street  |  Happy House Dorm',
                          style: bodyStyle(13 * s,
                              color: Colors.white, weight: FontWeight.w800)),
                    ],
                  ),
                ),
                IconButton(
                    onPressed: _openMenu,
                    icon: Icon(Icons.menu, color: Colors.white, size: 32 * s)),
              ],
            ),
          ),
          SizedBox(height: 14 * s),
          Expanded(
            child: _inquiries.isEmpty
                ? _OwnerEmptyState(
                    s: s,
                    icon: Icons.mark_email_unread_outlined,
                    title: 'No Inquiries Yet',
                    subtitle: 'Incoming messages from students will show here.',
                  )
                : ListView.separated(
                    padding: EdgeInsets.symmetric(horizontal: 14 * s),
                    itemBuilder: (_, i) => InkWell(
                      onTap: () async {
                        final navigator = Navigator.of(context);
                        final inquiry = _inquiries[i];
                        if (inquiry.conversationId != null) {
                          try {
                            await CloudRepository.markRead(inquiry.conversationId!);
                          } catch (_) {}
                        } else {
                          setState(() => _readInquiries.add(inquiry.name));
                          await AppRepository.setReadInquiries(_readInquiries.toList());
                        }
                        if (!mounted) return;
                        await navigator.push(
                          MaterialPageRoute(
                            builder: (_) => StudentChatScreen(
                              peerName: inquiry.name,
                              conversationId: inquiry.conversationId,
                              subtitle: inquiry.conversationId != null
                                  ? (inquiry.dormName.isNotEmpty
                                      ? inquiry.dormName
                                      : 'Inquiry')
                                  : null,
                            ),
                          ),
                        );
                        // Messages read while the chat was open count as read.
                        if (inquiry.conversationId != null) {
                          try {
                            await CloudRepository.markRead(
                                inquiry.conversationId!);
                          } catch (_) {}
                        }
                        if (mounted) {
                          // Pull in anything that arrived while chatting.
                          _loadCloudInquiries();
                        }
                      },
                      borderRadius: BorderRadius.circular(18 * s),
                      child: _OwnerInquiryCard(
                        s: s,
                        data: _inquiries[i],
                        unread: _isUnread(_inquiries[i]),
                      ),
                    ),
                    separatorBuilder: (_, __) => SizedBox(height: 12 * s),
                    itemCount: _inquiries.length,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _bottomNav(double s) {
    return Container(
      decoration: BoxDecoration(
        color: context.pal.surface,
        border: Border(top: BorderSide(color: context.pal.divider, width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _navItem(s, 0, Icons.grid_view_rounded, 'Rooms', badge: null),
            _navItem(
              s,
              1,
              Icons.chat_bubble_outline_rounded,
              'Inquiries',
              badge: _inquiries.where(_isUnread).length,
            ),
          ],
        ),
      ),
    );
  }

  Widget _navItem(double s, int index, IconData icon, String label, {int? badge}) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => _tab = index);
          if (index == 1) _loadCloudInquiries();
        },
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 10 * s),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon,
                      size: 30 * s,
                      color: selected ? context.pal.accent : context.pal.deep),
                  if (badge != null && badge > 0)
                    Positioned(
                      right: -8,
                      top: -6,
                      child: Text('$badge',
                          style: bodyStyle(14 * s,
                              color: AppColors.red, weight: FontWeight.w900)),
                    ),
                ],
              ),
              SizedBox(height: 4 * s),
              Text(
                label,
                style: bodyStyle(12 * s,
                    color: selected ? context.pal.accent : context.pal.ink,
                    weight: selected ? FontWeight.w900 : FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class OwnerRoomEditScreen extends StatefulWidget {
  final Room room;
  final String dormName;
  const OwnerRoomEditScreen(
      {super.key, required this.room, this.dormName = 'Happy House Dorm'});

  @override
  State<OwnerRoomEditScreen> createState() => _OwnerRoomEditScreenState();
}

class _OwnerRoomEditScreenState extends State<OwnerRoomEditScreen> {
  late final TextEditingController _labelCtrl;
  late bool _active;
  late int _occupied;
  late int _rate;
  bool _saving = false;

  // Real bed count of this room (it was hard-coded to 4, so a solo room
  // could be saved as "3/4 occupied").
  int get _total => widget.room.totalSlots < 1 ? 1 : widget.room.totalSlots;

  @override
  void initState() {
    super.initState();
    final room = widget.room;
    _labelCtrl = TextEditingController(text: room.name);
    _active = room.status != RoomStatus.full;
    _occupied = (room.totalSlots - room.availableSlots).clamp(0, _total);
    _rate = room.price;
    if (!_cloudRoom) _loadRoomStatus();
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  bool get _cloudRoom => AppRepository.isCloud && widget.room.id.isNotEmpty;

  Future<void> _loadRoomStatus() async {
    final status = await AppRepository.getRoomStatus(widget.room.name);
    final details = await AppRepository.getRoomDetails(widget.room.name);
    if (!mounted) return;
    setState(() {
      if (status != null) _active = status != 'fully_occupied';
      final occupied = details['occupied'] as int?;
      if (occupied != null) _occupied = occupied.clamp(0, _total);
      _rate = details['rate'] as int? ?? _rate;
    });
  }

  Future<void> _saveRoomStatus() async {
    if (_saving) return;
    if (_cloudRoom) {
      setState(() => _saving = true);
      try {
        await AppRepository.updateRoom(
          widget.room,
          name: _labelCtrl.text,
          active: _active,
          occupied: _occupied,
          rate: _rate,
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not save room. ${CloudRepository.describe(e)}'),
        ));
        return;
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      return;
    }
    await AppRepository.setRoomStatus(
      widget.room.name,
      _active ? 'active' : 'fully_occupied',
    );
    await AppRepository.setRoomDetails(
      widget.room.name,
      occupied: _occupied,
      rate: _rate,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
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
                    icon: Icon(Icons.arrow_back_ios_new,
                        color: Colors.white, size: 22 * s),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Edit room',
                            style: headlineStyle(32 * s,
                                color: Colors.white, weight: FontWeight.w700)),
                        Text(widget.dormName,
                            style: bodyStyle(12 * s,
                                color: Colors.white70, weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(14 * s, 12 * s, 14 * s, 20 * s),
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: Text(widget.dormName,
                              style: headlineStyle(32 * s, weight: FontWeight.w700))),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close,
                            color: context.pal.accent, size: 30 * s),
                      ),
                    ],
                  ),
                  SizedBox(height: 8 * s),
                  Text('Room Label', style: bodyStyle(14 * s, weight: FontWeight.w900)),
                  SizedBox(height: 6 * s),
                  _labelField(s),
                  SizedBox(height: 10 * s),
                  Text('Room Availability Status', style: bodyStyle(14 * s, weight: FontWeight.w900)),
                  SizedBox(height: 8 * s),
                  Row(
                    children: [
                      Expanded(
                        child: _statusButton(s, 'Active', _active, () => setState(() => _active = true)),
                      ),
                      SizedBox(width: 10 * s),
                      Expanded(
                        child: _statusButton(s, 'Fully Occupied', !_active,
                            () => setState(() => _active = false), red: true),
                      ),
                    ],
                  ),
                  SizedBox(height: 12 * s),
                  Row(
                    children: [
                      Expanded(
                        child: _numberPanel(
                          s,
                          'Occupied Beds',
                          '$_occupied/$_total',
                          left: () => setState(() {
                            if (_occupied > 0) _occupied--;
                          }),
                          right: () => setState(() {
                            if (_occupied < _total) _occupied++;
                          }),
                        ),
                      ),
                      SizedBox(width: 10 * s),
                      Expanded(
                        child: _numberPanel(
                          s,
                          'Monthly Rate',
                          '$_rate / mo',
                          left: () => setState(() {
                            if (_rate > 1500) _rate -= 100;
                          }),
                          right: () => setState(() => _rate += 100),
                          red: true,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 18 * s),
                  SizedBox(
                    height: 52 * s,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _saveRoomStatus,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12 * s)),
                      ),
                      icon: Icon(Icons.check_circle_outline,
                          size: 22 * s, color: Colors.white),
                      label: Text('Save Room Status',
                          style: bodyStyle(18 * s,
                              color: Colors.white, weight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _labelField(double s) {
    return TextField(
      controller: _labelCtrl,
      textAlign: TextAlign.center,
      style: bodyStyle(16 * s, weight: FontWeight.w900),
      decoration: InputDecoration(
        filled: true,
        fillColor: context.pal.surface,
        contentPadding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 10 * s),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12 * s),
          borderSide: const BorderSide(color: Color(0xFF6DA4F5), width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12 * s),
          borderSide: BorderSide(color: context.pal.accent, width: 2),
        ),
      ),
    );
  }

  Widget _statusButton(double s, String label, bool selected, VoidCallback onTap,
      {bool red = false}) {
    final activeColor = red ? AppColors.red : AppColors.blue;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12 * s),
      child: Container(
        height: 44 * s,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? activeColor : context.pal.surface,
          borderRadius: BorderRadius.circular(12 * s),
          border: Border.all(
            color: red ? AppColors.red : context.pal.deep,
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: bodyStyle(16 * s,
              color: selected ? Colors.white : context.pal.ink,
              weight: FontWeight.w900),
        ),
      ),
    );
  }

  Widget _numberPanel(double s, String title, String value,
      {required VoidCallback left,
      required VoidCallback right,
      bool red = false}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12 * s),
        border: Border.all(
            color: red ? const Color(0xFFFF6A6A) : const Color(0xFF6DA4F5), width: 2),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 6 * s),
            decoration: BoxDecoration(
              color: context.pal.card,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(10 * s),
                topRight: Radius.circular(10 * s),
              ),
              border: Border(
                  bottom: BorderSide(
                      color: red ? const Color(0xFFFF6A6A) : const Color(0xFF6DA4F5),
                      width: 1.4)),
            ),
            child: Text(title,
                textAlign: TextAlign.center,
                style: bodyStyle(15 * s, weight: FontWeight.w900)),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 10 * s),
            child: Row(
              children: [
                _roundBtn(s, Icons.remove, left),
                Expanded(
                  child: Text(value,
                      textAlign: TextAlign.center,
                      style: bodyStyle(20 * s, weight: FontWeight.w900)),
                ),
                _roundBtn(s, Icons.add, right),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(double s, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 24 * s,
        height: 24 * s,
        decoration: BoxDecoration(
          border: Border.all(color: context.pal.line, width: 1.4),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 14 * s),
      ),
    );
  }
}


class OwnerProfileScreen extends StatefulWidget {
  const OwnerProfileScreen({super.key});

  @override
  State<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends State<OwnerProfileScreen> {
  String _name = AppRepository.isCloud ? (CloudRepository.userName ?? '') : 'Kate Nicole Hepuller';
  String _email = AppRepository.isCloud ? (CloudRepository.userEmail ?? '') : 'katenicole@gmail.com';
  String _mobile = AppRepository.isCloud ? '' : '0912 - 345 - 6789';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await AppRepository.getProfile(true);
    if (!mounted) return;
    setState(() {
      _name = profile['name'] ?? '';
      _email = profile['email'] ?? '';
      _mobile = profile['mobile'] ?? '';
    });
  }

  Future<void> _editProfile() async {
    final nameController = TextEditingController(text: _name);
    final emailController = TextEditingController(text: _email);
    final mobileController = TextEditingController(text: _mobile);
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
              TextField(controller: emailController, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
              TextField(controller: mobileController, keyboardType: TextInputType.phone, inputFormatters: Validators.phoneFormatters, decoration: const InputDecoration(labelText: 'Mobile Number')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Save')),
        ],
      ),
    );
    final problem = result == true
        ? Validators.profileProblem(
            email: emailController.text, mobile: mobileController.text)
        : null;
    if (problem != null) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(problem)));
      }
    } else if (result == true) {
      final message = await AppRepository.setProfile(
        true,
        name: nameController.text.trim().isEmpty ? _name : nameController.text.trim(),
        email: emailController.text.trim().isEmpty ? _email : emailController.text.trim(),
        mobile: mobileController.text.trim().isEmpty ? _mobile : mobileController.text.trim(),
      );
      if (!mounted) return;
      if (message != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
      setState(() {
        _name = nameController.text.trim().isEmpty ? _name : nameController.text.trim();
        _email = emailController.text.trim().isEmpty ? _email : emailController.text.trim();
        _mobile = mobileController.text.trim().isEmpty ? _mobile : mobileController.text.trim();
      });
    }
    disposeLater([nameController, emailController, mobileController]);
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
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back_ios_new,
                        color: Colors.white, size: 22 * s),
                  ),
                  Expanded(
                    child: Text('My Profile',
                        textAlign: TextAlign.center,
                        style: bodyStyle(18 * s,
                            color: Colors.white, weight: FontWeight.w900)),
                  ),
                  SizedBox(width: 42 * s),
                ],
              ),
            ),
            SizedBox(height: 14 * s),
            Container(
              margin: EdgeInsets.symmetric(horizontal: 14 * s),
              padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 14 * s),
              decoration: BoxDecoration(
                color: context.pal.surface,
                borderRadius: BorderRadius.circular(18 * s),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 12,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 34 * s,
                    backgroundColor: AppColors.blue,
                    child: CircleAvatar(
                      radius: 30 * s,
                      backgroundColor: context.pal.surface,
                      child: Text(
                          AppRepository.initialsFor(name: _name, email: _email),
                          style: bodyStyle(22 * s,
                              color: context.pal.accent, weight: FontWeight.w900)),
                    ),
                  ),
                  SizedBox(height: 10 * s),
                  InkWell(
                    onTap: _editProfile,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                              () {
                                final display = AppRepository.displayName(
                                    name: _name, email: _email);
                                return display.isEmpty ? 'Add your name' : display;
                              }(),
                              style:
                                  bodyStyle(20 * s, weight: FontWeight.w900)),
                        ),
                        SizedBox(width: 6 * s),
                        Icon(Icons.edit_outlined,
                            size: 18 * s, color: context.pal.accent),
                      ],
                    ),
                  ),
                  SizedBox(height: 6 * s),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 16 * s, vertical: 3 * s),
                    decoration: BoxDecoration(
                      color: AppColors.yellow,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: context.pal.accent, width: 1.3),
                    ),
                    child: Text('Owner',
                        style: bodyStyle(14 * s,
                            color: AppColors.ink, weight: FontWeight.w900)),
                  ),
                ],
              ),
            ),
            SizedBox(height: 14 * s),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 14 * s),
              child: Column(
                children: [
                  _profileTile(s, Icons.email_outlined, 'Email', _email),
                  SizedBox(height: 10 * s),
                  _profileTile(
                      s, Icons.phone_android_outlined, 'Mobile Number', _mobile),
                  SizedBox(height: 10 * s),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(18 * s),
                    child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 12 * s),
                    decoration: BoxDecoration(
                      color: context.pal.surface,
                      borderRadius: BorderRadius.circular(18 * s),
                      border: Border.all(color: const Color(0xFFFF8C8C), width: 2),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32 * s,
                          height: 32 * s,
                          decoration: BoxDecoration(
                            color: context.pal.redTint,
                            borderRadius: BorderRadius.circular(8 * s),
                          ),
                          child: Icon(Icons.home, color: AppColors.red, size: 20 * s),
                        ),
                        SizedBox(width: 10 * s),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('See Properties',
                                  style: bodyStyle(16 * s, weight: FontWeight.w900)),
                              Text('Manage your listings',
                                  style: bodyStyle(14 * s,
                                      color: context.pal.muted, weight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, size: 28 * s),
                      ],
                    ),
                  ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileTile(double s, IconData icon, String title, String value) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 12 * s),
      decoration: BoxDecoration(
        color: context.pal.card,
        borderRadius: BorderRadius.circular(18 * s),
        border: Border.all(color: const Color(0xFF80B1F7), width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 36 * s,
            height: 36 * s,
            decoration: BoxDecoration(
              color: AppColors.blue,
              borderRadius: BorderRadius.circular(10 * s),
            ),
            child: Icon(icon, color: Colors.white, size: 22 * s),
          ),
          SizedBox(width: 10 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: bodyStyle(14 * s,
                        color: context.pal.muted, weight: FontWeight.w800)),
                Text(value, style: bodyStyle(16 * s, weight: FontWeight.w900)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


class _OwnerInquiryCard extends StatelessWidget {
  final double s;
  final _OwnerInquiry data;
  final bool unread;

  const _OwnerInquiryCard({required this.s, required this.data, this.unread = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 10 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18 * s),
        border: Border.all(color: const Color(0xFFFF7373), width: 1.6),
      ),
      child: Row(
        children: [
          Container(
            width: 44 * s,
            height: 44 * s,
            decoration: BoxDecoration(
              color: AppColors.blue,
              borderRadius: BorderRadius.circular(10 * s),
            ),
            alignment: Alignment.center,
            child: Text(
              data.initials,
              style: bodyStyle(18 * s,
                  color: AppColors.yellow, weight: FontWeight.w900),
            ),
          ),
          SizedBox(width: 10 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.name, style: bodyStyle(16 * s, weight: FontWeight.w900)),
                Text(data.preview,
                    style: bodyStyle(14 * s,
                        color: context.pal.soft, weight: FontWeight.w700)),
              ],
            ),
          ),
          Column(
            children: [
              Text(data.time,
                  style: bodyStyle(13 * s,
                      color: context.pal.soft, weight: FontWeight.w800)),
              SizedBox(height: 8 * s),
              if (unread)
                Container(
                  width: 8 * s,
                  height: 8 * s,
                  decoration: const BoxDecoration(
                    color: AppColors.red,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}


class _OwnerInquiry {
  final String initials;
  final String name;
  final String preview;
  final String time;

  /// Supabase conversation id (null for the local demo inquiries).
  final String? conversationId;
  final bool unread;
  final String dormName;

  const _OwnerInquiry(
    this.initials,
    this.name,
    this.preview,
    this.time, {
    this.conversationId,
    this.unread = false,
    this.dormName = '',
  });
}

class _OwnerEmptyState extends StatelessWidget {
  final double s;
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const _OwnerEmptyState({
    required this.s,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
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
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: bodyStyle(14 * s,
                  color: context.pal.muted, weight: FontWeight.w700),
            ),
            if (action != null) ...[
              SizedBox(height: 14 * s),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// A photo the owner picked in the form, waiting to be uploaded.
class PropertyPhoto {
  final Uint8List bytes;
  final String extension; // jpg, png or webp
  final String contentType;

  const PropertyPhoto({
    required this.bytes,
    required this.extension,
    required this.contentType,
  });
}

class OwnerPropertyFormScreen extends StatefulWidget {
  final Dorm? existing;
  final String? defaultHostName;

  /// Saves the property (and uploads the photo). The form shows a spinner
  /// while this runs, closes when it succeeds and stays open with the
  /// error message when it throws.
  final Future<void> Function(Dorm dorm, PropertyPhoto? photo) onSave;

  const OwnerPropertyFormScreen({
    super.key,
    this.existing,
    this.defaultHostName,
    required this.onSave,
  });

  @override
  State<OwnerPropertyFormScreen> createState() =>
      _OwnerPropertyFormScreenState();
}

class _OwnerPropertyFormScreenState extends State<OwnerPropertyFormScreen> {
  static const _maxPhotoBytes = 5 * 1024 * 1024;
  static const _fieldBorder = Color(0xFF6DA4F5);
  static const _roomTypes = ['Bedspace', 'Shared', 'Single'];
  static const _inclusionOptions = [
    'Air conditioned Rooms',
    '24/7 CCTV',
    'A quiet Study Area',
    'WIFI 150 Mbps',
    'Shared Kitchen',
    'Laundry Area',
    'Private Bathroom',
    'Electric Fan',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _roomNameCtrl;
  late int _totalSlots;
  late String _roomType;
  final Set<String> _inclusions = {};

  /// Photo already saved on the property (asset path or URL). Null when
  /// there is none or the owner removed it.
  String? _existingImage;

  /// Photo picked in this form, not uploaded yet.
  PropertyPhoto? _newPhoto;
  String? _photoError;
  late LatLng _location;
  final MapController _mapCtrl = MapController();
  bool _saving = false;

  static const _defaultLocation = LatLng(13.7586, 121.0515);

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _addressCtrl = TextEditingController(text: e?.address ?? '');
    _priceCtrl = TextEditingController(text: e != null ? '${e.price}' : '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _roomNameCtrl = TextEditingController();
    _roomType = _roomTypes.contains(e?.roomType) ? e!.roomType : 'Bedspace';
    final img = e?.image?.trim();
    _existingImage = (img == null || img.isEmpty) ? null : img;
    _location = e != null ? LatLng(e.latitude, e.longitude) : _defaultLocation;
    _totalSlots = 4;
    if (e != null) _inclusions.addAll(e.inclusions);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    _roomNameCtrl.dispose();
    _mapCtrl.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- photo

  Future<void> _pickPhoto() async {
    if (_saving) return;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 82,
      );
      if (file == null) return; // cancelled
      final ext = file.name.contains('.')
          ? file.name.split('.').last.toLowerCase()
          : '';
      final contentType = switch (ext) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => null,
      };
      if (contentType == null) {
        setState(() => _photoError = 'Please choose a JPG, PNG or WebP photo.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > _maxPhotoBytes) {
        setState(() => _photoError = 'That photo is too large. Maximum is 5 MB.');
        return;
      }
      setState(() {
        _photoError = null;
        _newPhoto = PropertyPhoto(
          bytes: bytes,
          extension: ext == 'jpeg' ? 'jpg' : ext,
          contentType: contentType,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _photoError = 'Could not open the photo. Please try again.');
    }
  }

  void _removePhoto() => setState(() {
        _newPhoto = null;
        _existingImage = null;
        _photoError = null;
      });

  // ------------------------------------------------------------ submit

  Future<void> _submit() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final price = int.parse(_priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
    final name = _nameCtrl.text.trim();
    final desc = _descCtrl.text.trim().isEmpty
        ? 'Dormitory managed by this owner.'
        : _descCtrl.text.trim();
    final e = widget.existing;
    final host = e?.hostName ??
        ((widget.defaultHostName ?? '').trim().isNotEmpty
            ? widget.defaultHostName!.trim()
            : 'Dorm Owner');
    final roomLabel = _roomNameCtrl.text.trim().isEmpty
        ? '$name - Room 1'
        : _roomNameCtrl.text.trim();

    final dorm = Dorm(
      id: e?.id ?? '',
      ownerId: e?.ownerId ?? '',
      name: name,
      address: _addressCtrl.text.trim(),
      price: price,
      roomType: _roomType,
      // A newly picked photo is uploaded by onSave and replaces this.
      image: _newPhoto != null ? e?.image : _existingImage,
      description: desc,
      slotsAvailable: e?.slotsAvailable ?? _totalSlots,
      hostName: host,
      isVerifiedHost: e?.isVerifiedHost ?? false,
      inclusions: _inclusions.toList(),
      latitude: _location.latitude,
      longitude: _location.longitude,
      rooms: e?.rooms ??
          [
            Room(
              name: roomLabel,
              capacityLabel: '$_totalSlots pax $_roomType',
              price: price,
              availableSlots: _totalSlots,
              totalSlots: _totalSlots,
              status: RoomStatus.available,
            ),
          ],
    );

    setState(() => _saving = true);
    try {
      await widget.onSave(dorm, _newPhoto);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (err) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(CloudRepository.describe(err))),
      );
    }
  }

  // ---------------------------------------------------------------- UI

  InputDecoration _inputDeco(double s, String hint) => InputDecoration(
        hintText: hint,
        hintStyle:
            bodyStyle(14 * s, color: context.pal.hint, weight: FontWeight.w700),
        filled: true,
        fillColor: context.pal.surface,
        contentPadding:
            EdgeInsets.symmetric(horizontal: 14 * s, vertical: 12 * s),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12 * s),
          borderSide: const BorderSide(color: _fieldBorder, width: 1.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12 * s),
          borderSide: BorderSide(color: context.pal.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12 * s),
          borderSide: const BorderSide(color: AppColors.red, width: 1.8),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12 * s),
          borderSide: const BorderSide(color: AppColors.red, width: 2),
        ),
      );

  Widget _section(double s, String title, {String? subtitle}) => Padding(
        padding: EdgeInsets.only(bottom: 10 * s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: headlineStyle(18 * s, weight: FontWeight.w700)),
            if (subtitle != null)
              Padding(
                padding: EdgeInsets.only(top: 3 * s),
                child: Text(subtitle,
                    style: bodyStyle(13 * s,
                        color: context.pal.muted, weight: FontWeight.w700)),
              ),
          ],
        ),
      );

  Widget _label(double s, String text, {bool required = false}) => Padding(
        padding: EdgeInsets.only(bottom: 6 * s),
        child: Text.rich(
          TextSpan(
            text: text,
            style: bodyStyle(14 * s, weight: FontWeight.w900),
            children: [
              if (required)
                TextSpan(
                  text: ' *',
                  style: bodyStyle(14 * s,
                      color: AppColors.red, weight: FontWeight.w900),
                ),
            ],
          ),
        ),
      );

  Widget _photoPicker(double s, {double height = 190}) {
    final hasPhoto = _newPhoto != null || _existingImage != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: _pickPhoto,
          child: Container(
            height: height * s,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: context.pal.fieldFill,
              borderRadius: BorderRadius.circular(14 * s),
              border: Border.all(
                color: _photoError != null ? AppColors.red : _fieldBorder,
                width: 1.8,
              ),
            ),
            child: !hasPhoto
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined,
                          size: 44 * s, color: context.pal.deep),
                      SizedBox(height: 8 * s),
                      Text('Tap to upload a photo',
                          style: bodyStyle(15 * s,
                              color: context.pal.deep,
                              weight: FontWeight.w900)),
                      SizedBox(height: 2 * s),
                      Text('JPG, PNG or WebP, up to 5 MB',
                          style: bodyStyle(12 * s,
                              color: context.pal.slate,
                              weight: FontWeight.w700)),
                    ],
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_newPhoto != null)
                        Image.memory(_newPhoto!.bytes, fit: BoxFit.cover)
                      else
                        DormImage(_existingImage),
                      Positioned(
                        top: 8 * s,
                        right: 8 * s,
                        child: Material(
                          color: context.pal.muted,
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Remove photo',
                            icon: const Icon(Icons.close,
                                color: Colors.white, size: 18),
                            onPressed: _saving ? null : _removePhoto,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 8 * s,
                        right: 8 * s,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 12 * s, vertical: 6 * s),
                          decoration: BoxDecoration(
                            color: context.pal.muted,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.edit_outlined,
                                  color: Colors.white, size: 15 * s),
                              SizedBox(width: 6 * s),
                              Text('Change photo',
                                  style: bodyStyle(12 * s,
                                      color: Colors.white,
                                      weight: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (_photoError != null)
          Padding(
            padding: EdgeInsets.only(top: 6 * s, left: 4 * s),
            child: Text(_photoError!,
                style: bodyStyle(12 * s,
                    color: AppColors.red, weight: FontWeight.w800)),
          )
        else
          Padding(
            padding: EdgeInsets.only(top: 6 * s, left: 4 * s),
            child: Text('A clear photo helps students choose your dorm.',
                style: bodyStyle(12 * s,
                    color: context.pal.muted, weight: FontWeight.w700)),
          ),
      ],
    );
  }

  // ----------------------------------------------------------- sections

  Widget _gap(double s) => SizedBox(height: 14 * s);

  /// Two fields side by side (desktop).
  Widget _pair(double s, Widget a, Widget b) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: a),
          SizedBox(width: 16 * s),
          Expanded(child: b),
        ],
      );

  /// A titled white card (desktop) holding one group of fields.
  Widget _card(double s, String title, Widget child, {String? subtitle}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20 * s),
      decoration: BoxDecoration(
        color: context.pal.surface,
        borderRadius: BorderRadius.circular(16 * s),
        border: Border.all(color: context.pal.line, width: 1.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section(s, title, subtitle: subtitle),
          child,
        ],
      ),
    );
  }

  Widget _nameField(double s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(s, 'Dorm Name', required: true),
          TextFormField(
            controller: _nameCtrl,
            enabled: !_saving,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: _inputDeco(s, 'e.g. Happy House Dorm'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter a dorm name' : null,
          ),
        ],
      );

  Widget _addressField(double s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(s, 'Address', required: true),
          TextFormField(
            controller: _addressCtrl,
            enabled: !_saving,
            textInputAction: TextInputAction.next,
            decoration:
                _inputDeco(s, 'e.g. Mars Street, Golden Country Homes'),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Enter the dorm address'
                : null,
          ),
        ],
      );

  Widget _rateField(double s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(s, 'Monthly Rate (\u20B1)', required: true),
          TextFormField(
            controller: _priceCtrl,
            enabled: !_saving,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: _inputDeco(s, 'e.g. 3200'),
            validator: (v) {
              final n =
                  int.tryParse((v ?? '').replaceAll(RegExp(r'[^0-9]'), ''));
              if (n == null || n <= 0) {
                return 'Enter a valid monthly rate in pesos';
              }
              return null;
            },
          ),
        ],
      );

  Widget _roomTypeField(double s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(s, 'Room Type'),
          Wrap(
            spacing: 8 * s,
            runSpacing: 6 * s,
            children: _roomTypes.map((t) {
              final selected = _roomType == t;
              return ChoiceChip(
                label: Text(t,
                    style: bodyStyle(12.5 * s,
                        color: selected ? Colors.white : context.pal.ink,
                        weight: FontWeight.w800)),
                selected: selected,
                selectedColor: AppColors.blue,
                backgroundColor: context.pal.fieldFill,
                onSelected:
                    _saving ? null : (_) => setState(() => _roomType = t),
              );
            }).toList(),
          ),
        ],
      );

  Widget _aboutField(double s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(s, 'About This Dorm'),
          TextFormField(
            controller: _descCtrl,
            enabled: !_saving,
            maxLines: 3,
            decoration:
                _inputDeco(s, 'Describe distance to BatStateU, rules, etc.'),
          ),
        ],
      );

  Widget _inclusionsField(double s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(s, 'Inclusions'),
          Wrap(
            spacing: 8 * s,
            runSpacing: 6 * s,
            children: _inclusionOptions.map((inc) {
              final selected = _inclusions.contains(inc);
              return FilterChip(
                label: Text(inc,
                    style: bodyStyle(12 * s,
                        color: selected ? Colors.white : context.pal.ink,
                        weight: FontWeight.w700)),
                selected: selected,
                selectedColor: AppColors.blue,
                checkmarkColor: Colors.white,
                backgroundColor: context.pal.fieldFill,
                onSelected: _saving
                    ? null
                    : (on) => setState(() {
                          if (on) {
                            _inclusions.add(inc);
                          } else {
                            _inclusions.remove(inc);
                          }
                        }),
              );
            }).toList(),
          ),
        ],
      );

  Widget _roomLabelField(double s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(s, 'Room Label (optional)'),
          TextFormField(
            controller: _roomNameCtrl,
            enabled: !_saving,
            decoration: _inputDeco(s, 'e.g. Room 101').copyWith(
              helperText: 'Leave blank to use your dorm name + "Room 1".',
              helperMaxLines: 2,
              helperStyle: bodyStyle(12 * s,
                  color: context.pal.muted, weight: FontWeight.w600),
            ),
          ),
        ],
      );

  Widget _slotsField(double s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(s, 'Available Slots'),
          Row(
            children: [
              IconButton(
                onPressed: !_saving && _totalSlots > 1
                    ? () => setState(() => _totalSlots--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              SizedBox(
                width: 36 * s,
                child: Text('$_totalSlots',
                    textAlign: TextAlign.center,
                    style: bodyStyle(18 * s, weight: FontWeight.w900)),
              ),
              IconButton(
                onPressed: !_saving && _totalSlots < 12
                    ? () => setState(() => _totalSlots++)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      );

  Widget _locationPicker(double s, {double height = 210}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: height * s,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: context.pal.fieldFill,
            borderRadius: BorderRadius.circular(14 * s),
            border: Border.all(color: _fieldBorder, width: 1.8),
          ),
          child: FlutterMap(
            mapController: _mapCtrl,
            options: MapOptions(
              initialCenter: _location,
              initialZoom: 16,
              onTap: (_, point) {
                if (_saving) return;
                setState(() => _location = point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.dormhunt.app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _location,
                    width: 44,
                    height: 44,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_pin,
                      size: 44,
                      color: AppColors.red,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 6 * s),
        Row(
          children: [
            Icon(Icons.pin_drop_outlined, size: 16 * s, color: context.pal.muted),
            SizedBox(width: 4 * s),
            Expanded(
              child: Text(
                'Tap map to pin (${_location.latitude.toStringAsFixed(5)}, ${_location.longitude.toStringAsFixed(5)})',
                style: bodyStyle(12 * s,
                    color: context.pal.muted, weight: FontWeight.w700),
              ),
            ),
            TextButton(
              onPressed: _saving
                  ? null
                  : () {
                      setState(() => _location = _defaultLocation);
                      _mapCtrl.move(_defaultLocation, 16);
                    },
              child: Text(
                'Reset',
                style: bodyStyle(12 * s,
                    color: context.pal.accent, weight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _submitButton(double s, bool isEdit) => SizedBox(
        width: double.infinity,
        height: 52 * s,
        child: ElevatedButton.icon(
          onPressed: _saving ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.red,
            disabledBackgroundColor: AppColors.red.withValues(alpha: 0.6),
            elevation: 2,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12 * s)),
          ),
          icon: _saving
              ? SizedBox(
                  width: 20 * s,
                  height: 20 * s,
                  child: const CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white),
                )
              : Icon(Icons.check_circle_outline,
                  size: 22 * s, color: Colors.white),
          label: Text(
            _saving
                ? 'Saving...'
                : (isEdit ? 'Save Property' : 'Publish Property'),
            style: bodyStyle(18 * s,
                color: Colors.white, weight: FontWeight.w900),
          ),
        ),
      );

  Widget _header(double s, bool wide, bool isEdit) {
    // Back arrow and title stay at the far left of the window (like other
    // apps), no matter how wide the page is.
    return Container(
      width: double.infinity,
      color: AppColors.blue,
      padding: EdgeInsets.fromLTRB(
          (wide ? 16 : 10) * s, 12 * s, (wide ? 28 : 14) * s, 12 * s),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            icon: Icon(Icons.arrow_back_ios_new,
                color: Colors.white, size: 22 * s),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isEdit ? 'Edit Property' : 'Add Property',
                    style: headlineStyle(28 * s,
                        color: Colors.white, weight: FontWeight.w700)),
                Text('Tell students about your dorm',
                    style: bodyStyle(12 * s,
                        color: Colors.white70, weight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Phones and small tablets: one column.
  Widget _compactBody(double s, bool isEdit) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section(s, 'Property Photo'),
        _photoPicker(s),
        SizedBox(height: 20 * s),
        _section(s, 'Dorm Details'),
        _nameField(s),
        _gap(s),
        _addressField(s),
        _gap(s),
        _rateField(s),
        _gap(s),
        _roomTypeField(s),
        _gap(s),
        _aboutField(s),
        _gap(s),
        _inclusionsField(s),
        SizedBox(height: 20 * s),
        _section(s, 'Dorm Location',
            subtitle: 'Tap on the map to pin your exact dorm location.'),
        _locationPicker(s),
        if (!isEdit) ...[
          SizedBox(height: 20 * s),
          _section(s, 'First Room', subtitle: 'You can add more rooms later.'),
          _roomLabelField(s),
          _gap(s),
          _slotsField(s),
        ],
        SizedBox(height: 22 * s),
        _submitButton(s, isEdit),
      ],
    );
  }

  // Desktop: photo on the left, details in cards on the right.
  Widget _wideBody(double s, bool isEdit) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Column(
            children: [
              _card(
                s,
                'Property Photo',
                _photoPicker(s, height: 260),
              ),
              SizedBox(height: 20 * s),
              _card(
                s,
                'Dorm Location',
                _locationPicker(s, height: 220),
                subtitle: 'Tap on the map to pin your dorm.',
              ),
            ],
          ),
        ),
        SizedBox(width: 24 * s),
        Expanded(
          flex: 7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _card(
                s,
                'Dorm Details',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _pair(s, _nameField(s), _addressField(s)),
                    _gap(s),
                    _pair(s, _rateField(s), _roomTypeField(s)),
                    _gap(s),
                    _aboutField(s),
                    _gap(s),
                    _inclusionsField(s),
                  ],
                ),
              ),
              if (!isEdit) ...[
                SizedBox(height: 20 * s),
                _card(
                  s,
                  'First Room',
                  _pair(s, _roomLabelField(s), _slotsField(s)),
                  subtitle: 'You can add more rooms later.',
                ),
              ],
              SizedBox(height: 22 * s),
              _submitButton(s, isEdit),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    final wide = isWide(context);
    final isEdit = widget.existing != null;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: wide ? context.pal.card : context.pal.bg,
        body: SafeArea(
          child: Column(
            children: [
              _header(s, wide, isEdit),
              Expanded(
                // The whole page scrolls (scrollbar at the window edge), and
                // the content is centered with a maximum width.
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    (wide ? 28 : 16) * s,
                    (wide ? 24 : 16) * s,
                    (wide ? 28 : 16) * s,
                    32 * s,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(maxWidth: wide ? 1180 : 640),
                      child: Form(
                        key: _formKey,
                        child: wide
                            ? _wideBody(s, isEdit)
                            : _compactBody(s, isEdit),
                      ),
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
