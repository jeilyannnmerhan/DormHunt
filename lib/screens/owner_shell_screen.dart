import 'package:flutter/material.dart';

import '../models/dorm.dart';
import '../services/app_repository.dart';
import '../utils/validators.dart';
import '../services/cloud_repository.dart';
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
  String _greetName = AppRepository.isCloud ? 'there' : 'Edmar';
  bool _loadingProperties = AppRepository.isCloud;
  String? _propertiesError;

  bool _isUnread(_OwnerInquiry i) =>
      i.conversationId != null ? i.unread : !_readInquiries.contains(i.name);

  @override
  void initState() {
    super.initState();
    _loadProperties();
    _loadReadInquiries();
    _loadCloudInquiries();
    _loadGreeting();
  }

  Future<void> _loadGreeting() async {
    if (!AppRepository.isCloud) return;
    final profile = await AppRepository.getProfile(true);
    if (!mounted) return;
    final first = (profile['name'] ?? '').trim().split(' ').first;
    if (first.isNotEmpty) setState(() => _greetName = first);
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
    final nameController = TextEditingController(text: existing?.name ?? 'New Dorm');
    final addressController = TextEditingController(text: existing?.address ?? 'Mars Street');
    final priceController = TextEditingController(text: '${existing?.price ?? 3000}');
    final roomTypeController = TextEditingController(text: existing?.roomType ?? 'Bedspace');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'Add Property' : 'Edit Property'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Dorm name')),
              TextField(controller: addressController, decoration: const InputDecoration(labelText: 'Address')),
              TextField(controller: priceController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly rate')),
              TextField(controller: roomTypeController, decoration: const InputDecoration(labelText: 'Room type')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Save')),
        ],
      ),
    );
    final parsedPrice = int.tryParse(
        priceController.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (confirmed == true && (parsedPrice == null || parsedPrice <= 0)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Enter a monthly rate in pesos, e.g. 3000.')));
      }
    } else if (confirmed == true) {
      final price = parsedPrice!;
      final ownerName = AppRepository.isCloud && existing == null
          ? (await AppRepository.getProfile(true))['name']
          : null;
      final property = Dorm(
        id: existing?.id ?? '',
        ownerId: existing?.ownerId ?? '',
        name: nameController.text.trim().isEmpty ? 'New Dorm' : nameController.text.trim(),
        address: addressController.text.trim().isEmpty ? 'Mars Street' : addressController.text.trim(),
        price: price,
        roomType: roomTypeController.text.trim().isEmpty ? 'Bedspace' : roomTypeController.text.trim(),
        image: existing?.image ?? 'assets/images/dorm1.jpg',
        description: existing?.description ?? 'Dormitory managed by this owner.',
        slotsAvailable: existing?.slotsAvailable ?? 1,
        hostName: existing?.hostName ??
            ((ownerName ?? '').isNotEmpty ? ownerName! : 'Dorm Owner'),
        isVerifiedHost: existing?.isVerifiedHost ?? false,
        inclusions: existing?.inclusions ?? const [],
        rooms: existing?.rooms ?? [
          Room(
            name: '${nameController.text.trim().isEmpty ? 'New Dorm' : nameController.text.trim()} - Room 1',
            capacityLabel: '4 pax ${roomTypeController.text.trim().isEmpty ? 'Bedspace' : roomTypeController.text.trim()}',
            price: price,
            availableSlots: 1,
            totalSlots: 4,
            status: RoomStatus.available,
          ),
        ],
      );
      if (AppRepository.isCloud) {
        try {
          await AppRepository.saveProperty(property);
          await _loadProperties();
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Could not save property. ${CloudRepository.describe(e)}'),
            ));
          }
        }
      } else {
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
    disposeLater([
      nameController,
      addressController,
      priceController,
      roomTypeController,
    ]);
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
                  color: Colors.white,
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
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const OwnerProfileScreen()),
                      );
                    }),
                    _menuItem(Icons.event_note_outlined, 'Reservations', () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ReservationsScreen(owner: true),
                        ),
                      );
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
            Icon(icon, color: AppColors.blue),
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
      backgroundColor: Colors.white,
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
                            icon: const Icon(Icons.add, color: AppColors.blue),
                            label: Text('Add',
                                style: bodyStyle(14 * s,
                                    color: AppColors.blue,
                                    weight: FontWeight.w900)),
                          ),
                        ],
                      ),
                      Text('Edit status to sync live with students',
                          style: bodyStyle(13 * s,
                              color: Colors.black54,
                              weight: FontWeight.w700)),
                      SizedBox(height: 10 * s),
                      if (_properties.isNotEmpty)
                        ..._properties.map((property) => Padding(
                              padding: EdgeInsets.only(bottom: 10 * s),
                              child: Container(
                                padding: EdgeInsets.all(10 * s),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14 * s),
                                  border: Border.all(
                                      color: AppColors.line, width: 1.6),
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
                                                  color: Colors.black54,
                                                  weight: FontWeight.w700)),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit property',
                                      onPressed: () =>
                                          _showPropertyDialog(existing: property),
                                      icon: const Icon(Icons.edit_outlined,
                                          color: AppColors.blue),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(14 * s),
        border: Border.all(color: AppColors.line, width: 1.7),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value,
              style: headlineStyle(36 * s,
                  color: Colors.black, weight: FontWeight.w700)),
          Text(label,
              style: bodyStyle(14 * s,
                  color: Colors.black87,
                  weight: outlined ? FontWeight.w800 : FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _roomCard(double s, Room room, Dorm dorm) {
    return Container(
      padding: EdgeInsets.all(10 * s),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14 * s),
        border: Border.all(color: AppColors.line, width: 1.6),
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
                Text('${room.capacityLabel}  |  ₱${formatPeso(room.price)} / month',
                    style: bodyStyle(13 * s,
                        color: Colors.black87, weight: FontWeight.w700)),
                SizedBox(height: 6 * s),
                Row(
                  children: [
                    Text('Status:',
                        style: bodyStyle(14 * s,
                            color: Colors.black87, weight: FontWeight.w900)),
                    SizedBox(width: 6 * s),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10 * s, vertical: 2 * s),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF7CB2FF), width: 1.2),
                      ),
                      child: Text(
                        room.status == RoomStatus.full
                            ? 'Full'
                            : '${room.availableSlots}/${room.totalSlots} free',
                        style: bodyStyle(12 * s,
                            color: AppColors.blue, weight: FontWeight.w900),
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
                side: const BorderSide(color: AppColors.line, width: 1.4),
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
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFD9DFE9), width: 1.5)),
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
                      color: selected ? AppColors.blue : AppColors.darkBlue),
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
                    color: selected ? AppColors.blue : Colors.black,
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
    _active = room.status != RoomStatus.full;
    _occupied = (room.totalSlots - room.availableSlots).clamp(0, _total);
    _rate = room.price;
    if (!_cloudRoom) _loadRoomStatus();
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
      backgroundColor: Colors.white,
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
                            color: AppColors.blue, size: 30 * s),
                      ),
                    ],
                  ),
                  SizedBox(height: 8 * s),
                  Text('Room Label', style: bodyStyle(14 * s, weight: FontWeight.w900)),
                  SizedBox(height: 6 * s),
                  _field(s, widget.room.name),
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

  Widget _field(double s, String value) {
    return Container(
      height: 42 * s,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12 * s),
        border: Border.all(color: const Color(0xFF6DA4F5), width: 2),
      ),
      child: Text(value, style: bodyStyle(16 * s, weight: FontWeight.w900)),
    );
  }

  Widget _statusButton(double s, String label, bool selected, VoidCallback onTap,
      {bool red = false}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 44 * s,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? (red ? AppColors.red : Colors.white) : Colors.white,
          borderRadius: BorderRadius.circular(12 * s),
          border: Border.all(
            color: red ? AppColors.red : AppColors.darkBlue,
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: bodyStyle(16 * s,
              color: selected ? (red ? Colors.white : AppColors.ink) : AppColors.ink,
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
              color: const Color(0xFFF9FBFF),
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
          border: Border.all(color: AppColors.line, width: 1.4),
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
  String _name = AppRepository.isCloud ? '' : 'Kate Nicole Hepuller';
  String _email = AppRepository.isCloud ? '' : 'katenicole@gmail.com';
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
      backgroundColor: Colors.white,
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
                color: Colors.white,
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
                      backgroundColor: Colors.white,
                      child: Text(_ownerInitials(_name),
                          style: bodyStyle(22 * s,
                              color: AppColors.blue, weight: FontWeight.w900)),
                    ),
                  ),
                  SizedBox(height: 10 * s),
                  InkWell(
                    onTap: _editProfile,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(_name.isEmpty ? 'Add your name' : _name,
                              style:
                                  bodyStyle(20 * s, weight: FontWeight.w900)),
                        ),
                        SizedBox(width: 6 * s),
                        Icon(Icons.edit_outlined,
                            size: 18 * s, color: AppColors.blue),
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
                      border: Border.all(color: AppColors.blue, width: 1.3),
                    ),
                    child: Text('Owner',
                        style: bodyStyle(14 * s, weight: FontWeight.w900)),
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
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18 * s),
                      border: Border.all(color: const Color(0xFFFF8C8C), width: 2),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32 * s,
                          height: 32 * s,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFE6E6),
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
                                      color: Colors.black54, weight: FontWeight.w700)),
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
        color: const Color(0xFFF4F8FF),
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
                        color: Colors.black54, weight: FontWeight.w800)),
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
                        color: Colors.black87, weight: FontWeight.w700)),
              ],
            ),
          ),
          Column(
            children: [
              Text(data.time,
                  style: bodyStyle(13 * s,
                      color: Colors.black87, weight: FontWeight.w800)),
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
            Icon(icon, size: 56 * s, color: AppColors.blue),
            SizedBox(height: 10 * s),
            Text(title,
                textAlign: TextAlign.center,
                style: headlineStyle(22 * s, weight: FontWeight.w700)),
            SizedBox(height: 6 * s),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: bodyStyle(14 * s,
                  color: Colors.black54, weight: FontWeight.w700),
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

String _ownerInitials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}
