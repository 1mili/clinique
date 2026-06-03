import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config.dart';
import '../l10n/app_localizations.dart';
import '../services/database_service.dart';
import '../services/chat_service.dart';
import '../services/presence_service.dart';
import '../widgets/shimmer_loading.dart';
import 'chat_screen.dart';
import 'group_create_screen.dart';

class MessagesLayout extends StatefulWidget {
  const MessagesLayout({super.key});

  @override
  State<MessagesLayout> createState() => _MessagesLayoutState();
}

class _MessagesLayoutState extends State<MessagesLayout> {
  final _db = DatabaseService();
  final _chat = ChatService();
  final _presence = PresenceService();
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _groups = [];
  bool _loading = true;
  Set<String> _onlineUsers = {};
  StreamSubscription? _presenceSub;
  Map<String, dynamic>? _selected;

  @override
  void initState() {
    super.initState();
    _onlineUsers = _presence.currentOnline;
    _presenceSub = _presence.onlineUsers.listen((ids) {
      if (mounted) setState(() => _onlineUsers = ids);
    });
    _load();
  }

  @override
  void dispose() {
    _presenceSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final r = await Future.wait([
        _db.getConversations(user.id),
        _db.getMyGroups(user.id),
        _chat.getConversationPreviews(user.id),
      ]);
      if (mounted) {
        setState(() {
          _users = r[0] as dynamic;
          _groups = r[1] as dynamic;
          final previews = r[2] as Map<String, Map<String, dynamic>>;
          for (var u in _users) {
            final uid = u['id'] as String;
            if (previews.containsKey(uid)) {
              u['_preview'] = previews[uid]!['content'];
              u['_previewTime'] = previews[uid]!['created_at'];
              u['_previewRead'] = previews[uid]!['read_at'] != null;
            }
          }
          for (var g in _groups) {
            final gid = g['id'] as String;
            if (previews.containsKey(gid)) {
              g['_preview'] = previews[gid]!['content'];
              g['_previewTime'] = previews[gid]!['created_at'];
            }
          }
          _users.sort((a, b) {
            final at = a['_previewTime'] as String?;
            final bt = b['_previewTime'] as String?;
            if (at == null && bt == null) return 0;
            if (at == null) return 1;
            if (bt == null) return -1;
            return bt.compareTo(at);
          });
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 750;

    if (isWide) return _buildWide();
    return _buildNarrow();
  }

  Widget _buildNarrow() {
    return Scaffold(
      appBar: _appBar(context),
      body: _loading
          ? const Center(child: ConversationsShimmer())
          : RefreshIndicator(
              onRefresh: _load,
              child: _conversationsList(context),
            ),
    );
  }

  Widget _buildWide() {
    return Scaffold(
      appBar: _appBar(context),
      body: Row(
        children: [
          SizedBox(
            width: 340,
            child: _loading
                ? const ConversationsShimmer()
                : _conversationsList(context),
          ),
          Container(width: 1, color: Colors.grey.withValues(alpha: 0.15)),
          Expanded(
            child: _selected != null ? _buildChatDetail() : _emptyDetail(),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _appBar(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 750;
    return AppBar(
      backgroundColor: AppConfig.primaryColor,
      foregroundColor: Colors.white,
      elevation: 0,
      title: Text(isWide ? l10n.appTitle : l10n.messages),
      actions: [
        IconButton(
          icon: const Icon(Icons.group_add_rounded),
          onPressed: () {
            if (isWide) {
              _showGroupCreate(context);
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const GroupCreateScreen()),
              );
            }
          },
        ),
        IconButton(
          icon: const Icon(Icons.search_rounded),
          onPressed: () => _showSearch(context),
        ),
      ],
    );
  }

  void _showGroupCreate(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GroupCreateScreen()),
    ).then((_) => _load());
  }

  Widget _conversationsList(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isWide = MediaQuery.of(context).size.width >= 750;
    return ListView(
      children: [
        if (_groups.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
            child: Text(l10n.groups,
                style: TextStyle(
                    fontSize: 12,
                    color: AppConfig.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5)),
          ),
          ...List.generate(_groups.length, (i) {
            final g = _groups[i];
            final selected = isWide &&
                _selected?['type'] == 'group' &&
                _selected?['id'] == g['id'];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Material(
                borderRadius: BorderRadius.circular(12),
                color: selected
                    ? AppConfig.primaryColor.withValues(alpha: 0.08)
                    : Colors.transparent,
                child: ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppConfig.primaryColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.group_rounded,
                        color: AppConfig.primaryColor, size: 22),
                  ),
                  title: Text(g['name'] as String? ?? '',
                      style:
                          const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(g['description'] as String? ?? '',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right,
                      color: AppConfig.textSecondary, size: 18),
                  onTap: () {
                    if (isWide) {
                      setState(() {
                        _selected = {
                          'type': 'group',
                          'id': g['id'],
                          'name': g['name'],
                          'avatar': null,
                        };
                      });
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            doctorId: g['id'],
                            doctorName: g['name'] as String? ?? 'Group',
                            isGroup: true,
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            );
          }),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Divider(color: Colors.grey.withValues(alpha: 0.15)),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
          child: Text(l10n.directMessages,
              style: TextStyle(
                  fontSize: 12,
                  color: AppConfig.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5)),
        ),
        if (_users.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chat_bubble_outline,
                      size: 48,
                      color: AppConfig.textLight.withValues(alpha: 0.5)),
                  const SizedBox(height: 12),
                  Text(l10n.noConversations,
                      style: const TextStyle(color: AppConfig.textSecondary)),
                ],
              ),
            ),
          )
        else
          ...List.generate(_users.length, (i) {
            final u = _users[i];
            final preview = u['_preview'] as String?;
            final previewTime = u['_previewTime'] as String?;
            String? timeStr;
            if (previewTime != null) {
              final dt = DateTime.tryParse(previewTime);
              if (dt != null) {
                final now = DateTime.now();
                timeStr = now.difference(dt).inDays == 0
                    ? DateFormat('HH:mm').format(dt)
                    : DateFormat('MMM d').format(dt);
              }
            }
            final unread = u['_previewRead'] == false;
            final selected = isWide &&
                _selected?['type'] == 'dm' &&
                _selected?['id'] == u['id'];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Material(
                borderRadius: BorderRadius.circular(12),
                color: selected
                    ? AppConfig.primaryColor.withValues(alpha: 0.08)
                    : Colors.transparent,
                child: ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  leading: Stack(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundImage: u['avatar_url'] != null
                            ? CachedNetworkImageProvider(
                                u['avatar_url'] as String)
                            : null,
                        child: u['avatar_url'] == null
                            ? Text(
                                (u['full_name'] as String? ?? '?')[0]
                                    .toUpperCase(),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              )
                            : null,
                      ),
                      if (_onlineUsers.contains(u['id']))
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Theme.of(context).scaffoldBackgroundColor,
                                width: 2.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(u['full_name'] as String? ?? '',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontWeight: unread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                fontSize: 14)),
                      ),
                      if (unread)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppConfig.primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  subtitle: preview != null
                      ? Text(preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppConfig.textSecondary,
                            fontSize: 13,
                            fontWeight:
                                unread ? FontWeight.w600 : FontWeight.normal,
                          ))
                      : Text(u['role'] as String? ?? '',
                          style: const TextStyle(
                              color: AppConfig.textSecondary)),
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (timeStr != null)
                        Text(timeStr,
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppConfig.textSecondary)),
                      if (preview == null)
                        Text(
                          u['specialty'] as String? ?? '',
                          style: const TextStyle(
                              fontSize: 12, color: AppConfig.primaryColor),
                        ),
                    ],
                  ),
                  onTap: () {
                    if (isWide) {
                      setState(() {
                        _selected = {
                          'type': 'dm',
                          'id': u['id'],
                          'name': u['full_name'],
                          'avatar': u['avatar_url'],
                        };
                      });
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            doctorId: u['id'] as String,
                            doctorName: u['full_name'] as String? ?? '',
                            doctorAvatar: u['avatar_url'] as String?,
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildChatDetail() {
    final sel = _selected!;
    final isGroup = sel['type'] == 'group';
    return ChatScreen(
      doctorId: sel['id'] as String,
      doctorName: sel['name'] as String? ?? '',
      doctorAvatar: sel['avatar'] as String?,
      isGroup: isGroup,
    );
  }

  Widget _emptyDetail() {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.chat_rounded,
              size: 80, color: Colors.grey.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(l10n.selectConversation,
              style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey.withValues(alpha: 0.5))),
          const SizedBox(height: 8),
          Text(l10n.choosePersonOrGroup,
              style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.withValues(alpha: 0.3))),
        ],
      ),
    );
  }

  void _showSearch(BuildContext context) {
    showSearch(
      context: context,
      delegate: _MessageSearchDelegate(),
    );
  }
}

class _MessageSearchDelegate extends SearchDelegate<String?> {
  final _chat = ChatService();
  final _user = Supabase.instance.client.auth.currentUser;

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () => query = ''),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => close(context, null));
  }

  @override
  Widget buildResults(BuildContext context) => _buildList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (query.isEmpty) {
      return Center(child: Text(l10n.typeToSearch));
    }
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _chat.searchMessages(_user!.id, query),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final results = snap.data!;
        if (results.isEmpty) {
          return Center(child: Text(l10n.noResults));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: results.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final m = results[i];
            return ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppConfig.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.message_rounded,
                    color: AppConfig.primaryColor, size: 20),
              ),
              title: Text(m['content'] as String? ?? '',
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                m['created_at']?.toString().substring(0, 16) ?? '',
                style: const TextStyle(fontSize: 12),
              ),
              onTap: () {
                close(context, null);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      doctorId: m['sender_id'] == _user.id
                          ? m['receiver_id'] as String
                          : m['sender_id'] as String,
                      doctorName: '',
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
