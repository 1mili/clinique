import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config.dart';
import '../l10n/app_localizations.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import '../widgets/profile_header.dart';
import '../widgets/shimmer_loading.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _db = DatabaseService();
  final _auth = AuthService();
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _appointments = [];
  List<Map<String, dynamic>> _urgentTasks = [];
  List<Map<String, dynamic>> _notifications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      final r = await Future.wait([
        _db.getProfile(user.id),
        _db.getTodaysAppointments(),
        _db.getUrgentTasks(),
        _db.getNotifications(user.id),
      ]);
      if (mounted) {
        setState(() {
          _profile = r[0] as Map<String, dynamic>?;
          _appointments = r[1] as dynamic;
          _urgentTasks = r[2] as dynamic;
          _notifications = r[3] as dynamic;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: DashboardShimmer());
    }
    final now = DateTime.now();
    final locale = Localizations.localeOf(context).languageCode;
    final dateStr = DateFormat('EEEE, MMMM d', locale).format(now);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              ProfileHeader(
                fullName: _profile?['full_name'] as String? ?? 'Staff',
                location: _profile?['location'] as String? ??
                    _profile?['role'] as String? ?? 'Staff',
                avatarUrl: _profile?['avatar_url'] as String?,
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today,
                        size: 16, color: AppConfig.textSecondary),
                    const SizedBox(width: 6),
                    Text(dateStr,
                        style: const TextStyle(
                            color: AppConfig.textSecondary, fontSize: 14)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppConfig.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        l10n.countToday(_appointments.length),
                        style: const TextStyle(
                            color: AppConfig.primaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              _buildTodaySchedule(),
              const SizedBox(height: 16),
              _buildUrgentTasks(),
              const SizedBox(height: 16),
              _buildNotificationsFeed(),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTodaySchedule() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppConfig.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.schedule_rounded,
                    size: 18, color: AppConfig.primaryColor),
              ),
              const SizedBox(width: 10),
              Text(l10n.todaysSchedule,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton(
                onPressed: () => _showAddAppointment(),
                style: TextButton.styleFrom(
                  backgroundColor: AppConfig.primaryColor.withValues(alpha: 0.08),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 16, color: AppConfig.primaryColor),
                    const SizedBox(width: 4),
                    Text('Add',
                        style: TextStyle(fontSize: 12, color: AppConfig.primaryColor)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_appointments.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppConfig.softShadow(null),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline,
                      color: AppConfig.successColor, size: 24),
                  const SizedBox(width: 12),
                  Text(l10n.noAppointments,
                      style: const TextStyle(color: AppConfig.textSecondary, fontSize: 14)),
                ],
              ),
            )
          else
            ...List.generate(_appointments.length, (i) {
              final a = _appointments[i];
              final doctor = a['doctor'] as Map<String, dynamic>?;
              final patient = a['patient'] as Map<String, dynamic>?;
              final timeSlot = a['time_slot']?.toString();
              final timeDisplay = timeSlot != null && timeSlot.length >= 5
                  ? timeSlot.substring(0, 5)
                  : '';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  borderRadius: BorderRadius.circular(16),
                  color: Theme.of(context).colorScheme.surface,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _showAppointmentActions(a),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: AppConfig.softShadow(null),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: AppConfig.primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  timeDisplay,
                                  style: const TextStyle(
                                      color: AppConfig.primaryColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doctor?['full_name'] ?? l10n.unknown,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600, fontSize: 14),
                                ),
                                Text(
                                  patient?['full_name'] ?? 'Patient',
                                  style: const TextStyle(
                                      color: AppConfig.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: a['status'] == 'confirmed'
                                  ? Colors.green.withValues(alpha: 0.1)
                                  : a['status'] == 'cancelled'
                                      ? Colors.red.withValues(alpha: 0.1)
                                      : Colors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              a['status'] as String? ?? '',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: a['status'] == 'confirmed'
                                    ? Colors.green
                                    : a['status'] == 'cancelled'
                                        ? Colors.red
                                        : Colors.orange,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildUrgentTasks() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppConfig.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.warning_amber_rounded,
                    size: 18, color: AppConfig.accentColor),
              ),
              const SizedBox(width: 10),
              Text(l10n.urgentTasks,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton(
                onPressed: () => _showAddTask(),
                style: TextButton.styleFrom(
                  backgroundColor: AppConfig.accentColor.withValues(alpha: 0.08),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 16, color: AppConfig.accentColor),
                    const SizedBox(width: 4),
                    Text('Add',
                        style: TextStyle(fontSize: 12, color: AppConfig.accentColor)),
                  ],
                ),
              ),
            ],
          ),
          if (_urgentTasks.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppConfig.softShadow(null),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: AppConfig.successColor, size: 20),
                  const SizedBox(width: 10),
                  Text(l10n.noTasks,
                      style: const TextStyle(color: AppConfig.textSecondary)),
                ],
              ),
            )
          else
            ...List.generate(_urgentTasks.length, (i) {
              final t = _urgentTasks[i];
              return Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppConfig.accentColor.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppConfig.accentColor.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppConfig.accentColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.priority_high,
                          color: AppConfig.accentColor, size: 16),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(t['title'] as String? ?? '',
                          style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    Checkbox(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4)),
                      value: t['status'] == 'completed',
                      onChanged: (_) => _db
                          .updateTaskStatus(t['id'], 'completed')
                          .then((_) => _loadData()),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildNotificationsFeed() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppConfig.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.notifications_rounded,
                    size: 18, color: AppConfig.primaryColor),
              ),
              const SizedBox(width: 10),
              Text(l10n.notifications,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(),
              if (_notifications.isNotEmpty)
                TextButton(
                  onPressed: () =>
                      _db.markAllRead(_auth.currentUser!.id),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(l10n.markAllRead,
                      style: const TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_notifications.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppConfig.softShadow(null),
              ),
              child: Center(
                child: Text(l10n.noNotifications,
                    style: const TextStyle(color: AppConfig.textSecondary)),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppConfig.softShadow(null),
              ),
              child: Column(
                children: List.generate(
                  _notifications.length > 5 ? 5 : _notifications.length,
                  (i) {
                    final n = _notifications[i];
                    return InkWell(
                      borderRadius: i == 0
                          ? const BorderRadius.vertical(top: Radius.circular(14))
                          : null,
                      onTap: () => _db.markNotificationRead(n['id']),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: n['read'] == true
                              ? Colors.transparent
                              : AppConfig.primaryColor.withValues(alpha: 0.04),
                          border: Border(
                            bottom: BorderSide(
                                color: Colors.grey.withValues(alpha: 0.08)),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (n['read'] != true)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppConfig.primaryColor,
                                  shape: BoxShape.circle,
                                ),
                              )
                            else
                              const SizedBox(width: 8),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(n['title'] as String? ?? '',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13)),
                                  if (n['body'] != null)
                                    Text(n['body'] as String,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: AppConfig.textSecondary,
                                            fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showAddAppointment() async {
    final doctors = await _db.getDoctors();
    if (!mounted) return;
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null || !mounted) return;
    String? selectedDoctor;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(l10n.selectDoctor),
        content: DropdownButtonFormField<String>(
          decoration: InputDecoration(
            labelText: l10n.doctor,
            border: const OutlineInputBorder(),
          ),
          items: doctors.map((d) {
            return DropdownMenuItem(
              value: d['id'] as String,
              child: Text(d['full_name'] as String? ?? ''),
            );
          }).toList(),
          onChanged: (v) => selectedDoctor = v,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel)),
          TextButton(
            onPressed: () {
              if (selectedDoctor == null) return;
              _db.createAppointment({
                'patient_id': _auth.currentUser!.id,
                'doctor_id': selectedDoctor,
                'appointment_date': DateFormat('yyyy-MM-dd').format(date),
                'time_slot': '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                'status': 'scheduled',
              }).then((_) {
                if (ctx.mounted) Navigator.pop(ctx);
                _loadData();
              });
            },
            child: Text(l10n.create),
          ),
        ],
      ),
    );
  }

  void _showAppointmentActions(Map<String, dynamic> appointment) {
    final isCancelled = appointment['status'] == 'cancelled';
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.appointmentActions,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            if (!isCancelled) ...[
              ListTile(
                leading: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppConfig.accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.cancel_outlined,
                      color: AppConfig.accentColor),
                ),
                title: Text(l10n.cancelAppointment),
                onTap: () {
                  Navigator.pop(ctx);
                  _db
                      .updateAppointmentStatus(
                          appointment['id'], 'cancelled')
                      .then((_) => _loadData());
                },
              ),
              ListTile(
                leading: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppConfig.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.edit_calendar_rounded,
                      color: AppConfig.primaryColor),
                ),
                title: Text(l10n.reschedule),
                onTap: () {
                  Navigator.pop(ctx);
                  _showReschedule(appointment);
                },
              ),
            ] else
              ListTile(
                leading: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppConfig.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.restore_rounded,
                      color: AppConfig.primaryColor),
                ),
                title: Text(l10n.reopenAppointment),
                onTap: () {
                  Navigator.pop(ctx);
                  _db
                      .updateAppointmentStatus(
                          appointment['id'], 'scheduled')
                      .then((_) => _loadData());
                },
              ),
            ListTile(
              leading: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppConfig.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.delete_outline,
                    color: AppConfig.accentColor),
              ),
              title: Text(l10n.delete,
                  style: const TextStyle(color: AppConfig.accentColor)),
              onTap: () {
                Navigator.pop(ctx);
                _db
                    .deleteAppointment(appointment['id'])
                    .then((_) => _loadData());
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showReschedule(Map<String, dynamic> appointment) async {
    final doctors = await _db.getDoctors();
    if (!mounted) return;
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null || !mounted) return;
    String? selectedDoctor;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(l10n.selectDoctor),
        content: DropdownButtonFormField<String>(
          decoration: InputDecoration(
            labelText: l10n.doctor,
            border: const OutlineInputBorder(),
          ),
          items: doctors.map((d) {
            return DropdownMenuItem(
              value: d['id'] as String,
              child: Text(d['full_name'] as String? ?? ''),
            );
          }).toList(),
          onChanged: (v) => selectedDoctor = v,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel)),
          TextButton(
            onPressed: () {
              if (selectedDoctor == null) return;
              _db.updateAppointment(appointment['id'], {
                'doctor_id': selectedDoctor,
                'appointment_date':
                    DateFormat('yyyy-MM-dd').format(date),
                'time_slot':
                    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                'status': 'scheduled',
              }).then((_) {
                if (ctx.mounted) Navigator.pop(ctx);
                _loadData();
              });
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  void _showAddTask() async {
    final ctl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(l10n.newUrgentTask),
        content: TextField(
          controller: ctl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.taskTitle,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel)),
          TextButton(
            onPressed: () {
              if (ctl.text.trim().isNotEmpty) {
                _db.createTask({
                  'title': ctl.text.trim(),
                  'urgent': true,
                  'created_by': _auth.currentUser!.id,
                  'status': 'pending',
                }).then((_) {
                  if (ctx.mounted) Navigator.pop(ctx);
                  _loadData();
                });
              }
            },
            child: Text(l10n.add),
          ),
        ],
      ),
    );
    ctl.dispose();
  }
}
