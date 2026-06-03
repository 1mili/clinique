import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config.dart';
import '../l10n/app_localizations.dart';
import '../services/database_service.dart';
import '../services/presence_service.dart';
import '../widgets/shimmer_loading.dart';
import 'chat_screen.dart';

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  final _db = DatabaseService();
  final _presence = PresenceService();
  final _searchCtl = TextEditingController();
  List<Map<String, dynamic>> _staff = [];
  bool _loading = true;
  Set<String> _onlineUsers = {};
  StreamSubscription? _presenceSub;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _onlineUsers = _presence.currentOnline;
    _presenceSub = _presence.onlineUsers.listen((ids) {
      if (mounted) setState(() => _onlineUsers = ids);
    });
    _db.getStaff().then((s) {
      if (mounted) setState(() { _staff = s; _loading = false; });
    });
  }

  @override
  void dispose() {
    _presenceSub?.cancel();
    _searchCtl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filtered {
    if (_query.isEmpty) return _staff;
    final q = _query.toLowerCase();
    return _staff.where((s) {
      final name = (s['full_name'] as String? ?? '').toLowerCase();
      final role = (s['role'] as String? ?? '').toLowerCase();
      final spec = (s['specialty'] as String? ?? '').toLowerCase();
      return name.contains(q) || role.contains(q) || spec.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppConfig.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(l10n.staffDirectory),
      ),
      body: _loading
          ? const Center(child: ConversationsShimmer())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: TextField(
                    controller: _searchCtl,
                    decoration: InputDecoration(
                      hintText: l10n.searchByHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchCtl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: theme.colorScheme.surface,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none),
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                Expanded(
                  child: _filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.people_outline,
                                  size: 48,
                                  color: AppConfig.textLight.withValues(alpha: 0.5)),
                              const SizedBox(height: 12),
                              Text(
                                  _query.isNotEmpty
                                      ? l10n.noStaffMatching(_query)
                                      : l10n.noStaffFound,
                                  style: const TextStyle(
                                      color: AppConfig.textSecondary)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) {
                            final s = _filtered[i];
                            final name = s['full_name'] as String? ?? '';
                            final role = s['role'] as String? ?? '';
                            final specialty = s['specialty'] as String? ?? '';
                            final avatar = s['avatar_url'] as String?;
                            final isOnline = _onlineUsers.contains(s['id']);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Material(
                                borderRadius: BorderRadius.circular(16),
                                color: theme.colorScheme.surface,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChatScreen(
                                        doctorId: s['id'] as String,
                                        doctorName: name,
                                        doctorAvatar: avatar,
                                      ),
                                    ),
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(
                                        12, 10, 12, 10),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: AppConfig.softShadow(null),
                                    ),
                                    child: Row(
                                      children: [
                                        Stack(
                                          children: [
                                            CircleAvatar(
                                              radius: 24,
                                              backgroundColor:
                                                  AppConfig.primaryColor
                                                      .withValues(alpha: 0.15),
                                              backgroundImage: avatar != null
                                                  ? CachedNetworkImageProvider(
                                                      avatar)
                                                  : null,
                                              child: avatar == null
                                                  ? Text(
                                                      name.isNotEmpty
                                                          ? name[0]
                                                              .toUpperCase()
                                                          : '?',
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold))
                                                  : null,
                                            ),
                                            if (isOnline)
                                              Positioned(
                                                right: 0,
                                                bottom: 0,
                                                child: Container(
                                                  width: 14,
                                                  height: 14,
                                                  decoration: BoxDecoration(
                                                    color: Colors.green,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                        color: theme
                                                            .scaffoldBackgroundColor,
                                                        width: 2.5),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(name,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 15)),
                                              const SizedBox(height: 2),
                                              Text(
                                                specialty.isNotEmpty
                                                    ? '$role • $specialty'
                                                    : role,
                                                style: const TextStyle(
                                                    color:
                                                        AppConfig.textSecondary,
                                                    fontSize: 13),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: AppConfig.primaryColor
                                                .withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: const Icon(
                                              Icons.chat_rounded,
                                              color: AppConfig.primaryColor,
                                              size: 18),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
