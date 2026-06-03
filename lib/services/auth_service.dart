import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'encryption_service.dart';
import 'presence_service.dart';
import 'push_service.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final _secureStorage = const FlutterSecureStorage();

  User? get currentUser => _supabase.auth.currentUser;
  Session? get currentSession => _supabase.auth.currentSession;

  Future<void> _storePrivateKey(String key) async {
    try {
      await _secureStorage.write(key: 'private_key', value: key);
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('private_key', key);
    }
  }

  Future<String?> _readPrivateKey() async {
    try {
      return await _secureStorage.read(key: 'private_key');
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('private_key');
    }
  }

  /// Sign in and return the user.
  /// Throws a user-friendly [Exception] on failure.
  Future<User> signInWithEmail(String email, String password) async {
    final response = await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (response.user == null) {
      throw Exception('No user returned. Please check your credentials.');
    }
    PresenceService().trackPresence(response.user!.id);
    PushNotificationService().init();
    return response.user!;
  }

  /// Sign up and create a profile row with E2EE key pair.
  /// Returns the session — if null, email confirmation is required.
  Future<Session?> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    String? location,
  }) async {
    final response = await _supabase.auth.signUp(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw Exception('Sign up failed. Please try again.');
    }

    final keys = EncryptionService.generateKeyPair();

    final profile = {
      'id': user.id,
      'full_name': fullName,
      'role': 'patient',
      'location': location ?? 'Dubai, Marina, UAE',
      'avatar_url': null,
      'specialty': null,
      'public_key': keys['public_key'],
    };

    await _supabase.from('profiles').upsert(profile);

    await _storePrivateKey(keys['private_key']!);

    if (response.session != null) {
      PresenceService().trackPresence(user.id);
    }
    return response.session;
  }

  Future<void> signOut() async {
    try {
      PresenceService().stopTracking();
      await PushNotificationService().unregisterAll();
      PushNotificationService().dispose();
    } catch (_) {}
    await _supabase.auth.signOut();
  }

  Future<String?> getPublicKey(String userId) async {
    try {
      final data = await _supabase
          .from('profiles')
          .select('public_key')
          .eq('id', userId)
          .single();
      return data['public_key'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<String?> getMyPrivateKey() async {
    return _readPrivateKey();
  }

  Future<void> storePrivateKey(String key) async {
    await _storePrivateKey(key);
  }
}
