import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/medication.dart';
import '../../services/storage_service.dart';

class EditMedicationScreen extends StatefulWidget {
  final Medication medication;

  const EditMedicationScreen({super.key, required this.medication});

  @override
  State<EditMedicationScreen> createState() => _EditMedicationScreenState();
}

class _EditMedicationScreenState extends State<EditMedicationScreen> {
  late TextEditingController _nameController;
  late TextEditingController _dosageController;
  late TextEditingController _instructionsController;
  late String _frequency;
  late TimeOfDay _firstDoseTime;
  DateTime? _refillDate;
  late int _intervalHours;

  final List<String> _frequencies = [
    'Once daily',
    'Twice daily',
    'Three times daily',
    'Every other day',
    'Weekly',
    'As needed',
  ];

  final List<int> _intervalOptions = [2, 3, 4, 6, 8, 12];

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

  bool get _showIntervalPicker => _doseCount > 1;

  @override
  void initState() {
    super.initState();
    final med = widget.medication;
    _nameController = TextEditingController(text: med.name);
    _dosageController = TextEditingController(text: med.dosage);
    _instructionsController = TextEditingController(text: med.instructions);
    _frequency = med.frequency;
    _firstDoseTime = _parseTime(med.timeOfDose);
    _intervalHours = 8;

    // Parse refill date if exists
    if (med.refillDate != null) {
      try {
        final parts = med.refillDate!.split('/');
        _refillDate = DateTime(
          int.parse(parts[2]),
          int.parse(parts[1]),
          int.parse(parts[0]),
        );
      } catch (_) {}
    }
  }

  TimeOfDay _parseTime(String timeString) {
    try {
      final parts = timeString.trim().split(' ');
      final timeParts = parts[0].split(':');
      final period = parts[1].toUpperCase();
      int hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
      return TimeOfDay(hour: hour, minute: minute);
    } catch (_) {
      return const TimeOfDay(hour: 8, minute: 0);
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  List<String> get _doseTimePreview {
    final times = <String>[];
    int totalMinutes = _firstDoseTime.hour * 60 + _firstDoseTime.minute;
    for (int i = 0; i < _doseCount; i++) {
      final hour = (totalMinutes ~/ 60) % 24;
      final minute = totalMinutes % 60;
      times.add(_formatTime(TimeOfDay(hour: hour, minute: minute)));
      totalMinutes += _intervalHours * 60;
    }
    return times;
  }

  List<DoseSlot> _buildDoseSlots() {
    final slots = <DoseSlot>[];
    int totalMinutes = _firstDoseTime.hour * 60 + _firstDoseTime.minute;
    for (int i = 0; i < _doseCount; i++) {
      final hour = (totalMinutes ~/ 60) % 24;
      final minute = totalMinutes % 60;
      slots.add(
        DoseSlot(
          time: _formatTime(TimeOfDay(hour: hour, minute: minute)),
        ),
      );
      totalMinutes += _intervalHours * 60;
    }
    return slots;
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
      initialDate: _refillDate ?? DateTime.now().add(const Duration(days: 30)),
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

  void _saveChanges() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a medication name.'),
          backgroundColor: AppTheme.statusCritical,
        ),
      );
      return;
    }

    final updated = Medication(
      id: widget.medication.id,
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

    await StorageService.updateMedication(updated);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medication updated!'),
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
                      'Edit Medication',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Update your medication details.',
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
                  _FieldLabel('Medication Name'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(hintText: 'e.g. Aspirin'),
                  ),
                  const SizedBox(height: 20),

                  _FieldLabel('Dosage'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _dosageController,
                    decoration: const InputDecoration(hintText: 'e.g. 100mg'),
                  ),
                  const SizedBox(height: 20),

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

                    // Preview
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
                                    decoration: const BoxDecoration(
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

                  _FieldLabel('Instructions'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _instructionsController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. After breakfast, with water',
                    ),
                  ),
                  const SizedBox(height: 20),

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

                  ElevatedButton(
                    onPressed: _saveChanges,
                    child: const Text(
                      'Save Changes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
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
