import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/medication.dart';
import '../../services/storage_service.dart';
import '../../services/notification_service.dart';
import 'interaction_warning_screen.dart';

class AddMedicationScreen extends StatefulWidget {
  const AddMedicationScreen({super.key});

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _instructionsController = TextEditingController();
  String _frequency = 'Once daily';
  TimeOfDay _firstDoseTime = const TimeOfDay(hour: 8, minute: 0);
  DateTime? _refillDate;
  int _intervalHours = 8; // default interval between doses

  final List<String> _frequencies = [
    'Once daily',
    'Twice daily',
    'Three times daily',
    'Every other day',
    'Weekly',
    'As needed',
  ];

  final List<int> _intervalOptions = [2, 3, 4, 6, 8, 12];

  // How many doses for selected frequency
  int get _doseCount {
    switch (_frequency) {
      case 'Twice daily':
        return 2;
      case 'Three times daily':
        return 3;
      default:
        return 1;
    }
  }

  // Whether to show interval picker
  bool get _showIntervalPicker => _doseCount > 1;

  // Generate preview of all dose times
  List<String> get _doseTimePreview {
    final times = <String>[];
    int totalMinutes = _firstDoseTime.hour * 60 + _firstDoseTime.minute;
    for (int i = 0; i < _doseCount; i++) {
      final hour = (totalMinutes ~/ 60) % 24;
      final minute = totalMinutes % 60;
      final tod = TimeOfDay(hour: hour, minute: minute);
      times.add(_formatTime(tod));
      totalMinutes += _intervalHours * 60;
    }
    return times;
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _pickFirstDoseTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _firstDoseTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _firstDoseTime = picked);
  }

  Future<void> _pickRefillDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _refillDate = picked);
  }

  // Build dose slots from first time + interval
  List<DoseSlot> _buildDoseSlots() {
    final slots = <DoseSlot>[];
    int totalMinutes = _firstDoseTime.hour * 60 + _firstDoseTime.minute;
    for (int i = 0; i < _doseCount; i++) {
      final hour = (totalMinutes ~/ 60) % 24;
      final minute = totalMinutes % 60;
      final tod = TimeOfDay(hour: hour, minute: minute);
      slots.add(DoseSlot(time: _formatTime(tod)));
      totalMinutes += _intervalHours * 60;
    }
    return slots;
  }

  void _saveMedication() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a medication name.'),
          backgroundColor: AppTheme.statusCritical,
        ),
      );
      return;
    }

    final id =
        DateTime.now().millisecondsSinceEpoch.toString() +
        Random().nextInt(1000).toString();

    final medication = Medication(
      id: id,
      name: _nameController.text.trim(),
      dosage: _dosageController.text.trim(),
      frequency: _frequency,
      timeOfDose: _formatTime(_firstDoseTime),
      instructions: _instructionsController.text.trim(),
      refillDate: _refillDate != null
          ? '${_refillDate!.day}/${_refillDate!.month}/${_refillDate!.year}'
          : null,
      doseSlots: _buildDoseSlots(),
    );

    // Check for interactions
    final interactingMeds = ['lisinopril', 'warfarin', 'metformin'];
    final existingMeds = await StorageService.getMedications();
    final hasInteraction = existingMeds.any(
      (m) => interactingMeds.contains(m.name.toLowerCase()),
    );

    if (hasInteraction && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => InteractionWarningScreen(medication: medication),
        ),
      );
      return;
    }

    await StorageService.saveMedication(medication);
    await NotificationService.scheduleMedicationReminders(medication);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medication saved!'),
          backgroundColor: AppTheme.statusActive,
        ),
      );
      Navigator.pop(context, true);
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
                      'Add Medication',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Enter your medication details below.',
                      style: TextStyle(fontSize: 13, color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Form
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Medication name
                  _FieldLabel('Medication Name'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(hintText: 'e.g. Aspirin'),
                  ),
                  const SizedBox(height: 20),

                  // Dosage
                  _FieldLabel('Dosage'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _dosageController,
                    decoration: const InputDecoration(hintText: 'e.g. 100mg'),
                  ),
                  const SizedBox(height: 20),

                  // Frequency
                  _FieldLabel('Frequency'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _frequency,
                        isExpanded: true,
                        items: _frequencies
                            .map(
                              (f) => DropdownMenuItem(value: f, child: Text(f)),
                            )
                            .toList(),
                        onChanged: (val) => setState(() => _frequency = val!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // First dose time
                  _FieldLabel(
                    _doseCount > 1 ? 'First Dose Time' : 'Time of Dose',
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _pickFirstDoseTime,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatTime(_firstDoseTime),
                            style: const TextStyle(fontSize: 15),
                          ),
                          const Icon(
                            Icons.access_time,
                            color: AppTheme.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Interval picker — only for multi-dose
                  if (_showIntervalPicker) ...[
                    _FieldLabel('Interval Between Doses'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _intervalHours,
                          isExpanded: true,
                          items: _intervalOptions
                              .map(
                                (h) => DropdownMenuItem(
                                  value: h,
                                  child: Text('Every $h hours'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _intervalHours = val!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Dose time preview card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.primary.withOpacity(0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Dose Schedule Preview',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ..._doseTimePreview.asMap().entries.map(
                            (e) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: AppTheme.primary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${e.key + 1}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Dose ${e.key + 1}  ·  ${e.value}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Instructions
                  _FieldLabel('Instructions'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _instructionsController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. After breakfast, with water',
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Refill date
                  _FieldLabel('Refill Date'),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _pickRefillDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _refillDate == null
                                ? 'Select date'
                                : '${_refillDate!.day}/${_refillDate!.month}/${_refillDate!.year}',
                            style: TextStyle(
                              fontSize: 15,
                              color: _refillDate == null
                                  ? AppTheme.textSecondary
                                  : AppTheme.textPrimary,
                            ),
                          ),
                          const Icon(
                            Icons.calendar_today,
                            color: AppTheme.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Save button
                  ElevatedButton(
                    onPressed: _saveMedication,
                    child: const Text(
                      'Save Medication',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Cancel button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        side: const BorderSide(color: AppTheme.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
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

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppTheme.textSecondary,
      ),
    );
  }
}
