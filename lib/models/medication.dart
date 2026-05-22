class DoseSlot {
  final String time;
  final bool taken;
  final String? takenAt; // actual time it was taken

  DoseSlot({required this.time, this.taken = false, this.takenAt});

  Map<String, dynamic> toJson() => {
    'time': time,
    'taken': taken,
    'takenAt': takenAt,
  };

  factory DoseSlot.fromJson(Map<String, dynamic> json) => DoseSlot(
    time: json['time'],
    taken: json['taken'] ?? false,
    takenAt: json['takenAt'],
  );

  DoseSlot copyWith({bool? taken, String? takenAt}) => DoseSlot(
    time: time,
    taken: taken ?? this.taken,
    takenAt: takenAt ?? this.takenAt,
  );
}

class Medication {
  final String id;
  final String name;
  final String dosage;
  final String frequency;
  final String timeOfDose;
  final String instructions;
  final String? refillDate;
  final bool isActive;
  final List<DoseSlot> doseSlots;
  final String lastResetDate; // tracks when slots were last reset

  Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.timeOfDose,
    required this.instructions,
    this.refillDate,
    this.isActive = true,
    List<DoseSlot>? doseSlots,
    String? lastResetDate,
  }) : doseSlots = doseSlots ?? _generateSlots(frequency, timeOfDose),
       lastResetDate = lastResetDate ?? _todayString();

  // Auto-generate time slots based on frequency
  static List<DoseSlot> _generateSlots(String frequency, String firstTime) {
    switch (frequency) {
      case 'Twice daily':
        return [DoseSlot(time: firstTime), DoseSlot(time: '8:00 PM')];
      case 'Three times daily':
        return [
          DoseSlot(time: firstTime),
          DoseSlot(time: '1:00 PM'),
          DoseSlot(time: '8:00 PM'),
        ];
      case 'Every other day':
      case 'Weekly':
      case 'As needed':
      case 'Once daily':
      default:
        return [DoseSlot(time: firstTime)];
    }
  }

  static String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  // How many doses required today
  int get totalDoses => doseSlots.length;

  // How many taken today
  int get takenToday => doseSlots.where((s) => s.taken).length;

  // Are all doses taken?
  bool get allTaken => takenToday == totalDoses;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'dosage': dosage,
    'frequency': frequency,
    'timeOfDose': timeOfDose,
    'instructions': instructions,
    'refillDate': refillDate,
    'isActive': isActive,
    'doseSlots': doseSlots.map((s) => s.toJson()).toList(),
    'lastResetDate': lastResetDate,
  };

  factory Medication.fromJson(Map<String, dynamic> json) => Medication(
    id: json['id'],
    name: json['name'],
    dosage: json['dosage'],
    frequency: json['frequency'],
    timeOfDose: json['timeOfDose'],
    instructions: json['instructions'],
    refillDate: json['refillDate'],
    isActive: json['isActive'] ?? true,
    doseSlots:
        (json['doseSlots'] as List?)
            ?.map((s) => DoseSlot.fromJson(s))
            .toList() ??
        [],
    lastResetDate: json['lastResetDate'] ?? _todayString(),
  );

  Medication copyWith({List<DoseSlot>? doseSlots, String? lastResetDate}) =>
      Medication(
        id: id,
        name: name,
        dosage: dosage,
        frequency: frequency,
        timeOfDose: timeOfDose,
        instructions: instructions,
        refillDate: refillDate,
        isActive: isActive,
        doseSlots: doseSlots ?? this.doseSlots,
        lastResetDate: lastResetDate ?? this.lastResetDate,
      );
}
