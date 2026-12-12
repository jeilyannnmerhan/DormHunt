import 'package:flutter_test/flutter_test.dart';
import 'package:dormhunt/services/app_repository.dart';

void main() {
  test('greetingName uses first name or falls back to email prefix', () {
    expect(
      AppRepository.greetingName(name: 'Worldofmarvis Visto', email: 'v@example.com'),
      'Worldofmarvis',
    );
    expect(
      AppRepository.greetingName(name: '', email: 'vistoedmar25@gmail.com'),
      'vistoedmar25',
    );
    expect(
      AppRepository.greetingName(name: '   ', email: '  alice@batstateu.edu.ph '),
      'alice',
    );
    expect(AppRepository.greetingName(name: '', email: ''), 'there');
  });

  test('displayName and initialsFor fall back to email prefix when name is empty', () {
    expect(
      AppRepository.displayName(name: '', email: 'vistoedmar25@gmail.com'),
      'vistoedmar25',
    );
    expect(
      AppRepository.initialsFor(name: 'Edmar Visto', email: 'vistoedmar25@gmail.com'),
      'EV',
    );
    expect(
      AppRepository.initialsFor(name: '', email: 'vistoedmar25@gmail.com'),
      'V',
    );
    expect(AppRepository.initialsFor(name: '', email: ''), '?');
  });
}
