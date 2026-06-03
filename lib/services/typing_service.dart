import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

class TypingService {
  final SupabaseClient _supabase = Supabase.instance.client;
  RealtimeChannel? _channel;
  String? _currentUserId;
  String? _currentChannelId;
  final StreamController<Map<String, dynamic>> _controller =
      StreamController<Map<String, dynamic>>.broadcast();

  void startTyping(String conversationId) {
    _currentUserId ??= _supabase.auth.currentUser?.id;
    if (_currentUserId == null) return;
    _ensureChannel(conversationId);
    _channel?.sendBroadcastMessage(
      event: 'typing',
      payload: {'user_id': _currentUserId, 'is_typing': true},
    );
  }

  void stopTyping(String conversationId) {
    _currentUserId ??= _supabase.auth.currentUser?.id;
    if (_currentUserId == null) return;
    _ensureChannel(conversationId);
    _channel?.sendBroadcastMessage(
      event: 'typing',
      payload: {'user_id': _currentUserId, 'is_typing': false},
    );
  }

  void _ensureChannel(String conversationId) {
    if (_channel != null && _currentChannelId == conversationId) return;
    _channel?.unsubscribe();
    _currentChannelId = conversationId;
    _channel = _supabase.channel('typing_$conversationId');
    _channel!.onBroadcast(
      event: 'typing',
      callback: (payload) {
        final userId = payload['user_id'] as String?;
        if (userId != null && userId != _currentUserId) {
          _controller.add(payload);
        }
      },
    );
  }

  Stream<Map<String, dynamic>> get typingStream => _controller.stream;

  void subscribe(String conversationId) {
    _ensureChannel(conversationId);
    _channel?.subscribe();
  }

  void unsubscribe() {
    _channel?.unsubscribe();
    _channel = null;
    _currentChannelId = null;
  }

  void dispose() {
    unsubscribe();
    _controller.close();
  }
}
