import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config.dart';
import '../l10n/app_localizations.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final _db = DatabaseService();
  final _auth = AuthService();
  DateTime _focusDate = DateTime.now();
  List<Map<String, dynamic>> _appointments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(_focusDate);
    final data = await _db.getAppointmentsForDate(dateStr);
    if (mounted) {
      setState(() {
        _appointments = data;
        _loading = false;
      });
    }
  }

  void _changeDate(int days) {
    setState(() {
      _focusDate = _focusDate.add(Duration(days: days));
    });
    _load();
  }

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  Widget build(BuildContext context) {
    final headerLocale = Localizations.localeOf(context).languageCode;
    final header = DateFormat('EEEE, MMMM d', headerLocale).format(_focusDate);
    final isToday = _focusDate.day == DateTime.now().day &&
        _focusDate.month == DateTime.now().month &&
        _focusDate.year == DateTime.now().year;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppConfig.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(l10n.schedule),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddAppointment,
        backgroundColor: AppConfig.primaryColor,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            color: Theme.of(context).colorScheme.surface,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => _changeDate(-1),
                ),
                Column(
                  children: [
                    Text(header,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    if (isToday)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        margin: const EdgeInsets.only(top: 4),
                        decoration: BoxDecoration(
                          color: AppConfig.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(l10n.today,
                            style: TextStyle(
                                color: AppConfig.primaryColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => _changeDate(1),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _appointments.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                height:
                                    MediaQuery.of(context).size.height * 0.3,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.event_busy_rounded,
                                          size: 56,
                                          color: AppConfig.textLight
                                              .withValues(alpha: 0.5)),
                                      const SizedBox(height: 12),
                                      Text(l10n.noAppointmentsForDate,
                                          style: TextStyle(
                                              color: AppConfig.textSecondary,
                                              fontSize: 16)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _appointments.length,
                            itemBuilder: (_, i) {
                          final a = _appointments[i];
                          final doctor =
                              a['doctor'] as Map<String, dynamic>?;
                          final patient =
                              a['patient'] as Map<String, dynamic>?;
                          final timeSlot =
                              a['time_slot']?.toString() ?? '';
                          final status =
                              a['status'] as String? ?? 'scheduled';

                          Color statusColor;
                          switch (status) {
                            case 'confirmed':
                              statusColor = Colors.green;
                              break;
                            case 'cancelled':
                              statusColor = AppConfig.accentColor;
                              break;
                            default:
                              statusColor = Colors.orange;
                          }

                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _showAppointmentActions(a),
                            child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2)),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 60,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppConfig.primaryColor
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        timeSlot.length >= 5
                                            ? timeSlot.substring(0, 5)
                                            : timeSlot,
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        doctor?['full_name'] ?? l10n.doctor,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        patient?['full_name'] ?? l10n.patient,
                                        style: const TextStyle(
                                            color: AppConfig.textSecondary,
                                            fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    status[0].toUpperCase() +
                                        status.substring(1),
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: statusColor),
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

  void _showAppointmentActions(Map<String, dynamic> appointment) {
    final isCancelled = appointment['status'] == 'cancelled';
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
                leading: const Icon(Icons.cancel_outlined,
                    color: AppConfig.accentColor),
                title: Text(l10n.cancel),
                onTap: () {
                  Navigator.pop(ctx);
                  _db
                      .updateAppointmentStatus(
                          appointment['id'], 'cancelled')
                      .then((_) => _load());
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_calendar_rounded,
                    color: AppConfig.primaryColor),
                title: Text(l10n.reschedule),
                onTap: () {
                  Navigator.pop(ctx);
                  _showReschedule(appointment);
                },
              ),
            ] else
              ListTile(
                leading: const Icon(Icons.restore_rounded,
                    color: AppConfig.primaryColor),
                title: Text(l10n.reopenAppointment),
                onTap: () {
                  Navigator.pop(ctx);
                  _db
                      .updateAppointmentStatus(
                          appointment['id'], 'scheduled')
                      .then((_) => _load());
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline,
                  color: AppConfig.accentColor),
              title: Text(l10n.delete,
                  style: const TextStyle(color: AppConfig.accentColor)),
              onTap: () {
                Navigator.pop(ctx);
                _db
                    .deleteAppointment(appointment['id'])
                    .then((_) => _load());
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
      initialDate: _focusDate,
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
                _load();
              });
            },
            child: Text(l10n.save),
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
      initialDate: _focusDate,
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
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.cancel)),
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
                _load();
              });
            },
            child: Text(l10n.create),
          ),
        ],
      ),
    );
  }
}
