import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

class PresenceService {
  static final PresenceService _instance = PresenceService._();
  factory PresenceService() => _instance;
  PresenceService._();

  RealtimeChannel? _channel;
  final Set<String> _onlineUsers = {};
  final StreamController<Set<String>> _controller =
      StreamController<Set<String>>.broadcast();

  Stream<Set<String>> get onlineUsers => _controller.stream;
  Set<String> get currentOnline => Set.unmodifiable(_onlineUsers);

  bool get isTracking => _channel != null;

  void trackPresence(String userId) {
    _channel?.unsubscribe();
    _channel = Supabase.instance.client.channel('online_users');

    _channel!.onPresenceSync((_) {
      final state = _channel!.presenceState();
      final ids = <String>{};
      for (final entry in state) {
        ids.add(entry.key);
      }
      _onlineUsers
        ..clear()
        ..addAll(ids);
      if (!_controller.isClosed) {
        _controller.add(Set.from(ids));
      }
    });

    _channel!.subscribe((status, _) {
      if (status == RealtimeSubscribeStatus.subscribed) {
        _channel!.track({
          'user_id': userId,
          'online_at': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  void stopTracking() {
    _channel?.untrack();
    _channel?.unsubscribe();
    _channel = null;
    _onlineUsers.clear();
  }

  void dispose() {
    stopTracking();
    _controller.close();
  }
}
