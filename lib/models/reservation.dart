/// A student's request to reserve one room in a dorm.
///
/// Status flow (enforced by the database in cloud mode):
///   Pending  -> Approved | Declined   (dorm owner)
///   Pending  -> Cancelled             (student)
///   Approved -> Cancelled             (student or owner)
class ReservationStatus {
  ReservationStatus._();

  static const pending = 'Pending';
  static const approved = 'Approved';
  static const declined = 'Declined';
  static const cancelled = 'Cancelled';

  static bool isOpen(String status) => status == pending || status == approved;
}

class Reservation {
  final String id;
  final String dormId;
  final String dormName;
  final String roomId;
  final String roomName;
  final String studentName;
  final String status;
  final String note;
  final DateTime? moveInDate;
  final DateTime createdAt;

  const Reservation({
    required this.id,
    required this.dormId,
    required this.dormName,
    required this.roomId,
    required this.roomName,
    required this.studentName,
    required this.status,
    required this.note,
    required this.moveInDate,
    required this.createdAt,
  });

  bool get isOpen => ReservationStatus.isOpen(status);

  Reservation copyWith({String? status}) => Reservation(
        id: id,
        dormId: dormId,
        dormName: dormName,
        roomId: roomId,
        roomName: roomName,
        studentName: studentName,
        status: status ?? this.status,
        note: note,
        moveInDate: moveInDate,
        createdAt: createdAt,
      );

  /// From a Supabase `reservations` row selected with
  /// `dorms(name), rooms(name)` joins.
  factory Reservation.fromRow(Map<String, dynamic> row) {
    final dorm = row['dorms'] as Map?;
    final room = row['rooms'] as Map?;
    final moveIn = row['move_in_date'] as String?;
    return Reservation(
      id: row['id'] as String,
      dormId: row['dorm_id'] as String? ?? '',
      dormName: dorm?['name'] as String? ?? 'Dorm',
      roomId: row['room_id'] as String? ?? '',
      roomName: room?['name'] as String? ?? 'Room no longer listed',
      studentName: row['student_name'] as String? ?? '',
      status: row['status'] as String? ?? ReservationStatus.pending,
      note: row['note'] as String? ?? '',
      moveInDate: moveIn == null ? null : DateTime.parse(moveIn),
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );
  }

  /// Local (SharedPreferences) storage format.
  Map<String, dynamic> toJson() => {
        'id': id,
        'dormId': dormId,
        'dormName': dormName,
        'roomId': roomId,
        'roomName': roomName,
        'studentName': studentName,
        'status': status,
        'note': note,
        'moveInDate': moveInDate?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Reservation.fromJson(Map<String, dynamic> json) {
    final moveIn = json['moveInDate'] as String?;
    final created = json['createdAt'] as String?;
    return Reservation(
      // Older local entries had no id; fall back to the timestamp.
      id: json['id'] as String? ?? created ?? '',
      dormId: json['dormId'] as String? ?? '',
      dormName: json['dormName'] as String? ?? 'Dorm',
      roomId: json['roomId'] as String? ?? '',
      roomName: json['roomName'] as String? ?? '',
      studentName: json['studentName'] as String? ?? '',
      status: json['status'] as String? ?? ReservationStatus.pending,
      note: json['note'] as String? ?? '',
      moveInDate: moveIn == null ? null : DateTime.parse(moveIn),
      createdAt: created == null ? DateTime.now() : DateTime.parse(created),
    );
  }
}
