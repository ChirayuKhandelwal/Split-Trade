enum AttendanceStatus { present, absent, halfDay, leave }

class AttendanceRecord {
  final String id;
  final String staffId;
  final DateTime date;
  final AttendanceStatus status;
  final String? checkInTime;
  final String? checkOutTime;
  final String? notes;

  AttendanceRecord({
    required this.id,
    required this.staffId,
    required this.date,
    required this.status,
    this.checkInTime,
    this.checkOutTime,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'staffId': staffId,
      'date': date.toIso8601String(),
      'status': status.name,
      'checkInTime': checkInTime,
      'checkOutTime': checkOutTime,
      'notes': notes,
    };
  }

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      id: map['id'] ?? '',
      staffId: map['staffId'] ?? '',
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      status: AttendanceStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => AttendanceStatus.present,
      ),
      checkInTime: map['checkInTime'],
      checkOutTime: map['checkOutTime'],
      notes: map['notes'],
    );
  }
}

class StaffMember {
  final String id;
  final String name;
  final String role;
  final String phone;
  final double dailySalary;
  final DateTime joiningDate;

  StaffMember({
    required this.id,
    required this.name,
    required this.role,
    required this.phone,
    required this.dailySalary,
    required this.joiningDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'role': role,
      'phone': phone,
      'dailySalary': dailySalary,
      'joiningDate': joiningDate.toIso8601String(),
    };
  }

  factory StaffMember.fromMap(Map<String, dynamic> map) {
    return StaffMember(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      role: map['role'] ?? 'Staff',
      phone: map['phone'] ?? '',
      dailySalary: (map['dailySalary'] ?? 0.0).toDouble(),
      joiningDate: DateTime.tryParse(map['joiningDate'] ?? '') ?? DateTime.now(),
    );
  }
}
