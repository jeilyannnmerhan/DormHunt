import 'package:flutter_test/flutter_test.dart';
import 'package:dormhunt/models/reservation.dart';

void main() {
  test('Reservation survives a local save/load round trip', () {
    final original = Reservation(
      id: '1',
      dormId: 'd1',
      dormName: 'Happy House Dorm',
      roomId: 'r1',
      roomName: 'Room 101',
      studentName: 'Sam',
      status: ReservationStatus.pending,
      note: 'Can I move in early?',
      moveInDate: DateTime(2027, 1, 15),
      createdAt: DateTime(2026, 12, 11, 9, 30),
    );
    final copy = Reservation.fromJson(original.toJson());
    expect(copy.roomName, 'Room 101');
    expect(copy.moveInDate, DateTime(2027, 1, 15));
    expect(copy.isOpen, isTrue);
    expect(copy.copyWith(status: ReservationStatus.declined).isOpen, isFalse);
  });

  test('Old local reservations without an id still load', () {
    final legacy = Reservation.fromJson({
      'dormName': 'Happy House Dorm',
      'roomName': 'Room 102',
      'status': 'Pending',
      'createdAt': '2026-12-01T10:00:00.000',
    });
    expect(legacy.id, '2026-12-01T10:00:00.000');
    expect(legacy.moveInDate, isNull);
  });

  test('Reservation reads a Supabase row with joins', () {
    final r = Reservation.fromRow({
      'id': 'abc',
      'dorm_id': 'd1',
      'room_id': null,
      'status': 'Approved',
      'note': '',
      'move_in_date': '2027-02-01',
      'created_at': '2026-12-11T01:00:00+00:00',
      'student_name': 'Sam',
      'dorms': {'name': 'Real Dorm'},
      'rooms': null,
    });
    expect(r.dormName, 'Real Dorm');
    expect(r.roomName, 'Room no longer listed');
    expect(r.moveInDate, DateTime(2027, 2, 1));
  });
}
