import 'package:material_ui/material_ui.dart';

import '../models/dorm.dart';
import '../services/app_repository.dart';
import '../theme.dart';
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
  String _query = '';
  String _price = 'Price Range';
  String _room = 'Room Type';

  final Set<String> _savedDormNames = {};
  final List<Dorm> _customDorms = [];

  @override
  void initState() {
    super.initState();
    _loadSavedDorms();
    _loadCustomDorms();
  }

  Future<void> _loadCustomDorms() async {
    final dorms = await AppRepository.getProperties();
    if (!mounted) return;
    setState(() {
      _customDorms
        ..clear()
        ..addAll(dorms);
    });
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
    final allDorms = <Dorm>[..._customDorms, ...sampleDorms];
    return allDorms.where((d) {
      final text = '${d.name} ${d.address}'.toLowerCase();
      final isSaved = _savedDormNames.contains(d.name);
      return (_savedOnly ? isSaved : true) &&
          (q.isEmpty || text.contains(q)) &&
          _matchesPrice(d) &&
          (_room == 'Room Type' || d.roomType == _room);
    }).toList();
  }

  Future<void> _toggleSave(Dorm dorm) async {
    setState(() {
      if (_savedDormNames.contains(dorm.name)) {
        _savedDormNames.remove(dorm.name);
      } else {
        _savedDormNames.add(dorm.name);
      }
    });
    await AppRepository.setSavedDorms(_savedDormNames.toList());
  }

  Future<void> _openProfile() async {
    final showSaved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StudentProfileScreen(savedCount: _savedDormNames.length),
      ),
    );
    if (showSaved == true) {
      setState(() {
        _tab = 0;
        _savedOnly = true;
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
                width: 180,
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
                    _menuItem(Icons.settings, 'Settings', () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(roleLabel: 'Student'),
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
      backgroundColor: Colors.white,
      body: _tab == 0 ? _exploreBody(s) : _messagesBody(s),
      bottomNavigationBar: _bottomNav(s),
    );
  }

  Widget _exploreBody(double s) {
    final results = _results;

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
            padding: EdgeInsets.fromLTRB(16 * s, 14 * s, 14 * s, 18 * s),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                          Text('Hi, Jeily Ann',
                              style: headlineStyle(34 * s,
                                  color: Colors.white,
                                  weight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _openMenu,
                      icon: Icon(Icons.menu, color: Colors.white, size: 32 * s),
                    ),
                  ],
                ),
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
                            (v) => setState(() {
                                  _price = v;
                                }))),
                    SizedBox(width: 10 * s),
                    Expanded(
                        child: _filterPill(
                            s,
                            _room,
                            _rooms,
                            (v) => setState(() {
                                  _room = v;
                                }))),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 12 * s),
          if (_savedOnly)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 14 * s),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 10 * s),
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
          SizedBox(height: 10 * s),
          Expanded(
            child: results.isEmpty
                ? _EmptyState(
                    s: s,
                    icon: _savedOnly ? Icons.favorite_border : Icons.search_off,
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
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(14 * s, 10 * s, 14 * s, 100 * s),
                    itemBuilder: (_, i) {
                      final dorm = results[i];
                      final isSaved = _savedDormNames.contains(dorm.name);
                      return _StudentDormCard(
                        s: s,
                        dorm: dorm,
                        saved: isSaved,
                        onSave: () => _toggleSave(dorm),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => DormDetailScreen(dorm: dorm)),
                        ),
                      );
                    },
                    separatorBuilder: (_, __) => SizedBox(height: 14 * s),
                    itemCount: results.length,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _messagesBody(double s) {
    const chats = [
      _ChatPreview('EV', 'Edmar Visto', 'Pwede po bang mag visit ma...', '9:37 AM'),
      _ChatPreview('DO', 'Dorm Owner', 'Thank you for your interest in...', ''),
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
                      Text('Hi, Jeily Ann',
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
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => StudentChatScreen(peerName: chats[i].name),
                          ),
                        );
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
      child: TextField(
        onChanged: (v) => setState(() => _query = v),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          prefixIcon: Padding(
            padding: EdgeInsets.only(left: 14 * s, right: 8 * s),
            child: Icon(
              Icons.search,
              size: 24 * s,
              color: Colors.black54,
            ),
          ),
          prefixIconConstraints: BoxConstraints(
            minWidth: 46 * s,
            minHeight: 42 * s,
          ),
          hintText: 'Search Street, Dorm Name...',
          hintStyle: bodyStyle(
            13.5 * s,
            color: Colors.black45,
            weight: FontWeight.w600,
          ).copyWith(fontStyle: FontStyle.italic),
          contentPadding: EdgeInsets.only(right: 16 * s),
        ),
      ),
    );
  }
  Widget _filterPill(double s, String value, List<String> items, ValueChanged<String> onChanged) {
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
          icon: Icon(Icons.keyboard_arrow_down, size: 30 * s, color: Colors.black),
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
        onTap: () => setState(() => _tab = index),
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

class StudentProfileScreen extends StatefulWidget {
  final int savedCount;
  const StudentProfileScreen({super.key, required this.savedCount});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  String _name = 'Jeily Ann Merhan';
  String _email = 'jeilyann@gmail.com';
  String _mobile = '0912 - 345 - 6789';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await AppRepository.getProfile(false);
    if (!mounted) return;
    setState(() {
      _name = profile['name']!;
      _email = profile['email']!;
      _mobile = profile['mobile']!;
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
              TextField(controller: mobileController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile Number')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Save')),
        ],
      ),
    );
    if (result == true) {
      await AppRepository.setProfile(
        false,
        name: nameController.text.trim().isEmpty ? _name : nameController.text.trim(),
        email: emailController.text.trim().isEmpty ? _email : emailController.text.trim(),
        mobile: mobileController.text.trim().isEmpty ? _mobile : mobileController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _name = nameController.text.trim().isEmpty ? _name : nameController.text.trim();
        _email = emailController.text.trim().isEmpty ? _email : emailController.text.trim();
        _mobile = mobileController.text.trim().isEmpty ? _mobile : mobileController.text.trim();
      });
    }
    nameController.dispose();
    emailController.dispose();
    mobileController.dispose();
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
                      child: Text('JA',
                          style: bodyStyle(22 * s,
                              color: AppColors.blue, weight: FontWeight.w900)),
                    ),
                  ),
                  SizedBox(height: 10 * s),
                  InkWell(
                    onTap: () => _editProfile(s),
                    child: Text(_name,
                        style: bodyStyle(20 * s, weight: FontWeight.w900)),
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
                    child: Text('Student',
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
                    onTap: () => Navigator.of(context).pop(true),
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
                          Icon(Icons.favorite, color: AppColors.red, size: 24 * s),
                          SizedBox(width: 10 * s),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Saved Dormitories',
                                    style: bodyStyle(16 * s, weight: FontWeight.w900)),
                                Text('${widget.savedCount} saved Dormitory',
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

class StudentChatScreen extends StatefulWidget {
  final String peerName;
  const StudentChatScreen({super.key, required this.peerName});

  @override
  State<StudentChatScreen> createState() => _StudentChatScreenState();
}

class _StudentChatScreenState extends State<StudentChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final List<String> _messages = [];

  @override
  void initState() {
    super.initState();
    _loadMessages();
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
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _messages.add(text));
    _ctrl.clear();
    await AppRepository.setChat(widget.peerName, _messages);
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
                        Text(widget.peerName,
                            style: bodyStyle(18 * s,
                                color: Colors.white, weight: FontWeight.w900)),
                        Text('Mars Street | Happy House Dorm',
                            style: bodyStyle(12 * s,
                                color: Colors.white70, weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.fromLTRB(14 * s, 14 * s, 14 * s, 8 * s),
                itemBuilder: (_, i) {
                  final mine = i.isOdd;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: EdgeInsets.only(bottom: 10 * s),
                      padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 9 * s),
                      constraints: BoxConstraints(maxWidth: 240 * s),
                      decoration: BoxDecoration(
                        color: mine ? AppColors.blue : AppColors.fieldFill,
                        borderRadius: BorderRadius.circular(12 * s),
                        border: Border.all(
                            color: mine ? AppColors.blue : const Color(0xFFB8D1F7),
                            width: 1.4),
                      ),
                      child: Text(
                        _messages[i],
                        style: bodyStyle(15 * s,
                            color: mine ? Colors.white : AppColors.ink,
                            weight: FontWeight.w800),
                      ),
                    ),
                  );
                },
                itemCount: _messages.length,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(12 * s, 8 * s, 12 * s, 12 * s),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      decoration: InputDecoration(
                        hintText: 'Message...',
                        hintStyle: bodyStyle(14 * s,
                            color: Colors.black45, weight: FontWeight.w700),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: 14 * s, vertical: 11 * s),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16 * s),
                          borderSide: const BorderSide(
                              color: AppColors.darkBlue, width: 1.6),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16 * s),
                          borderSide:
                              const BorderSide(color: AppColors.blue, width: 2),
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

class _StudentDormCard extends StatelessWidget {
  final double s;
  final Dorm dorm;
  final bool saved;
  final VoidCallback onTap;
  final VoidCallback onSave;

  const _StudentDormCard({
    required this.s,
    required this.dorm,
    required this.saved,
    required this.onTap,
    required this.onSave,
  });

  String _availabilityLabel(Dorm d) {
    if (d.roomType.toLowerCase() == 'single') return 'Limited';
    if (d.roomType.toLowerCase() == 'bedspace') return 'Available';
    return 'Full';
  }

  Color _availabilityColor(String status) {
    switch (status) {
      case 'Available':
        return AppColors.blue;
      case 'Limited':
        return const Color(0xFFE68A00);
      default:
        return AppColors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _availabilityLabel(dorm);
    final badgeColor = _availabilityColor(status);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20 * s),
        child: Container(
          padding: EdgeInsets.all(12 * s),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20 * s),
            border: Border.all(color: AppColors.line, width: 1.8),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14 * s),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Image.asset(
                        dorm.image ?? 'assets/images/dorm1.jpg',
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10 * s,
                    left: 10 * s,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12 * s,
                        vertical: 5 * s,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x26000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        status,
                        style: bodyStyle(
                          12 * s,
                          color: Colors.white,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8 * s,
                    right: 8 * s,
                    child: Material(
                      color: Colors.white.withOpacity(0.92),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onSave,
                        child: Padding(
                          padding: EdgeInsets.all(7 * s),
                          child: Icon(
                            saved ? Icons.favorite : Icons.favorite_border,
                            color: AppColors.red,
                            size: 22 * s,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12 * s),

              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      dorm.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: headlineStyle(
                        20 * s,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: 10 * s),
                  Text(
                    '₱${dorm.price}',
                    style: headlineStyle(
                      22 * s,
                      color: AppColors.yellow,
                      weight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4 * s),
              Text.rich(
                TextSpan(
                  children: [
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: EdgeInsets.only(right: 4 * s),
                        child: Icon(
                          Icons.location_on_outlined,
                          size: 16 * s,
                          color: Colors.black54,
                        ),
                      ),
                    ),
                    TextSpan(text: dorm.address),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: bodyStyle(
                  13.5 * s,
                  color: Colors.black54,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class _MessageCard extends StatelessWidget {
  final double s;
  final _ChatPreview data;
  final VoidCallback onTap;

  const _MessageCard({required this.s, required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18 * s),
      child: Container(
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
                  Text(data.name,
                      style: bodyStyle(16 * s, weight: FontWeight.w900)),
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
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: 14 * s),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22 * s),
                  ),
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
