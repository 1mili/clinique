import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import '../l10n/app_localizations.dart';
import '../services/database_service.dart';
import '../services/chat_service.dart';

class ForwardDialog extends StatefulWidget {
  final Map<String, dynamic> message;

  const ForwardDialog({super.key, required this.message});

  @override
  State<ForwardDialog> createState() => _ForwardDialogState();
}

class _ForwardDialogState extends State<ForwardDialog> {
  final _db = DatabaseService();
  final _chat = ChatService();
  final _searchCtl = TextEditingController();
  List<Map<String, dynamic>> _contacts = [];
  List<Map<String, dynamic>> _groups = [];
  List<Map<String, dynamic>> _filteredContacts = [];
  List<Map<String, dynamic>> _filteredGroups = [];
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final r = await Future.wait([
        _db.getConversations(user.id),
        _db.getMyGroups(user.id),
      ]);
      if (mounted) {
        setState(() {
          _contacts = r[0];
          _groups = r[1];
          _filteredContacts = _contacts;
          _filteredGroups = _groups;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _filter(String query) {
    setState(() {
      _filteredContacts = _contacts.where((c) {
        final name = (c['full_name'] as String? ?? '').toLowerCase();
        return name.contains(query.toLowerCase());
      }).toList();
      _filteredGroups = _groups.where((g) {
        final name = (g['name'] as String? ?? '').toLowerCase();
        return name.contains(query.toLowerCase());
      }).toList();
    });
  }

  Future<void> _forward(Map<String, dynamic> target) async {
    setState(() => _sending = true);
    final isGroup = target.containsKey('name');
    await _chat.forwardMessage(
      originalMessage: widget.message,
      targetReceiverId: isGroup ? null : target['id'] as String?,
      targetGroupId: isGroup ? target['id'] as String? : null,
    );
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.messageForwarded)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  Text(AppLocalizations.of(context)!.forwardTo,
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: _sending ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchCtl,
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context)!.searchHint,
                  prefixIcon: const Icon(Icons.search, size: 20),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  isDense: true,
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                ),
                onChanged: _filter,
              ),
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                  children: [
                    if (_filteredGroups.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                        child: Text(AppLocalizations.of(context)!.groups,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppConfig.textSecondary)),
                      ),
                      ..._filteredGroups.map((g) => _contactTile(g, true)),
                    ],
                    if (_filteredContacts.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                        child: Text(AppLocalizations.of(context)!.contacts,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppConfig.textSecondary)),
                      ),
                      ..._filteredContacts.map((c) => _contactTile(c, false)),
                    ],
                    if (_filteredGroups.isEmpty && _filteredContacts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Text(AppLocalizations.of(context)!.noConversations,
                              style:
                                  TextStyle(color: AppConfig.textSecondary)),
                        ),
                      ),
                  ],
                ),
              ),
            if (_sending)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _contactTile(Map<String, dynamic> item, bool isGroup) {
    final name = isGroup
        ? (item['name'] as String? ?? '')
        : (item['full_name'] as String? ?? '');
    final avatar = isGroup ? null : (item['avatar_url'] as String?);
    return ListTile(
      dense: true,
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: AppConfig.primaryColor.withValues(alpha: 0.15),
        backgroundImage:
            avatar != null ? CachedNetworkImageProvider(avatar) : null,
        child: avatar == null
            ? Icon(isGroup ? Icons.group : Icons.person,
                color: AppConfig.primaryColor, size: 20)
            : null,
      ),
      title: Text(name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      trailing: _sending
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.arrow_forward_ios, size: 14),
      onTap: _sending ? null : () => _forward(item),
    );
  }
}
