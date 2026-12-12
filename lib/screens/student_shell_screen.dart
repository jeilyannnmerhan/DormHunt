import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../models/dorm.dart';
import '../services/app_repository.dart';
import '../services/cloud_repository.dart';
import '../theme.dart';
import '../widgets/dorm_image.dart';
import 'reservations_screen.dart';
import 'dorm_detail_screen.dart';
import 'settings_screen.dart';

class StudentShellScreen extends StatefulWidget {
  const StudentShellScreen({super.key});

  @override
  State<StudentShellScreen> createState() => _StudentShellScreenState();
}

class _StudentShellScreenState extends State<StudentShellScreen> {
  int _tab = 0;
  bool _savedOnly = false;
  bool _compactHeader = false;
  String _query = '';
  String _price = 'Price Range';
  String _room = 'Room Type';

  final Set<String> _savedDormNames = {};
  // All browsable dorms (cloud rows, or on-device + bundled samples).
  // Cloud mode starts empty: showing the bundled samples first made fake
  // listings flash on screen before the real ones loaded.
  final List<Dorm> _customDorms =
  AppRepository.isCloud ? <Dorm>[] : [...sampleDorms];
  bool _loadingDorms = AppRepository.isCloud;
  String? _dormsError;
  List<ChatSummary> _cloudChats = [];
  String _greetName = AppRepository.isCloud
      ? AppRepository.greetingName(
    name: CloudRepository.userName,
    email: CloudRepository.userEmail,
  )
      : 'Jeily Ann';

  @override
  void initState() {
    super.initState();
    _loadSavedDorms();
    _loadCustomDorms();
    _loadGreeting();
    _loadCloudChats();
  }

  Future<void> _loadGreeting() async {
    if (!AppRepository.isCloud) return;
    final profile = await AppRepository.getProfile(false);
    if (!mounted) return;
    setState(() {
      _greetName = AppRepository.greetingName(
        name: profile['name'],
        email: profile['email'],
      );
    });
  }

  Future<void> _loadCloudChats() async {
    if (!AppRepository.isCloud) return;
    try {
      final chats = await CloudRepository.conversations(owner: false);
      if (!mounted) return;
      setState(() => _cloudChats = chats);
    } catch (_) {}
  }

  Future<void> _loadCustomDorms() async {
    try {
      final dorms = await AppRepository.getAllDorms();
      if (!mounted) return;
      setState(() {
        _loadingDorms = false;
        _dormsError = null;
        _customDorms
          ..clear()
          ..addAll(dorms);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingDorms = false;
        _dormsError = CloudRepository.describe(e);
      });
    }
  }

  Future<void> _refreshExplore() async {
    await Future.wait([_loadCustomDorms(), _loadSavedDorms()]);
  }

  Future<void> _loadSavedDorms() async {
    final names = await AppRepository.getSavedDorms();
    if (!mounted) return;
    setState(() => _savedDormNames
      ..clear()
      ..addAll(names));
  }

  static const _prices = [
    'Price Range',
    'Under P3,000',
    'P3,000 - P4,000',
    'Above P4,000',
  ];
  static const _rooms = ['Room Type', 'Single', 'Shared', 'Bedspace'];

  bool _matchesPrice(Dorm d) {
    switch (_price) {
      case 'Under P3,000':
        return d.price < 3000;
      case 'P3,000 - P4,000':
        return d.price >= 3000 && d.price <= 4000;
      case 'Above P4,000':
        return d.price > 4000;
      default:
        return true;
    }
  }

  List<Dorm> get _results {
    final q = _query.trim().toLowerCase();
    return _customDorms.where((d) {
      final text = '${d.name} ${d.address}'.toLowerCase();
      final isSaved = _savedDormNames.contains(d.key);
      return (_savedOnly ? isSaved : true) &&
          (q.isEmpty || text.contains(q)) &&
          _matchesPrice(d) &&
          (_room == 'Room Type' || d.roomType == _room);
    }).toList();
  }

  bool _handleExploreScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification.metrics.pixels <= 8 && _compactHeader) {
      setState(() => _compactHeader = false);
      return false;
    }

    if (notification is UserScrollNotification) {
      if (notification.direction == ScrollDirection.reverse &&
          notification.metrics.pixels > 24 &&
          !_compactHeader) {
        setState(() => _compactHeader = true);
      } else if (notification.direction == ScrollDirection.forward &&
          _compactHeader) {
        setState(() => _compactHeader = false);
      }
    }
    return false;
  }

  Future<void> _toggleSave(Dorm dorm) async {
    final nowSaved = !_savedDormNames.contains(dorm.key);
    setState(() {
      if (nowSaved) {
        _savedDormNames.add(dorm.key);
      } else {
        _savedDormNames.remove(dorm.key);
      }
    });
    if (AppRepository.isCloud && dorm.id.isNotEmpty) {
      final error = await AppRepository.setDormSaved(dorm.id, nowSaved);
      if (error != null && mounted) {
        setState(() {
          if (nowSaved) {
            _savedDormNames.remove(dorm.key);
          } else {
            _savedDormNames.add(dorm.key);
          }
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }
    await AppRepository.setSavedDorms(_savedDormNames.toList());
  }

  Future<void> _openProfile() async {
    final showSaved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StudentProfileScreen(savedCount: _savedDormNames.length),
      ),
    );
    _loadGreeting();
    if (showSaved == true) {
      setState(() {
        _tab = 0;
        _savedOnly = true;
        _compactHeader = false;
      });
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
                      _openProfile();
                    }),
                    _menuItem(Icons.event_note_outlined, 'Reservations', () {
                      Navigator.of(context).pop();
                      Navigator.of(context)
                          .push(
                        MaterialPageRoute(
                          builder: (_) =>
                          const ReservationsScreen(owner: false),
                        ),
                      )
                          .then((_) => _loadCustomDorms());
                    }),
                    _menuItem(Icons.settings, 'Settings', () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                          const SettingsScreen(roleLabel: 'Student'),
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
            Text(title, style: bodyStyle(24 / 1.6, weight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: _tab == 0 ? _exploreBody(s) : _messagesBody(s),
      bottomNavigationBar: _bottomNav(s),
    );
  }

  Widget _exploreBody(double s) {
    final results = _results;

    return SafeArea(
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: AppColors.blue,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(26 * s),
                bottomRight: Radius.circular(26 * s),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x24000000),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            padding: EdgeInsets.fromLTRB(
              16 * s,
              14 * s,
              14 * s,
              _compactHeader ? 14 * s : 18 * s,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!_compactHeader) ...[
                            Row(
                              children: [
                                Icon(Icons.location_on_outlined,
                                    color: AppColors.yellow, size: 18 * s),
                                SizedBox(width: 4 * s),
                                Text('Your location',
                                    style: bodyStyle(13 * s,
                                        color: Colors.white,
                                        weight: FontWeight.w800)),
                              ],
                            ),
                            SizedBox(height: 4 * s),
                          ],
                          Text(
                            'Hi, $_greetName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: headlineStyle(
                              _compactHeader ? 26 * s : 34 * s,
                              color: Colors.white,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _openMenu,
                      icon: Icon(Icons.menu, color: Colors.white, size: 32 * s),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _compactHeader
                      ? const SizedBox.shrink()
                      : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: 8 * s),
                      _searchBar(s),
                      SizedBox(height: 12 * s),
                      Row(
                        children: [
                          Expanded(
                            child: _filterPill(
                              s,
                              _price,
                              _prices,
                                  (v) => setState(() => _price = v),
                            ),
                          ),
                          SizedBox(width: 10 * s),
                          Expanded(
                            child: _filterPill(
                              s,
                              _room,
                              _rooms,
                                  (v) => setState(() => _room = v),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12 * s),
          if (_savedOnly)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 14 * s),
              child: Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 14 * s, vertical: 10 * s),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16 * s),
                  border: Border.all(color: const Color(0xFF91BDF6), width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.favorite, color: AppColors.red, size: 24 * s),
                    SizedBox(width: 8 * s),
                    Expanded(
                      child: Text(
                        'Showing Saved Dormitories (${_savedDormNames.length})',
                        style: bodyStyle(14 * s,
                            color: AppColors.blue, weight: FontWeight.w900),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _savedOnly = false),
                      child: Text('See All',
                          style: bodyStyle(14 * s,
                              color: AppColors.red, weight: FontWeight.w900)),
                    ),
                  ],
                ),
              ),
            ),
          SizedBox(height: 6 * s),
          Expanded(
            child: _loadingDorms
                ? const Center(child: CircularProgressIndicator())
                : _dormsError != null && _customDorms.isEmpty
                ? _EmptyState(
              s: s,
              icon: Icons.wifi_off_rounded,
              title: 'Couldn\'t load dorms',
              subtitle: _dormsError!,
              actionLabel: 'Try again',
              onAction: () {
                setState(() => _loadingDorms = true);
                _loadCustomDorms();
              },
            )
                : results.isEmpty
                ? _EmptyState(
              s: s,
              icon: _savedOnly
                  ? Icons.favorite_border
                  : Icons.search_off,
              title: _savedOnly
                  ? 'No Saved Dormitories Yet'
                  : 'No Dorms Found',
              subtitle: _savedOnly
                  ? 'Save dorms from Explore so they appear here.'
                  : 'Try changing your search or filters.',
              actionLabel: _savedOnly ? 'See All Dorms' : null,
              onAction: _savedOnly
                  ? () => setState(() => _savedOnly = false)
                  : null,
            )
                : NotificationListener<ScrollNotification>(
              onNotification: _handleExploreScroll,
              child: RefreshIndicator(
                onRefresh: _refreshExplore,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                      16 * s, 8 * s, 16 * s, 100 * s),
                  itemBuilder: (_, i) {
                    final dorm = results[i];
                    final isSaved =
                    _savedDormNames.contains(dorm.key);
                    return _StudentDormCard(
                      s: s,
                      dorm: dorm,
                      saved: isSaved,
                      onSave: () => _toggleSave(dorm),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  DormDetailScreen(dorm: dorm)),
                        );
                        if (mounted && AppRepository.isCloud) {
                          _loadCustomDorms();
                          _loadCloudChats();
                        }
                      },
                    );
                  },
                  separatorBuilder: (_, __) =>
                      SizedBox(height: 16 * s),
                  itemCount: results.length,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messagesBody(double s) {
    final List<_ChatPreview> chats = AppRepository.isCloud
        ? _cloudChats
        .map((c) => _ChatPreview(
        c.initials, c.peerName, c.preview, c.timeLabel))
        .toList()
        : const [
      _ChatPreview(
          'EV', 'Edmar Visto', 'Pwede po bang mag visit ma...', '9:37 AM'),
      _ChatPreview('DO', 'Dorm Owner',
          'Thank you for your interest in...', ''),
    ];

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
            padding: EdgeInsets.fromLTRB(16 * s, 14 * s, 14 * s, 14 * s),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your location',
                          style: bodyStyle(13 * s,
                              color: Colors.white, weight: FontWeight.w800)),
                      SizedBox(height: 2 * s),
                      Text('Hi, $_greetName',
                          style: headlineStyle(34 * s,
                              color: Colors.white, weight: FontWeight.w700)),
                      SizedBox(height: 2 * s),
                      Text('Mars Street  |  Happy House Dormitory',
                          style: bodyStyle(12 * s,
                              color: Colors.white70, weight: FontWeight.w800)),
                    ],
                  ),
                ),
                IconButton(
                    onPressed: _openMenu,
                    icon: Icon(Icons.menu, color: Colors.white, size: 32 * s)),
              ],
            ),
          ),
          SizedBox(height: 20 * s),
          Expanded(
            child: chats.isEmpty
                ? _EmptyState(
              s: s,
              icon: Icons.chat_bubble_outline,
              title: 'No Messages Yet',
              subtitle: 'Your conversation list will show up here.',
            )
                : ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: 14 * s),
              itemBuilder: (_, i) => _MessageCard(
                s: s,
                data: chats[i],
                onTap: () async {
                  final cloudChat =
                  AppRepository.isCloud && i < _cloudChats.length
                      ? _cloudChats[i]
                      : null;
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => StudentChatScreen(
                        peerName: chats[i].name,
                        conversationId: cloudChat?.conversationId,
                        subtitle: cloudChat?.dormName,
                      ),
                    ),
                  );
                  _loadCloudChats();
                },
              ),
              separatorBuilder: (_, __) => SizedBox(height: 12 * s),
              itemCount: chats.length,
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchBar(double s) {
    return Container(
      height: 44 * s,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24 * s),
      ),
      alignment: Alignment.center,
      child: TextField(
        onChanged: (v) => setState(() => _query = v),
        textAlignVertical: TextAlignVertical.center,
        style:
        bodyStyle(14 * s, color: Colors.black87, weight: FontWeight.w700),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          prefixIcon: Padding(
            padding: EdgeInsets.only(left: 14 * s, right: 10 * s),
            child: Icon(
              Icons.search,
              size: 22 * s,
              color: const Color(0xFF7B8494),
            ),
          ),
          prefixIconConstraints: BoxConstraints(
            minWidth: 46 * s,
            minHeight: 44 * s,
          ),
          hintText: 'Search Street, Dorm Name...',
          hintStyle: bodyStyle(
            13.5 * s,
            color: const Color(0xFF8E96A4),
            weight: FontWeight.w600,
          ),
          contentPadding: EdgeInsets.only(right: 16 * s),
        ),
      ),
    );
  }

  Widget _filterPill(double s, String value, List<String> items,
      ValueChanged<String> onChanged) {
    return Container(
      height: 42 * s,
      padding: EdgeInsets.symmetric(horizontal: 14 * s),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24 * s),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon:
          Icon(Icons.keyboard_arrow_down, size: 30 * s, color: Colors.black),
          style: bodyStyle(15.5 * s, weight: FontWeight.w900),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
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
            _navItem(s, 0, Icons.grid_view_rounded, 'Explore'),
            _navItem(s, 1, Icons.chat_bubble_outline_rounded, 'Inquiries'),
          ],
        ),
      ),
    );
  }

  Widget _navItem(double s, int index, IconData icon, String label) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _tab = index;
            if (index == 1) _compactHeader = false;
          });
          if (index == 1) _loadCloudChats();
        },
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 10 * s),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 30 * s,
                  color: selected ? AppColors.blue : AppColors.darkBlue),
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

class _StudentDormCard extends StatelessWidget {
  final double s;
  final Dorm dorm;
  final bool saved;
  final VoidCallback onSave;
  final VoidCallback onTap;

  const _StudentDormCard({
    required this.s,
    required this.dorm,
    required this.saved,
    required this.onSave,
    required this.onTap,
  });

  String get _statusLabel {
    final slots = dorm.slotsAvailable;
    if (slots <= 0) return 'Full';
    if (slots <= 2) return 'Limited';
    return 'Available';
  }

  Color get _statusBgColor {
    switch (_statusLabel) {
      case 'Full':
        return AppColors.red;
      case 'Limited':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF29B6F6);
    }
  }

  static const Color _readableYellow = Color(0xFFE6A800);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22 * s),
        border: Border.all(color: const Color(0xFFDFE6F0), width: 1.3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C0F172A),
            blurRadius: 18,
            spreadRadius: 0,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22 * s),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20 * s),
                child: SizedBox(
                  height: 168 * s,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DormImage(dorm.image),
                      Positioned(
                        top: 12 * s,
                        left: 12 * s,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14 * s,
                            vertical: 6 * s,
                          ),
                          decoration: BoxDecoration(
                            color: _statusBgColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _statusLabel,
                            style: bodyStyle(
                              12 * s,
                              color: Colors.white,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10 * s,
                        right: 12 * s,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onSave,
                          child: Container(
                            width: 36 * s,
                            height: 36 * s,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.94),
                              shape: BoxShape.circle,
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x22000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              saved ? Icons.favorite : Icons.favorite_border,
                              color: saved
                                  ? AppColors.red
                                  : const Color(0xFF7B8494),
                              size: 19 * s,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(14 * s, 12 * s, 14 * s, 14 * s),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dorm.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: bodyStyle(
                              17 * s,
                              color: const Color(0xFF1E2430),
                              weight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 4 * s),
                          Text(
                            dorm.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: bodyStyle(
                              12.5 * s,
                              color: const Color(0xFF8A94A6),
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12 * s),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '₱${formatPeso(dorm.price)}',
                          style: headlineStyle(
                            21 * s,
                            color: _readableYellow,
                            weight: FontWeight.w900,
                          ).copyWith(
                            shadows: const [
                              Shadow(
                                color: Color(0x38000000),
                                blurRadius: 1.5,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '/month',
                          style: bodyStyle(
                            11.5 * s,
                            color: const Color(0xFF8A94A6),
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatPreview {
  final String initials;
  final String name;
  final String preview;
  final String time;

  const _ChatPreview(this.initials, this.name, this.preview, this.time);
}

class _MessageCard extends StatelessWidget {
  final double s;
  final _ChatPreview data;
  final VoidCallback onTap;

  const _MessageCard({
    required this.s,
    required this.data,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18 * s),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18 * s),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 12 * s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18 * s),
            border: Border.all(color: AppColors.line, width: 1.5),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22 * s,
                backgroundColor: AppColors.blue,
                child: Text(
                  data.initials,
                  style: bodyStyle(14 * s,
                      color: Colors.white, weight: FontWeight.w900),
                ),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: bodyStyle(15 * s, weight: FontWeight.w900),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      data.preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: bodyStyle(13 * s,
                          color: Colors.black54, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              if (data.time.isNotEmpty) ...[
                SizedBox(width: 8 * s),
                Text(
                  data.time,
                  style: bodyStyle(11.5 * s,
                      color: Colors.black45, weight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final double s;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyState({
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
        padding: EdgeInsets.symmetric(horizontal: 28 * s),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46 * s, color: Colors.black38),
            SizedBox(height: 10 * s),
            Text(
              title,
              textAlign: TextAlign.center,
              style: bodyStyle(17 * s, weight: FontWeight.w900),
            ),
            SizedBox(height: 4 * s),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: bodyStyle(13 * s,
                  color: Colors.black54, weight: FontWeight.w700),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: 14 * s),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  actionLabel!,
                  style: bodyStyle(13 * s,
                      color: Colors.white, weight: FontWeight.w800),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class StudentProfileScreen extends StatefulWidget {
  final int savedCount;
  const StudentProfileScreen({super.key, required this.savedCount});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  String _name = 'Student';
  String _email = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await AppRepository.getProfile(false);
    if (!mounted) return;
    setState(() {
      _name = (profile['name']?.trim().isNotEmpty == true)
          ? profile['name']!.trim()
          : AppRepository.greetingName(
        name: CloudRepository.userName,
        email: CloudRepository.userEmail,
      );
      _email = profile['email'] ?? CloudRepository.userEmail ?? '';
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: AppColors.blue,
        foregroundColor: Colors.white,
        title: Text(
          'Student Profile',
          style: bodyStyle(18 * s, color: Colors.white, weight: FontWeight.w800),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: EdgeInsets.all(20 * s),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20 * s),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20 * s),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 34 * s,
                    backgroundColor: AppColors.blue,
                    child: Icon(Icons.person,
                        size: 36 * s, color: Colors.white),
                  ),
                  SizedBox(height: 12 * s),
                  Text(
                    _name,
                    style: headlineStyle(22 * s,
                        color: AppColors.ink, weight: FontWeight.w800),
                  ),
                  if (_email.isNotEmpty) ...[
                    SizedBox(height: 4 * s),
                    Text(
                      _email,
                      style: bodyStyle(13 * s,
                          color: AppColors.slate,
                          weight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 16 * s),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18 * s),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18 * s),
                  side: const BorderSide(color: AppColors.line),
                ),
                leading: Icon(Icons.favorite, color: AppColors.red),
                title: Text(
                  'Saved Dormitories',
                  style: bodyStyle(15 * s, weight: FontWeight.w800),
                ),
                trailing: Text(
                  '${widget.savedCount}',
                  style: bodyStyle(16 * s,
                      color: AppColors.blue, weight: FontWeight.w900),
                ),
                onTap: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StudentChatScreen extends StatefulWidget {
  final String peerName;
  final String? conversationId;
  final String? subtitle;

  const StudentChatScreen({
    super.key,
    required this.peerName,
    this.conversationId,
    this.subtitle,
  });

  @override
  State<StudentChatScreen> createState() => _StudentChatScreenState();
}

class _StudentChatScreenState extends State<StudentChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<(String text, bool isMe)> _messages = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    if (!AppRepository.isCloud || widget.conversationId == null) {
      setState(() {
        _messages.add((
        'Hi! Feel free to ask ${widget.peerName} about room availability or schedules.',
        false,
        ));
      });
      return;
    }

    setState(() => _loading = true);
    try {
      final rows = await CloudRepository.messages(widget.conversationId!);
      final me = CloudRepository.userId;
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(
            rows.map((m) {
              final fromMe = me != null && me.isNotEmpty && m.senderId == me;
              return (m.body, fromMe);
            }),
          );
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add((text, true));
      _controller.clear();
    });

    if (AppRepository.isCloud && widget.conversationId != null) {
      try {
        await CloudRepository.sendMessage(widget.conversationId!, text);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Message not sent: ${CloudRepository.describe(e)}'),
          ),
        );
      }
    }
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
                          widget.peerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17 * s,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (widget.subtitle != null &&
                            widget.subtitle!.isNotEmpty)
                          Text(
                            widget.subtitle!,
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
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.separated(
                padding: EdgeInsets.all(14 * s),
                itemCount: _messages.length,
                separatorBuilder: (_, __) => SizedBox(height: 10 * s),
                itemBuilder: (_, i) {
                  final (text, isMe) = _messages[i];
                  return Align(
                    alignment: isMe
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: 280 * s),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14 * s,
                        vertical: 10 * s,
                      ),
                      decoration: BoxDecoration(
                        color: isMe
                            ? AppColors.blue
                            : const Color(0xFFF0F4F8),
                        borderRadius: BorderRadius.circular(16 * s),
                      ),
                      child: Text(
                        text,
                        style: TextStyle(
                          color: isMe ? Colors.white : Colors.black87,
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
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.line)),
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
                    icon: Icon(
                      Icons.send,
                      color: AppColors.blue,
                      size: 26 * s,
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
}