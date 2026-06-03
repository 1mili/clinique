import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import '../l10n/app_localizations.dart';
import '../services/database_service.dart';

class GroupCreateScreen extends StatefulWidget {
  const GroupCreateScreen({super.key});

  @override
  State<GroupCreateScreen> createState() => _GroupCreateScreenState();
}

class _GroupCreateScreenState extends State<GroupCreateScreen> {
  final _nameCtl = TextEditingController();
  final _descCtl = TextEditingController();
  final _db = DatabaseService();
  List<Map<String, dynamic>> _staff = [];
  final Set<String> _selectedIds = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _db.getStaff().then((s) {
      if (mounted) setState(() { _staff = s; _loading = false; });
    });
  }

  @override
  void dispose() {
    _nameCtl.dispose();
    _descCtl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_nameCtl.text.trim().isEmpty) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await _db.createGroup(
      _nameCtl.text.trim(),
      _descCtl.text.trim(),
      user.id,
      memberIds: _selectedIds.toList(),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.createGroupTitle),
        backgroundColor: AppConfig.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextField(
                  controller: _nameCtl,
                  decoration: InputDecoration(
                    labelText: l10n.groupName,
                    prefixIcon: const Icon(Icons.group_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _descCtl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.descriptionOptional,
                    prefixIcon: const Icon(Icons.description_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                  ),
                ),
                const SizedBox(height: 24),
                Text(l10n.addMembers,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text('Select team members to add',
                    style: const TextStyle(
                        color: AppConfig.textSecondary, fontSize: 13)),
                const SizedBox(height: 12),
                ...List.generate(_staff.length, (i) {
                  final s = _staff[i];
                  final id = s['id'] as String;
                  final selected = _selectedIds.contains(id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      borderRadius: BorderRadius.circular(12),
                      color: theme.colorScheme.surface,
                      child: CheckboxListTile(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        value: selected,
                        secondary: CircleAvatar(
                          radius: 18,
                          backgroundColor:
                              AppConfig.primaryColor.withValues(alpha: 0.15),
                          child: Text(
                            ((s['full_name'] as String?) ?? '?')[0]
                                .toUpperCase(),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        title: Text(s['full_name'] as String? ?? '',
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(s['role'] as String? ?? ''),
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              _selectedIds.add(id);
                            } else {
                              _selectedIds.remove(id);
                            }
                          });
                        },
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 24),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _nameCtl.text.trim().isEmpty ? null : _create,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConfig.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(l10n.createGroupButton,
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 16)),
                  ),
                ),
              ],
            ),
    );
  }
}
