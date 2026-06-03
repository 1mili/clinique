import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/presence_service.dart';
import '../services/push_service.dart';
import '../widgets/glass_bottom_nav.dart';
import '../l10n/app_localizations.dart';
import 'chat_screen.dart';
import 'dashboard_screen.dart';
import 'messages_layout.dart';
import 'schedule_screen.dart';
import 'profile_screen.dart';
import 'staff_screen.dart';
import 'admin_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;
  final _auth = AuthService();
  final _db = DatabaseService();
  int _unreadCount = 0;
  Map<String, dynamic>? _profile;
  StreamSubscription? _notifSub;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const DashboardScreen(),
      const MessagesLayout(),
      const ScheduleScreen(),
      const ProfileScreen(),
    ];
    final user = _auth.currentUser;
    if (user != null) {
      PresenceService().trackPresence(user.id);
    }
    _loadUnread();
    _loadProfile();
    PushNotificationService().onNotificationTap = _handleNotificationTap;
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    PushNotificationService().onNotificationTap = null;
    super.dispose();
  }

  void _handleNotificationTap(String type, String? refId) {
    switch (type) {
      case 'message':
        setState(() => _currentIndex = 1);
        if (refId != null) {
          final parts = refId.split('_');
          if (parts.length == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  doctorId: parts[0],
                  doctorName: parts[1],
                ),
              ),
            );
          }
        }
      case 'appointment':
        setState(() => _currentIndex = 2);
      case 'task':
        setState(() => _currentIndex = 0);
      default:
        setState(() => _currentIndex = 0);
    }
  }

  void _loadProfile() {
    final user = _auth.currentUser;
    if (user == null) return;
    _db.getProfile(user.id).then((p) {
      if (mounted) setState(() => _profile = p);
    });
  }

  void _loadUnread() {
    final user = _auth.currentUser;
    if (user == null) return;
    _db.getUnreadCount(user.id).then((c) {
      if (mounted) setState(() => _unreadCount = c);
    });
    _notifSub ??= _db.getNotificationsStream(user.id).listen((_) {
      _db.getUnreadCount(user.id).then((c) {
        if (mounted) setState(() => _unreadCount = c);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _buildDrawer(context),
      body: AnimatedSwitcher(
        duration: AppConfig.medDuration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: _screens[_currentIndex],
        ),
      ),
      bottomNavigationBar: GlassBottomNav(
        currentIndex: _currentIndex,
        unreadCount: _unreadCount,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l = AppLocalizations.of(context)!;
    return Drawer(
      child: Container(
        color: theme.colorScheme.surface,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppConfig.primaryGradientStart,
                      AppConfig.primaryGradientEnd,
                    ],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 31,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        backgroundImage: _profile?['avatar_url'] != null
                            ? CachedNetworkImageProvider(
                                _profile!['avatar_url'] as String)
                            : null,
                        child: _profile?['avatar_url'] == null
                            ? Text(
                                (_profile?['full_name'] as String? ?? 'S')[0]
                                    .toUpperCase(),
                                style: const TextStyle(
                                    fontSize: 28, color: Colors.white))
                            : null,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _profile?['full_name'] as String? ?? 'Staff Member',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _profile?['role'] as String? ?? 'Staff',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 8),
                  children: [
                    _drawerItem(Icons.dashboard_rounded, l.dashboard, 0),
                    _drawerItem(Icons.chat_rounded, l.messages, 1,
                        badgeCount: _unreadCount),
                    _drawerItem(
                        Icons.calendar_month_rounded, l.schedule, 2),
                    _drawerItem(Icons.task_alt_rounded, l.tasks, -1,
                        screen: 'tasks'),
                    const Divider(indent: 20, endIndent: 20),
                    _drawerItem(Icons.people_rounded, l.staff, -1,
                        screen: 'staff'),
                    if (_profile?['role'] == 'admin')
                      _drawerItem(
                          Icons.admin_panel_settings_rounded, l.admin, -1,
                          screen: 'admin'),
                    const Divider(indent: 20, endIndent: 20),
                    _drawerItem(
                        Icons.settings_rounded, l.settings, 3),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? AppConfig.darkBorder
                          : Colors.grey.withValues(alpha: 0.1),
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(
                        theme.brightness == Brightness.dark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: AppConfig.primaryColor,
                      ),
                      title: Text(
                        theme.brightness == Brightness.dark
                            ? l.darkMode
                            : l.lightMode,
                        style: const TextStyle(fontSize: 14),
                      ),
                      value: theme.brightness == Brightness.dark,
                      onChanged: (v) async {
                        themeModeNotifier.value =
                            v ? ThemeMode.dark : ThemeMode.light;
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString(
                            'themeMode', v ? 'dark' : 'light');
                      },
                    ),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.language_rounded,
                          color: AppConfig.primaryColor),
                      title: Text(l.language,
                          style: const TextStyle(fontSize: 14)),
                      trailing: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: localeNotifier.value.languageCode,
                          isDense: true,
                          style: const TextStyle(fontSize: 14),
                          items: const [
                            DropdownMenuItem(
                                value: 'en', child: Text('English')),
                            DropdownMenuItem(
                                value: 'ar', child: Text('العربية')),
                            DropdownMenuItem(
                                value: 'fr', child: Text('Français')),
                          ],
                          onChanged: (v) async {
                            if (v == null) return;
                            localeNotifier.value = Locale(v);
                            final prefs =
                                await SharedPreferences.getInstance();
                            await prefs.setString('locale', v);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: ListTile(
                  leading: const Icon(Icons.logout_rounded,
                      color: AppConfig.accentColor),
                  title: Text(l.signOut,
                      style: const TextStyle(
                          color: AppConfig.accentColor,
                          fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(context);
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                        title: Text(l.signOut),
                        content: Text(l.signOutConfirm),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(l.cancel)),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _auth.signOut();
                            },
                            child: Text(l.signOut,
                                style: const TextStyle(
                                    color: AppConfig.accentColor)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label, int index,
      {String? screen, int badgeCount = 0}) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppConfig.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppConfig.primaryColor, size: 20),
      ),
      title: Text(label, style: const TextStyle(fontSize: 15)),
      trailing: badgeCount > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppConfig.accentColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(badgeCount.toString(),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            )
          : (index >= 0
              ? Icon(Icons.chevron_right_rounded,
                  color: AppConfig.textSecondary, size: 20)
              : null),
      onTap: () {
        Navigator.pop(context);
        if (index >= 0) {
          setState(() => _currentIndex = index);
        } else if (screen == 'staff') {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const StaffScreen()));
        } else if (screen == 'admin') {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const AdminScreen()));
        } else if (screen == 'tasks') {
          setState(() => _currentIndex = 0);
        }
      },
    );
  }
}
