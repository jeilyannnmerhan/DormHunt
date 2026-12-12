import 'package:flutter/material.dart';

import '../services/app_repository.dart';
import '../theme.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  final String roleLabel;

  const SettingsScreen({super.key, required this.roleLabel});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushNotifications = true;
  bool _emailAlerts = true;
  bool _darkMode = false;
  bool _location = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await AppRepository.getSettings();
    if (!mounted) return;
    setState(() {
      _pushNotifications = settings['push'] ?? true;
      _emailAlerts = settings['email'] ?? true;
      _location = settings['location'] ?? true;
      _darkMode = settings['dark'] ?? false;
    });
  }

  Future<void> _setSetting(String key, bool value) async {
    await AppRepository.setSetting(key, value);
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
                    child: Text(
                      'Settings',
                      textAlign: TextAlign.center,
                      style: bodyStyle(18 * s,
                          color: Colors.white, weight: FontWeight.w900),
                    ),
                  ),
                  SizedBox(width: 42 * s),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(14 * s, 16 * s, 14 * s, 16 * s),
                children: [
                  Text(
                    '${widget.roleLabel} Preferences',
                    style: headlineStyle(22 * s, weight: FontWeight.w700),
                  ),
                  SizedBox(height: 10 * s),
                  _toggleTile(
                    s,
                    title: 'Push Notifications',
                    subtitle: 'Get in-app alerts for activity updates.',
                    value: _pushNotifications,
                    onChanged: (v) {
                      setState(() => _pushNotifications = v);
                      _setSetting('push', v);
                    },
                  ),
                  _toggleTile(
                    s,
                    title: 'Email Alerts',
                    subtitle: 'Receive summary updates in your email.',
                    value: _emailAlerts,
                    onChanged: (v) {
                      setState(() => _emailAlerts = v);
                      _setSetting('email', v);
                    },
                  ),
                  _toggleTile(
                    s,
                    title: 'Location Services',
                    subtitle: 'Use location for nearby dorm suggestions.',
                    value: _location,
                    onChanged: (v) {
                      setState(() => _location = v);
                      _setSetting('location', v);
                    },
                  ),
                  _toggleTile(
                    s,
                    title: 'Dark Mode',
                    subtitle: 'Use a dark appearance across the app.',
                    value: _darkMode,
                    onChanged: (v) {
                      setState(() => _darkMode = v);
                      // Switches the whole app right now and saves the choice.
                      AppTheme.setDark(v);
                    },
                  ),
                  SizedBox(height: 18 * s),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 14 * s, vertical: 12 * s),
                    decoration: BoxDecoration(
                      color: context.pal.card,
                      borderRadius: BorderRadius.circular(16 * s),
                      border: Border.all(color: const Color(0xFF80B1F7), width: 1.6),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: context.pal.accent, size: 22 * s),
                        SizedBox(width: 10 * s),
                        Expanded(
                          child: Text(
                            'Changes are saved instantly.',
                            style: bodyStyle(14 * s,
                                color: context.pal.accent,
                                weight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 18 * s),
                  SizedBox(
                    width: double.infinity,
                    height: 48 * s,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final navigator = Navigator.of(context);
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Log out'),
                            content: Text(AppRepository.isCloud
                                ? 'Sign out of your DormHunt account?'
                                : 'End this local session?'),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(true),
                                child: const Text('Log out'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true || !mounted) return;
                        await AppRepository.setActiveRole(null);
                        if (!mounted) return;
                        navigator.pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (_) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24 * s),
                        ),
                      ),
                      icon: const Icon(Icons.logout, color: Colors.white),
                      label: Text(
                        'Log out',
                        style: bodyStyle(16 * s,
                            color: Colors.white, weight: FontWeight.w900),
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

  Widget _toggleTile(
    double s, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 10 * s),
      padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 10 * s),
      decoration: BoxDecoration(
        color: context.pal.surface,
        borderRadius: BorderRadius.circular(16 * s),
        border: Border.all(color: context.pal.line, width: 1.6),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: bodyStyle(16 * s, weight: FontWeight.w900)),
                Text(
                  subtitle,
                  style: bodyStyle(13 * s,
                      color: context.pal.muted, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: context.pal.accent,
          ),
        ],
      ),
    );
  }
}
