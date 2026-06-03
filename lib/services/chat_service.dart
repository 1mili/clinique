import 'package:supabase_flutter/supabase_flutter.dart';
import 'encryption_service.dart';
import 'auth_service.dart';

class ChatService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final _auth = AuthService();
  final Map<String, String> _pubKeyCache = {};
  String? _myPrivateKey;
  bool _initDone = false;

  Future<void> _ensureInit() async {
    if (_initDone) return;
    _initDone = true;
    _myPrivateKey = await _auth.getMyPrivateKey();
  }

  Future<String?> _getPublicKey(String userId) async {
    if (_pubKeyCache.containsKey(userId)) return _pubKeyCache[userId];
    final key = await _auth.getPublicKey(userId);
    if (key != null) _pubKeyCache[userId] = key;
    return key;
  }

  String _tryEncrypt(String content, String receiverId) {
    final pubKey = _pubKeyCache[receiverId];
    if (pubKey == null) return content;
    try {
      return EncryptionService.encrypt(content, pubKey);
    } catch (_) {
      return content;
    }
  }

  String _tryDecrypt(String content) {
    if (_myPrivateKey == null) return content;
    try {
      return EncryptionService.decrypt(content, _myPrivateKey!);
    } catch (_) {
      return content;
    }
  }

  // ==========================================================
  // SEND MESSAGE
  // ==========================================================
  Future<void> sendMessage({
    required String content,
    String? receiverId,
    String? groupId,
    String? fileUrl,
    String? fileType,
    String? fileName,
    int? fileSize,
    String? voiceUrl,
    double? voiceDuration,
    List<String>? mentions,
    bool encrypted = false,
    String? replyToId,
    String type = 'text',
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    await _ensureInit();

    String finalContent = content;
    bool isEncrypted = encrypted;

    // Encrypt private messages
    if (receiverId != null && !isEncrypted && type == 'text') {
      await _getPublicKey(receiverId);
      if (_pubKeyCache.containsKey(receiverId)) {
        finalContent = _tryEncrypt(content, receiverId);
        isEncrypted = true;
      }
    }

    await _supabase.from('messages').insert({
      'sender_id': user.id,
      'receiver_id': receiverId,
      'group_id': groupId,
      'content': finalContent,
      'encrypted': isEncrypted,
      'file_url': fileUrl,
      'file_type': fileType,
      'file_name': fileName,
      'file_size': fileSize,
      'voice_url': voiceUrl,
      'voice_duration': voiceDuration,
      'mentions': mentions ?? [],
      'type': type,
      'reply_to': replyToId,
    });
  }

  // ==========================================================
  // PRIVATE CHAT STREAM (auto-decrypt)
  // ==========================================================
  Stream<List<Map<String, dynamic>>> getPrivateMessages(
      String userId, String otherUserId) async* {
    await _ensureInit();
    yield* _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: true)
        .map((msgs) => msgs
            .where((m) =>
                m['group_id'] == null &&
                ((m['sender_id'] == userId &&
                        m['receiver_id'] == otherUserId) ||
                    (m['sender_id'] == otherUserId &&
                        m['receiver_id'] == userId)))
            .map((m) {
              if (m['encrypted'] == true) {
                final decrypted = _tryDecrypt(m['content'] as String? ?? '');
                return {...m, 'content': decrypted};
              }
              return m;
            })
            .toList());
  }

  // ==========================================================
  // GROUP CHAT STREAM
  // ==========================================================
  Stream<List<Map<String, dynamic>>> getGroupMessages(String groupId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId)
        .order('created_at', ascending: true);
  }

  // ==========================================================
  // RECENT CONVERSATIONS
  // ==========================================================
  Future<Map<String, Map<String, dynamic>>> getConversationPreviews(
      String userId) async {
    try {
      final msgs = await _supabase
          .from('messages')
          .select('id, sender_id, receiver_id, content, encrypted, created_at, type, read_at')
          .or('sender_id.eq.$userId,receiver_id.eq.$userId')
          .filter('group_id', 'is', 'null')
          .order('created_at', ascending: false);
      final Map<String, Map<String, dynamic>> previews = {};
      for (final m in msgs) {
        final partnerId = m['sender_id'] == userId
            ? m['receiver_id'] as String
            : m['sender_id'] as String;
        if (!previews.containsKey(partnerId)) {
          String content = m['content'] as String? ?? '';
          if (m['encrypted'] == true) {
            content = _tryDecrypt(content);
          }
          if (m['type'] == 'voice') content = '🎤 Voice message';
          if (m['type'] == 'image') content = '📷 Image';
          if (m['type'] == 'file') content = '📎 File';
          previews[partnerId] = {
            'content': content,
            'created_at': m['created_at'],
            'type': m['type'],
            'read_at': m['read_at'],
          };
        }
      }
      return previews;
    } catch (_) {
      return {};
    }
  }

  // ==========================================================
  // MARK AS READ
  // ==========================================================
  Future<void> markAsRead(String userId, String otherUserId) async {
    try {
      await _supabase
          .from('messages')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .filter('receiver_id', 'eq', userId)
          .filter('sender_id', 'eq', otherUserId)
          .filter('group_id', 'is', 'null')
          .filter('read_at', 'is', 'null');
    } catch (_) {}
  }

  // ==========================================================
  // FULL-TEXT SEARCH (decrypt search results)
  // ==========================================================
  Future<List<Map<String, dynamic>>> searchMessages(
      String userId, String query) async {
    await _ensureInit();
    try {
      final results = await _supabase
          .from('messages')
          .select('*, sender:sender_id(*)')
          .or('sender_id.eq.$userId,receiver_id.eq.$userId')
          .textSearch('content', query)
          .order('created_at', ascending: false)
          .limit(50);
      return results.map((m) {
        if (m['encrypted'] == true) {
          final decrypted = _tryDecrypt(m['content'] as String? ?? '');
          return {...m, 'content': decrypted};
        }
        return m;
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> searchGroupMessages(
      String groupId, String query) async {
    try {
      return await _supabase
          .from('messages')
          .select('*, sender:sender_id(*)')
          .eq('group_id', groupId)
          .textSearch('content', query)
          .order('created_at', ascending: false)
          .limit(50);
    } catch (_) {
      return [];
    }
  }

  // ==========================================================
  // FORWARD MESSAGE
  // ==========================================================
  Future<void> forwardMessage({
    required Map<String, dynamic> originalMessage,
    String? targetReceiverId,
    String? targetGroupId,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    await _ensureInit();

    final content = originalMessage['content'] as String? ?? '';
    final type = originalMessage['type'] as String? ?? 'text';
    final fileUrl = originalMessage['file_url'] as String?;
    final fileType = originalMessage['file_type'] as String?;
    final fileName = originalMessage['file_name'] as String?;
    final fileSize = originalMessage['file_size'] as int?;
    final voiceUrl = originalMessage['voice_url'] as String?;
    final voiceDuration = originalMessage['voice_duration'] as double?;

    String finalContent = content;
    bool isEncrypted = originalMessage['encrypted'] == true;

    // Re-encrypt for new recipient if forwarding to a DM
    if (targetReceiverId != null && type == 'text') {
      await _getPublicKey(targetReceiverId);
      if (_pubKeyCache.containsKey(targetReceiverId)) {
        finalContent = _tryEncrypt(content, targetReceiverId);
        isEncrypted = true;
      } else {
        isEncrypted = false;
      }
    }

    await _supabase.from('messages').insert({
      'sender_id': user.id,
      'receiver_id': targetReceiverId,
      'group_id': targetGroupId,
      'content': finalContent,
      'encrypted': isEncrypted,
      'file_url': fileUrl,
      'file_type': fileType,
      'file_name': fileName,
      'file_size': fileSize,
      'voice_url': voiceUrl,
      'voice_duration': voiceDuration,
      'type': type,
      'forwarded_from': originalMessage['id'],
    });
  }

  // ==========================================================
  // GET MESSAGE BY ID
  // ==========================================================
  Future<Map<String, dynamic>?> getMessage(String messageId) async {
    try {
      final m = await _supabase
          .from('messages')
          .select('*, sender:sender_id(*)')
          .eq('id', messageId)
          .single();
      if (m['encrypted'] == true) {
        final decrypted = _tryDecrypt(m['content'] as String? ?? '');
        return {...m, 'content': decrypted};
      }
      return m;
    } catch (_) {
      return null;
    }
  }

  void clearKeyCache() {
    _pubKeyCache.clear();
    _myPrivateKey = null;
  }
}
