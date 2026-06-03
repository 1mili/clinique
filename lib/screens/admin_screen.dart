import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config.dart';
import '../l10n/app_localizations.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import '../widgets/shimmer_loading.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _db = DatabaseService();
  final _auth = AuthService();
  bool _loading = true;
  int _totalUsers = 0;
  int _totalMessages = 0;
  int _appointmentsToday = 0;
  int _appointmentsMonth = 0;
  int _pendingTasks = 0;
  Map<String, int> _usersByRole = {};
  List<Map<String, dynamic>> _allUsers = [];
  String _searchQuery = '';
  String? _roleFilter;
  final _searchCtl = TextEditingController();

  static const _roles = ['admin', 'doctor', 'nurse', 'patient'];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _searchCtl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final r = await Future.wait([
        _db.getTotalUsers(),
        _db.getTotalMessages(),
        _db.getTotalAppointmentsToday(),
        _db.getTotalAppointmentsMonth(),
        _db.getPendingTasks(),
        _db.getUsersByRole(),
        _db.getAllProfiles(
          search: _searchQuery.isNotEmpty ? _searchQuery : null,
          roleFilter: _roleFilter,
        ),
      ]);
      if (mounted) {
        setState(() {
          _totalUsers = r[0] as int;
          _totalMessages = r[1] as int;
          _appointmentsToday = r[2] as int;
          _appointmentsMonth = r[3] as int;
          _pendingTasks = r[4] as int;
          _usersByRole = r[5] as Map<String, int>;
          _allUsers = r[6] as List<Map<String, dynamic>>;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeRole(String userId, String newRole) async {
    await _db.updateUserRole(userId, newRole);
    _loadAll();
    if (mounted) {
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.roleUpdated(newRole))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppConfig.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(l10n.adminPanel),
      ),
      body: _loading
          ? const DashboardShimmer()
          : RefreshIndicator(
              onRefresh: _loadAll,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAnalytics(l10n),
                    const SizedBox(height: 24),
                    _buildUserManagement(l10n),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAnalytics(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.analytics,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _statCard(l10n.totalUsers, _totalUsers.toString(), Icons.people_rounded,
                  AppConfig.primaryColor),
              _statCard(l10n.totalMessages, _totalMessages.toString(),
                  Icons.chat_rounded, Colors.blue),
              _statCard(
                  l10n.appointmentsToday,
                  _appointmentsToday.toString(),
                  Icons.calendar_today_rounded,
                  Colors.orange),
              _statCard(l10n.appointmentsMonth, _appointmentsMonth.toString(),
                  Icons.calendar_month_rounded, Colors.green),
              _statCard(
                  l10n.pendingTasks,
                  _pendingTasks.toString(),
                  Icons.task_alt_rounded,
                  AppConfig.accentColor),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_usersByRole.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _usersByRole.entries.map((e) {
              final color = switch (e.key) {
                'admin' => Colors.purple,
                'doctor' => Colors.blue,
                'nurse' => Colors.teal,
                _ => Colors.grey,
              };
              return Chip(
                avatar: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Text(e.value.toString(),
                      style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                ),
                label: Text(e.key),
                backgroundColor: color.withValues(alpha: 0.05),
                side: BorderSide(color: color.withValues(alpha: 0.2)),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _statCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      width: 130,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color)),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppConfig.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildUserManagement(AppLocalizations l10n) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(l10n.userManagement,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Spacer(),
            Text(l10n.totalCount(_allUsers.length),
                style: const TextStyle(color: AppConfig.textSecondary)),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _searchCtl,
          decoration: InputDecoration(
            hintText: l10n.searchByName,
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _searchCtl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchCtl.clear();
                      _searchQuery = '';
                      _loadAll();
                    },
                  )
                : null,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: theme.colorScheme.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
          ),
          onSubmitted: (v) {
            _searchQuery = v;
            _loadAll();
          },
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _filterChip(l10n.all, null),
              ..._roles.map((r) => _filterChip(r, r)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (_allUsers.isEmpty)
          Container(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Text(l10n.noUsers,
                  style: TextStyle(color: AppConfig.textSecondary)),
            ),
          )
        else
          ...List.generate(_allUsers.length, (i) {
            final u = _allUsers[i];
            final role = u['role'] as String? ?? 'patient';
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor:
                        AppConfig.primaryColor.withValues(alpha: 0.15),
                    backgroundImage: u['avatar_url'] != null
                        ? CachedNetworkImageProvider(u['avatar_url'] as String)
                        : null,
                    child: u['avatar_url'] == null
                        ? Text(
                            ((u['full_name'] as String?) ?? 'U')[0]
                                .toUpperCase(),
                            style: const TextStyle(fontSize: 18),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u['full_name'] as String? ?? 'Unknown',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14)),
                        Text(u['email'] as String? ?? '',
                            style: const TextStyle(
                                color: AppConfig.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _roleColor(role).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: role,
                        isDense: true,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _roleColor(role)),
                        items: _roles.map((r) {
                          return DropdownMenuItem(
                            value: r,
                            child: Text(r,
                                style: TextStyle(color: _roleColor(r))),
                          );
                        }).toList(),
                        onChanged: u['id'] == _auth.currentUser?.id
                            ? null
                            : (v) {
                                if (v != null) _changeRole(u['id'], v);
                              },
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _filterChip(String label, String? value) {
    final selected = _roleFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) {
          setState(() => _roleFilter = value);
          _loadAll();
        },
      ),
    );
  }

  Color _roleColor(String role) {
    return switch (role) {
      'admin' => Colors.purple,
      'doctor' => Colors.blue,
      'nurse' => Colors.teal,
      _ => Colors.grey,
    };
  }
}
