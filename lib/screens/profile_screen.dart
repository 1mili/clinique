import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'dart:io';
import '../l10n/app_localizations.dart';
import '../config.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/encryption_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _db = DatabaseService();
  final _auth = AuthService();
  final _storage = StorageService();
  final _picker = ImagePicker();
  final _nameCtl = TextEditingController();
  final _phoneCtl = TextEditingController();
  final _specialtyCtl = TextEditingController();
  AppLocalizations get l10n => AppLocalizations.of(context)!;
  Map<String, dynamic>? _profile;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtl.dispose();
    _phoneCtl.dispose();
    _specialtyCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final p = await _db.getProfile(user.id);
    if (mounted) {
      setState(() {
        _profile = p;
        _nameCtl.text = p?['full_name'] as String? ?? '';
        _phoneCtl.text = p?['phone'] as String? ?? '';
        _specialtyCtl.text = p?['specialty'] as String? ?? '';
        _loading = false;
      });
    }
  }

  Future<void> _pickAvatar() async {
    final x = await _picker.pickImage(
        source: ImageSource.gallery, imageQuality: 80);
    if (x == null) return;
    final url = await _storage.uploadImage(File(x.path));
    await _db.updateProfile(_auth.currentUser!.id, {'avatar_url': url});
    _load();
  }

  Future<void> _save() async {
    if (_nameCtl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    await _db.updateProfile(_auth.currentUser!.id, {
      'full_name': _nameCtl.text.trim(),
      'phone': _phoneCtl.text.trim(),
      'specialty': _specialtyCtl.text.trim(),
    });
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.profileUpdated),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _rotateKeys() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(l10n.rotateKeysTitle),
        content: Text(l10n.rotateKeysConfirm),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.rotate)),
        ],
      ),
    );
    if (confirmed != true) return;
    final user = _auth.currentUser;
    if (user == null) return;
    final keys = EncryptionService.generateKeyPair();
    await _db.updateProfile(user.id, {
      'public_key': keys['public_key'],
    });
    await _auth.storePrivateKey(keys['private_key']!);
    ChatService().clearKeyCache();
    _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.encryptionKeysRotated),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _clearCache() async {
    await DefaultCacheManager().emptyCache();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.imageCacheCleared),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppConfig.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(l10n.profile),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _pickAvatar,
                    child: Stack(
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppConfig.primaryColor
                                  .withValues(alpha: 0.3),
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppConfig.primaryColor
                                    .withValues(alpha: 0.15),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 48,
                            backgroundColor: AppConfig.primaryColor
                                .withValues(alpha: 0.15),
                            backgroundImage: _profile?['avatar_url'] != null
                                ? CachedNetworkImageProvider(
                                    _profile!['avatar_url'] as String)
                                : null,
                            child: _profile?['avatar_url'] == null
                                ? Text(
                                    (_profile?['full_name'] as String? ?? 'U')[0]
                                        .toUpperCase(),
                                    style: const TextStyle(fontSize: 36),
                                  )
                                : null,
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: AppConfig.primaryColor,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt,
                                size: 20, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                TextField(
                  controller: _nameCtl,
                  decoration: InputDecoration(
                    labelText: l10n.fullName,
                    prefixIcon: const Icon(Icons.person_outline),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: l10n.email,
                    hintText: user?.email ?? '',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.grey.withValues(alpha: 0.05),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Role',
                    hintText: _profile?['role'] as String? ?? 'Staff',
                    prefixIcon: const Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.grey.withValues(alpha: 0.05),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _phoneCtl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: l10n.phone,
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _specialtyCtl,
                  decoration: InputDecoration(
                    labelText: l10n.specialty,
                    hintText: l10n.specialtyHint,
                    prefixIcon: const Icon(Icons.medical_services_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConfig.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Text(l10n.saveChanges,
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppConfig.softShadow(null),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.encryptionKeys,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.publicKey,
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppConfig.textSecondary)),
                            const SizedBox(height: 4),
                            Text(
                              _profile?['public_key'] as String? ??
                                  l10n.notGenerated,
                              style: const TextStyle(fontSize: 11),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (_profile?['public_key'] != null)
                            TextButton.icon(
                              icon: const Icon(Icons.copy, size: 16),
                              label: Text(l10n.copy,
                                  style: TextStyle(fontSize: 12)),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(
                                    text:
                                        _profile!['public_key'] as String));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(l10n.publicKeyCopied),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12))),
                                );
                              },
                            ),
                          const Spacer(),
                          TextButton.icon(
                            icon: const Icon(Icons.refresh, size: 16),
                            label: Text(l10n.rotate,
                                style: TextStyle(fontSize: 12)),
                            onPressed: _rotateKeys,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppConfig.softShadow(null),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.appInfo,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppConfig.primaryColor
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                              Icons.photo_library_outlined,
                              color: AppConfig.primaryColor),
                        ),
                        title: Text(l10n.clearImageCache),
                        subtitle: Text(l10n.freeUpSpace,
                            style: TextStyle(fontSize: 12)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _clearCache,
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppConfig.primaryColor
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.info_outline,
                              color: AppConfig.primaryColor),
                        ),
                        title: Text(l10n.version),
                        subtitle: const Text('1.0.0',
                            style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
    );
  }
}
