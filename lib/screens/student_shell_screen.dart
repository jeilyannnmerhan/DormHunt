import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';

import '../models/dorm.dart';
import '../services/app_repository.dart';
import '../services/cloud_repository.dart';
import '../services/realtime_notifications.dart';
import '../theme.dart';
import '../utils/dispose_later.dart';
import '../utils/validators.dart';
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
  RealtimeNotifier? _notifier;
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
    _notifier = RealtimeNotifier(
      isOwner: false,
      onMessagesChanged: _loadCloudChats,
      onReservationsChanged: _loadCustomDorms,
      onNotify: (notice) {
        if (!mounted) return;
        showRealtimeBanner(
          context,
          notice,
          onView: () {
            if (!mounted) return;
            if (notice.kind == NoticeKind.message) {
              setState(() => _tab = 1);
              _loadCloudChats();
            } else {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ReservationsScreen(owner: false),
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
            Icon(icon, color: context.pal.accent),
            const SizedBox(width: 10),
            Text(title,
                style: bodyStyle(24 / 1.6,
                    color: context.pal.ink, weight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? context.pal.bg : const Color(0xFFF5F7FB),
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
                  color: context.pal.surface,
                  borderRadius: BorderRadius.circular(16 * s),
                  border: Border.all(color: context.pal.outline, width: 2),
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
                            color: context.pal.accent, weight: FontWeight.w900),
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
                child: LayoutBuilder(
                  builder: (context, box) {
                    // Phones: 1 card per row. Tablets / small windows: 2.
                    // Wide screens (website): 3, centered, so cards keep
                    // a normal shape instead of stretching edge to edge.
                    final width = box.maxWidth;
                    final columns =
                        width >= 1100 ? 3 : (width >= 680 ? 2 : 1);
                    final gap = 16 * s;
                    final rows = (results.length / columns).ceil();
                    Widget card(int i) {
                      final dorm = results[i];
                      return _StudentDormCard(
                        s: s,
                        dorm: dorm,
                        saved: _savedDormNames.contains(dorm.key),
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
                    }

                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                          16 * s, 8 * s, 16 * s, 100 * s),
                      itemCount: rows,
                      separatorBuilder: (_, __) => SizedBox(height: gap),
                      itemBuilder: (_, r) {
                        if (columns == 1) return card(r);
                        return Center(
                          child: ConstrainedBox(
                            constraints:
                                const BoxConstraints(maxWidth: 1280),
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  for (var c = 0; c < columns; c++) ...[
                                    if (c > 0) SizedBox(width: gap),
                                    Expanded(
                                      child: r * columns + c <
                                              results.length
                                          ? card(r * columns + c)
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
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
        color: context.pal.surface,
        borderRadius: BorderRadius.circular(24 * s),
      ),
      alignment: Alignment.center,
      child: TextField(
        onChanged: (v) => setState(() => _query = v),
        textAlignVertical: TextAlignVertical.center,
        style:
        bodyStyle(14 * s, color: context.pal.ink, weight: FontWeight.w700),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          prefixIcon: Padding(
            padding: EdgeInsets.only(left: 14 * s, right: 10 * s),
            child: Icon(
              Icons.search,
              size: 22 * s,
              color: context.pal.muted,
            ),
          ),
          prefixIconConstraints: BoxConstraints(
            minWidth: 46 * s,
            minHeight: 44 * s,
          ),
          hintText: 'Search Street, Dorm Name...',
          hintStyle: bodyStyle(
            13.5 * s,
            color: context.pal.hint,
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
        color: context.pal.surface,
        borderRadius: BorderRadius.circular(24 * s),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: context.pal.surface,
          icon: Icon(Icons.keyboard_arrow_down,
              size: 30 * s, color: context.pal.ink),
          style: bodyStyle(15.5 * s,
              color: context.pal.ink, weight: FontWeight.w900),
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
      decoration: BoxDecoration(
        color: context.pal.surface,
        border: Border(top: BorderSide(color: context.pal.divider, width: 1.5)),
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
                  color: selected ? context.pal.accent : context.pal.deep),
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
        color: context.pal.surface,
        borderRadius: BorderRadius.circular(22 * s),
        border: Border.all(color: context.pal.divider, width: 1.3),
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
                              color: context.pal.ink,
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
                              color: context.pal.muted,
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
                            color: context.pal.muted,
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
      color: context.pal.surface,
      borderRadius: BorderRadius.circular(18 * s),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18 * s),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 12 * s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18 * s),
            border: Border.all(color: context.pal.line, width: 1.5),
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
                      style: bodyStyle(15 * s,
                          color: context.pal.ink, weight: FontWeight.w900),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      data.preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: bodyStyle(13 * s,
                          color: context.pal.muted, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              if (data.time.isNotEmpty) ...[
                SizedBox(width: 8 * s),
                Text(
                  data.time,
                  style: bodyStyle(11.5 * s,
                      color: context.pal.hint, weight: FontWeight.w700),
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
            Icon(icon, size: 46 * s, color: context.pal.hint),
            SizedBox(height: 10 * s),
            Text(
              title,
              textAlign: TextAlign.center,
              style: bodyStyle(17 * s,
                  color: context.pal.ink, weight: FontWeight.w900),
            ),
            SizedBox(height: 4 * s),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: bodyStyle(13 * s,
                  color: context.pal.muted, weight: FontWeight.w700),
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
  // Cloud mode shows the real account; the demo names are local-only.
  String _name = AppRepository.isCloud ? (CloudRepository.userName ?? '') : 'Jeily Ann Merhan';
  String _email = AppRepository.isCloud ? (CloudRepository.userEmail ?? '') : 'jeilyann@gmail.com';
  String _mobile = AppRepository.isCloud ? '' : '0912 - 345 - 6789';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await AppRepository.getProfile(false);
    if (!mounted) return;
    setState(() {
      _name = profile['name'] ?? '';
      _email = profile['email'] ?? '';
      _mobile = profile['mobile'] ?? '';
    });
  }

  Future<void> _editProfile(double s) async {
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
        false,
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
                    onTap: () => _editProfile(s),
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
                    child: Text('Student',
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
                    onTap: () => Navigator.of(context).pop(true),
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
                          Icon(Icons.favorite, color: AppColors.red, size: 24 * s),
                          SizedBox(width: 10 * s),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Saved Dormitories',
                                    style: bodyStyle(16 * s, weight: FontWeight.w900)),
                                Text(
                                    '${widget.savedCount} saved '
                                    '${widget.savedCount == 1 ? 'Dormitory' : 'Dormitories'}',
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

class StudentChatScreen extends StatefulWidget {
  final String peerName;

  /// Supabase conversation id. When null the chat is the local demo chat.
  final String? conversationId;

  /// Line under the name (the dorm). Defaults to the demo text.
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
  final TextEditingController _ctrl = TextEditingController();
  final List<String> _messages = [];
  final List<bool> _mine = []; // cloud mode only: who sent each message
  final List<String> _times = [];
  StreamSubscription<List<ChatMessage>>? _sub;

  static const _quickReplies = [
    'Is it available for viewing?',
    'Is submeter available?',
    'I like to inquire.',
  ];

  bool get _cloud => widget.conversationId != null && AppRepository.isCloud;

  @override
  void initState() {
    super.initState();
    if (_cloud) {
      RealtimeNotifier.activeConversationId = widget.conversationId;
      _startCloudChat();
    } else {
      _loadMessages();
    }
  }

  void _startCloudChat() {
    final me = CloudRepository.userId;
    _sub = CloudRepository.watchMessages(widget.conversationId!).listen(
      (msgs) {
        if (!mounted) return;
        setState(() {
          _messages
            ..clear()
            ..addAll(msgs.map((m) => m.body));
          _mine
            ..clear()
            ..addAll(msgs.map((m) => m.senderId == me));
          _times
            ..clear()
            ..addAll(msgs.map((m) => CloudRepository.formatTime(m.createdAt)));
        });
      },
      onError: (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lost connection to chat. Reconnecting...')),
        );
        // The realtime channel does not recover by itself after an error.
        _sub?.cancel();
        Future<void>.delayed(const Duration(seconds: 3), () {
          if (mounted) _startCloudChat();
        });
      },
    );
  }

  Future<void> _loadMessages() async {
    final messages = await AppRepository.getChat(widget.peerName);
    if (!mounted) return;
    setState(() {
      _messages
        ..clear()
        ..addAll(messages);
    });
  }

  @override
  void dispose() {
    if (RealtimeNotifier.activeConversationId == widget.conversationId) {
      RealtimeNotifier.activeConversationId = null;
    }
    _sub?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _ctrl.text).trim();
    if (text.isEmpty) return;
    if (text.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Messages can be up to 1000 characters.')));
      return;
    }
    if (_cloud) {
      if (preset == null) _ctrl.clear();
      try {
        // The realtime stream delivers the new message back to us.
        await CloudRepository.sendMessage(widget.conversationId!, text);
      } catch (e) {
        if (!mounted) return;
        if (preset == null) _ctrl.text = text;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message not sent. ${CloudRepository.describe(e)}')),
        );
      }
      return;
    }
    setState(() {
      _messages.add(text);
      _times.add(CloudRepository.formatTime(DateTime.now()));
    });
    if (preset == null) _ctrl.clear();
    await AppRepository.setChat(widget.peerName, _messages);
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
                        Text(widget.peerName,
                            style: bodyStyle(18 * s,
                                color: Colors.white, weight: FontWeight.w900)),
                        Text(widget.subtitle ?? 'Mars Street | Happy House Dorm',
                            style: bodyStyle(12 * s,
                                color: Colors.white70, weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              // reverse: newest message stays in view at the bottom.
              child: ListView.builder(
                reverse: true,
                padding: EdgeInsets.fromLTRB(14 * s, 14 * s, 14 * s, 8 * s),
                itemBuilder: (_, j) {
                  final i = _messages.length - 1 - j;
                  final mine = _cloud
                      ? (i < _mine.length && _mine[i])
                      : i.isOdd;
                  final time = i < _times.length ? _times[i] : '';
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: mine
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start,
                      children: [
                        if (time.isNotEmpty)
                          Padding(
                            padding: EdgeInsets.only(bottom: 3 * s),
                            child: Text(
                              time,
                              style: bodyStyle(10.5 * s,
                                  color: context.pal.muted,
                                  weight: FontWeight.w700),
                            ),
                          ),
                        Container(
                          margin: EdgeInsets.only(bottom: 10 * s),
                          padding: EdgeInsets.symmetric(
                              horizontal: 14 * s, vertical: 9 * s),
                          constraints: BoxConstraints(maxWidth: 240 * s),
                          decoration: BoxDecoration(
                            color: mine ? AppColors.blue : context.pal.fieldFill,
                            borderRadius: BorderRadius.circular(12 * s),
                            border: Border.all(
                                color: mine
                                    ? context.pal.accent
                                    : const Color(0xFFB8D1F7),
                                width: 1.4),
                          ),
                          child: Text(
                            _messages[i],
                            style: bodyStyle(15 * s,
                                color: mine ? Colors.white : context.pal.ink,
                                weight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                itemCount: _messages.length,
              ),
            ),
            SizedBox(
              height: 36 * s,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 12 * s),
                itemCount: _quickReplies.length,
                separatorBuilder: (_, __) => SizedBox(width: 8 * s),
                itemBuilder: (_, idx) {
                  final label = _quickReplies[idx];
                  final highlight = idx == 1;
                  return ActionChip(
                    label: Text(
                      label,
                      style: bodyStyle(11.5 * s,
                          color: highlight ? AppColors.ink : context.pal.ink,
                          weight: FontWeight.w700),
                    ),
                    backgroundColor:
                        highlight ? AppColors.yellow : context.pal.fieldFill,
                    side: BorderSide(
                      color: highlight
                          ? AppColors.yellow
                          : const Color(0xFF9EC0F8),
                    ),
                    shape: const StadiumBorder(),
                    onPressed: () => _send(label),
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(12 * s, 8 * s, 12 * s, 12 * s),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Message...',
                        hintStyle: bodyStyle(14 * s,
                            color: context.pal.hint, weight: FontWeight.w700),
                        filled: true,
                        fillColor: context.pal.surface,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: 14 * s, vertical: 11 * s),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16 * s),
                          borderSide: BorderSide(
                              color: context.pal.outline, width: 1.6),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16 * s),
                          borderSide:
                              BorderSide(color: context.pal.accent, width: 2),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8 * s),
                  Container(
                    width: 46 * s,
                    height: 46 * s,
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(14 * s),
                    ),
                    child: IconButton(
                      onPressed: _send,
                      icon: Icon(Icons.send, color: Colors.white, size: 24 * s),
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
