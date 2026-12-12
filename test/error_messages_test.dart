import 'package:flutter_test/flutter_test.dart';
import 'package:dormhunt/services/cloud_repository.dart';
import 'package:dormhunt/widgets/dorm_image.dart';

void main() {
  test('Supabase auth errors become plain instructions', () {
    expect(CloudRepository.friendlyAuthError('Invalid login credentials'),
        'Wrong email or password.');
    expect(CloudRepository.friendlyAuthError('Email not confirmed'),
        contains('Confirm your email'));
    expect(CloudRepository.friendlyAuthError('User already registered'),
        contains('already exists'));
    expect(CloudRepository.friendlyAuthError('Something new'), 'Something new');
  });

  test('Database errors point at the fix', () {
    expect(CloudRepository.friendlyDbError('P0001', 'This room is already full.'),
        'This room is already full.');
    expect(CloudRepository.friendlyDbError('42P01', 'relation does not exist'),
        contains('schema.sql'));
    expect(CloudRepository.friendlyDbError('42501', 'denied'),
        contains('permission'));
  });

  test('Peso amounts get thousands separators', () {
    expect(formatPeso(3200), '3,200');
    expect(formatPeso(950), '950');
    expect(formatPeso(1234567), '1,234,567');
  });
}
