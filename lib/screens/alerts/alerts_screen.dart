import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/medication.dart';
import '../../services/storage_service.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  List<_Alert> _alerts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _generateAlerts();
  }

  Future<void> _generateAlerts() async {
    final meds = await StorageService.getMedications();
    final alerts = <_Alert>[];
    final now = TimeOfDay.now();
    final nowMinutes = now.hour * 60 + now.minute;

    for (final med in meds) {
      for (int i = 0; i < med.doseSlots.length; i++) {
        final slot = med.doseSlots[i];
        final slotMinutes = _parseTimeToMinutes(slot.time);
        if (slotMinutes == null) continue;

        final diffMinutes = slotMinutes - nowMinutes;

        if (slot.taken) {
          // Dose confirmed
          alerts.add(
            _Alert(
              icon: '✅',
              title: 'Dose Confirmed',
              subtitle:
                  '${med.name} ${med.dosage} taken at ${slot.takenAt ?? slot.time}',
              status: 'Taken',
              statusColor: AppTheme.statusTaken,
              priority: 4,
            ),
          );
        } else if (diffMinutes < 0 && diffMinutes > -120) {
          // Missed dose — passed within last 2 hours
          alerts.add(
            _Alert(
              icon: '⚠️',
              title: 'Missed Dose',
              subtitle: '${med.name} ${med.dosage} was missed at ${slot.time}',
              status: 'Critical',
              statusColor: AppTheme.statusCritical,
              priority: 1,
            ),
          );
        } else if (diffMinutes >= 0 && diffMinutes <= 30) {
          // Upcoming dose — within next 30 minutes
          alerts.add(
            _Alert(
              icon: '🔔',
              title: 'Upcoming Dose',
              subtitle: '${med.name} ${med.dosage} due in $diffMinutes minutes',
              status: 'Info',
              statusColor: AppTheme.statusInfo,
              priority: 2,
            ),
          );
        }

        // Refill reminder — if refill date is set and within 7 days
        if (med.refillDate != null && i == 0) {
          final daysLeft = _daysUntilRefill(med.refillDate!);
          if (daysLeft != null && daysLeft <= 7) {
            alerts.add(
              _Alert(
                icon: '📦',
                title: 'Refill Reminder',
                subtitle:
                    '${med.name} refill due in $daysLeft day${daysLeft == 1 ? '' : 's'}',
                status: daysLeft <= 3 ? 'Critical' : 'Soon',
                statusColor: daysLeft <= 3
                    ? AppTheme.statusCritical
                    : AppTheme.statusPending,
                priority: daysLeft <= 3 ? 1 : 3,
              ),
            );
          }
        }
      }
    }

    // Sort by priority (1 = highest)
    alerts.sort((a, b) => a.priority.compareTo(b.priority));

    setState(() {
      _alerts = alerts;
      _isLoading = false;
    });
  }

  // Parse "8:00 AM" to minutes since midnight
  int? _parseTimeToMinutes(String timeString) {
    try {
      final parts = timeString.trim().split(' ');
      if (parts.length < 2) return null;
      final timeParts = parts[0].split(':');
      if (timeParts.length < 2) return null;
      final period = parts[1].toUpperCase();
      int hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
      return hour * 60 + minute;
    } catch (e) {
      return null;
    }
  }

  // Calculate days until refill date
  int? _daysUntilRefill(String refillDate) {
    try {
      final parts = refillDate.split('/');
      if (parts.length < 3) return null;
      final date = DateTime(
        int.parse(parts[2]),
        int.parse(parts[1]),
        int.parse(parts[0]),
      );
      final today = DateTime.now();
      return date.difference(today).inDays;
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Purple header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(
              top: 60,
              left: 24,
              right: 24,
              bottom: 28,
            ),
            color: AppTheme.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Alerts',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Important reminders, refill notices, and missed doses.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),

          // Alerts list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _alerts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🎉', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 16),
                        const Text(
                          'All clear!',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'No alerts right now.\nKeep up the good work!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Refresh button
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() => _isLoading = true);
                            _generateAlerts();
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Refresh'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(140, 44),
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _generateAlerts,
                    color: AppTheme.primary,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: _alerts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final alert = _alerts[index];
                        return _AlertCard(alert: alert);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// Alert data model
class _Alert {
  final String icon;
  final String title;
  final String subtitle;
  final String status;
  final Color statusColor;
  final int priority; // 1=critical, 2=upcoming, 3=soon, 4=taken

  const _Alert({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.statusColor,
    required this.priority,
  });
}

class _AlertCard extends StatelessWidget {
  final _Alert alert;

  const _AlertCard({required this.alert});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: alert.priority == 1
            ? Border.all(color: alert.statusColor.withOpacity(0.3), width: 1)
            : null,
      ),
      child: Row(
        children: [
          Text(alert.icon, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  alert.subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: alert.statusColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              alert.status,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: alert.statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
