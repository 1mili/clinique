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
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descCtl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.descriptionOptional,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                  ),
                ),
                const SizedBox(height: 20),
                Text(l10n.addMembers,
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                ...List.generate(_staff.length, (i) {
                  final s = _staff[i];
                  final id = s['id'] as String;
                  final selected = _selectedIds.contains(id);
                  return CheckboxListTile(
                    value: selected,
                    title: Text(s['full_name'] as String? ?? ''),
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
