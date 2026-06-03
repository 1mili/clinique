import 'package:supabase_flutter/supabase_flutter.dart';

class DatabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ==========================================================
  // PROFILE
  // ==========================================================
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    try {
      return await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();
    } catch (_) {
      return null;
    }
  }

  Future<void> updateProfile(String userId, Map<String, dynamic> data) async {
    await _supabase.from('profiles').update(data).eq('id', userId);
  }

  Future<List<Map<String, dynamic>>> getStaff() async {
    try {
      return await _supabase
          .from('profiles')
          .select()
          .inFilter('role', ['doctor', 'nurse']);
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getDoctors() async {
    try {
      return await _supabase
          .from('profiles')
          .select()
          .eq('role', 'doctor');
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    try {
      return await _supabase
          .from('profiles')
          .select()
          .ilike('full_name', '%$query%')
          .limit(20);
    } catch (_) {
      return [];
    }
  }

  // ==========================================================
  // GROUPS
  // ==========================================================
  Future<List<Map<String, dynamic>>> getMyGroups(String userId) async {
    try {
      return await _supabase
          .from('groups')
          .select('*, group_members!inner(*)')
          .eq('group_members.user_id', userId);
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getGroupMembers(String groupId) async {
    try {
      return await _supabase
          .from('group_members')
          .select('*, profile:user_id(*)')
          .eq('group_id', groupId);
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> createGroup(
      String name, String description, String createdBy,
      {List<String>? memberIds}) async {
    final group = await _supabase
        .from('groups')
        .insert({
          'name': name,
          'description': description,
          'created_by': createdBy,
        })
        .select()
        .single();

    final members = [createdBy, ...?memberIds];
    await _supabase.from('group_members').insert(
          members.map((uid) => {
                'group_id': group['id'],
                'user_id': uid,
                'role': uid == createdBy ? 'admin' : 'member',
              }).toList(),
        );
    return group;
  }

  Future<void> addGroupMember(String groupId, String userId) async {
    await _supabase.from('group_members').insert({
      'group_id': groupId,
      'user_id': userId,
    });
  }

  Future<void> removeGroupMember(String groupId, String userId) async {
    await _supabase
        .from('group_members')
        .delete()
        .eq('group_id', groupId)
        .eq('user_id', userId);
  }

  // ==========================================================
  // CONVERSATIONS (private chat partners)
  // ==========================================================
  Future<List<Map<String, dynamic>>> getConversations(String userId) async {
    try {
      final sent = await _supabase
          .from('messages')
          .select('receiver_id')
          .eq('sender_id', userId)
          .not('receiver_id', 'is', null);
      final received = await _supabase
          .from('messages')
          .select('sender_id')
          .eq('receiver_id', userId);

      final ids = <String>{};
      for (final m in [...sent, ...received]) {
        final id = (m['receiver_id'] ?? m['sender_id']) as String?;
        if (id != null) ids.add(id);
      }
      if (ids.isEmpty) return [];

      return await _supabase
          .from('profiles')
          .select()
          .inFilter('id', ids.toList());
    } catch (_) {
      return [];
    }
  }

  // ==========================================================
  // APPOINTMENTS
  // ==========================================================
  Future<List<Map<String, dynamic>>> getAppointments(String userId) async {
    try {
      return await _supabase
          .from('appointments')
          .select('*, doctor:doctor_id(*), patient:patient_id(*)')
          .or('patient_id.eq.$userId,doctor_id.eq.$userId')
          .order('appointment_date', ascending: true);
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getTodaysAppointments() async {
    try {
      final today = DateTime.now().toIso8601String().split('T')[0];
      return await _supabase
          .from('appointments')
          .select('*, doctor:doctor_id(*), patient:patient_id(*)')
          .eq('appointment_date', today)
          .order('time_slot', ascending: true);
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAppointmentsForDate(
      String dateStr) async {
    try {
      return await _supabase
          .from('appointments')
          .select('*, doctor:doctor_id(*), patient:patient_id(*)')
          .eq('appointment_date', dateStr)
          .order('time_slot', ascending: true);
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>?> getNextAppointment(String userId) async {
    try {
      final data = await _supabase
          .from('appointments')
          .select('*, doctor:doctor_id(*)')
          .or('patient_id.eq.$userId,doctor_id.eq.$userId')
          .eq('status', 'scheduled')
          .order('appointment_date', ascending: true)
          .limit(1);
      if (data.isNotEmpty) return data.first;
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> createAppointment(Map<String, dynamic> data) async {
    try {
      await _supabase.from('appointments').insert(data);
    } catch (_) {}
  }

  Future<void> updateAppointment(String id, Map<String, dynamic> data) async {
    try {
      await _supabase
          .from('appointments')
          .update(data)
          .eq('id', id);
    } catch (_) {}
  }

  Future<void> deleteAppointment(String id) async {
    try {
      await _supabase.from('appointments').delete().eq('id', id);
    } catch (_) {}
  }

  Future<void> updateAppointmentStatus(String id, String status) async {
    try {
      await _supabase
          .from('appointments')
          .update({'status': status})
          .eq('id', id);
    } catch (_) {}
  }

  // ==========================================================
  // TASKS
  // ==========================================================
  Future<List<Map<String, dynamic>>> getTasks({bool? urgent}) async {
    try {
      var q = _supabase.from('tasks').select('*, assignee:assigned_to(*)');
      if (urgent == true) q = q.eq('urgent', true);
      return await q.order('created_at', ascending: false);
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getUrgentTasks() async {
    return getTasks(urgent: true);
  }

  Future<Map<String, dynamic>> createTask(Map<String, dynamic> data) async {
    final task = await _supabase.from('tasks').insert(data).select().single();
    return task;
  }

  Future<void> updateTaskStatus(String id, String status) async {
    await _supabase
        .from('tasks')
        .update({'status': status})
        .eq('id', id);
  }

  // ==========================================================
  // NOTIFICATIONS
  // ==========================================================
  Future<List<Map<String, dynamic>>> getNotifications(String userId) async {
    try {
      return await _supabase
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);
    } catch (_) {
      return [];
    }
  }

  Stream<List<Map<String, dynamic>>> getNotificationsStream(
      String userId) {
    return _supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false);
  }

  Future<int> getUnreadCount(String userId) async {
    try {
      final data = await _supabase
          .from('notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('read', false);
      return (data as List).length;
    } catch (_) {
      return 0;
    }
  }

  Future<void> markNotificationRead(String id) async {
    await _supabase
        .from('notifications')
        .update({'read': true})
        .eq('id', id);
  }

  Future<void> markAllRead(String userId) async {
    await _supabase
        .from('notifications')
        .update({'read': true})
        .eq('user_id', userId)
        .eq('read', false);
  }

  // ==========================================================
  // ADMIN
  // ==========================================================
  Future<List<Map<String, dynamic>>> getAllProfiles({
    String? search,
    String? roleFilter,
    int limit = 50,
  }) async {
    try {
      var q = _supabase.from('profiles').select();
      if (search != null && search.isNotEmpty) {
        q = q.ilike('full_name', '%$search%');
      }
      if (roleFilter != null && roleFilter.isNotEmpty) {
        q = q.eq('role', roleFilter);
      }
      return await q.order('created_at', ascending: false).limit(limit);
    } catch (_) {
      return [];
    }
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    try {
      await _supabase
          .from('profiles')
          .update({'role': newRole})
          .eq('id', userId);
    } catch (_) {}
  }

  Future<int> getTotalUsers() async {
    try {
      final data = await _supabase.from('profiles').select('id');
      return (data as List).length;
    } catch (_) {
      return 0;
    }
  }

  Future<int> getTotalMessages() async {
    try {
      final data = await _supabase.from('messages').select('id');
      return (data as List).length;
    } catch (_) {
      return 0;
    }
  }

  Future<int> getTotalAppointmentsToday() async {
    try {
      final today = DateTime.now().toIso8601String().split('T')[0];
      final data = await _supabase
          .from('appointments')
          .select('id')
          .eq('appointment_date', today);
      return (data as List).length;
    } catch (_) {
      return 0;
    }
  }

  Future<int> getTotalAppointmentsMonth() async {
    try {
      final now = DateTime.now();
      final first = DateTime(now.year, now.month, 1)
          .toIso8601String()
          .split('T')[0];
      final last = DateTime(now.year, now.month + 1, 0)
          .toIso8601String()
          .split('T')[0];
      final data = await _supabase
          .from('appointments')
          .select('id')
          .gte('appointment_date', first)
          .lte('appointment_date', last);
      return (data as List).length;
    } catch (_) {
      return 0;
    }
  }

  Future<int> getPendingTasks() async {
    try {
      final data = await _supabase
          .from('tasks')
          .select('id')
          .eq('status', 'pending');
      return (data as List).length;
    } catch (_) {
      return 0;
    }
  }

  Future<Map<String, int>> getUsersByRole() async {
    try {
      final data = await _supabase.from('profiles').select('role');
      final counts = <String, int>{};
      for (final row in data as List) {
        final role = row['role'] as String? ?? 'unknown';
        counts[role] = (counts[role] ?? 0) + 1;
      }
      return counts;
    } catch (_) {
      return {};
    }
  }

}
