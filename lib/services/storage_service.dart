import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class StorageService {
  final SupabaseClient _supabase = Supabase.instance.client;
  static const _bucket = 'chat_files';

  Future<String> _ensureBucket() async {
    try {
      await _supabase.storage.createBucket(_bucket, const BucketOptions(public: true));
    } catch (_) {}
    return _bucket;
  }

  Future<String> uploadFile(File file, {String? userId}) async {
    await _ensureBucket();
    final uid = userId ?? _supabase.auth.currentUser?.id ?? 'unknown';
    final ext = file.path.split('.').last;
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _supabase.storage.from(_bucket).upload(path, file);
    return _supabase.storage.from(_bucket).getPublicUrl(path);
  }

  Future<String> uploadImage(File file, {String? userId}) async {
    return uploadFile(file, userId: userId);
  }

  Future<String> uploadVoice(File file, {String? userId}) async {
    return uploadFile(file, userId: userId);
  }

  Future<void> deleteFile(String url) async {
    try {
      final uri = Uri.parse(url);
      final path = uri.pathSegments.skip(2).join('/');
      await _supabase.storage.from(_bucket).remove([path]);
    } catch (_) {}
  }
}
