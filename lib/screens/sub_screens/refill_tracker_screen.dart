import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/medication.dart';
import '../../services/storage_service.dart';

class RefillTrackerScreen extends StatefulWidget {
  const RefillTrackerScreen({super.key});

  @override
  State<RefillTrackerScreen> createState() => _RefillTrackerScreenState();
}

class _RefillTrackerScreenState extends State<RefillTrackerScreen> {
  List<Medication> _medications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMedications();
  }

  Future<void> _loadMedications() async {
    final meds = await StorageService.getMedications();
    setState(() {
      _medications = meds;
      _isLoading = false;
    });
  }

  int? _daysUntilRefill(String? refillDate) {
    if (refillDate == null) return null;
    try {
      final parts = refillDate.split('/');
      if (parts.length < 3) return null;
      final date = DateTime(
        int.parse(parts[2]),
        int.parse(parts[1]),
        int.parse(parts[0]),
      );
      return date.difference(DateTime.now()).inDays;
    } catch (_) {
      return null;
    }
  }

  Color _progressColor(int days) {
    if (days <= 5) return AppTheme.statusCritical;
    if (days <= 15) return AppTheme.statusPending;
    return AppTheme.statusActive;
  }

  String _statusLabel(int days) {
    if (days <= 5) return 'Low';
    if (days <= 15) return 'Soon';
    return 'Good';
  }

  Color _statusColor(int days) {
    if (days <= 5) return AppTheme.statusCritical;
    if (days <= 15) return AppTheme.statusPending;
    return AppTheme.statusActive;
  }

  double _progressValue(int days) => (days / 30).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final medsWithRefill = _medications
        .where((m) => m.refillDate != null)
        .toList();

    final criticalMeds = medsWithRefill.where((m) {
      final days = _daysUntilRefill(m.refillDate);
      return days != null && days <= 3;
    }).toList();

    return Scaffold(
      body: Column(
        children: [
          // Purple header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(
              top: 60,
              left: 16,
              right: 24,
              bottom: 24,
            ),
            color: AppTheme.primary,
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const SizedBox(width: 8),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Refill Tracker',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Monitor your medication supply levels.',
                      style: TextStyle(fontSize: 13, color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : medsWithRefill.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('📦', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 16),
                        const Text(
                          'No refill dates set',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Add a refill date when adding\nor editing a medication.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // Medication refill cards
                        ...medsWithRefill.map((med) {
                          final days = _daysUntilRefill(med.refillDate);
                          if (days == null) return const SizedBox();
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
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
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${med.name} ${med.dosage}',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _statusColor(
                                          days,
                                        ).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _statusLabel(days),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _statusColor(days),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '$days days remaining',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: _progressValue(days),
                                    minHeight: 8,
                                    backgroundColor: Colors.grey.shade200,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      _progressColor(days),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),

                        // Warning banner for critical meds
                        if (criticalMeds.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3CD),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.statusPending.withOpacity(0.4),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('⏰', style: TextStyle(fontSize: 20)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Refill Reminder',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${criticalMeds.map((m) => m.name).join(', ')} ${criticalMeds.length == 1 ? 'is' : 'are'} running critically low. Contact your pharmacy as soon as possible.',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
