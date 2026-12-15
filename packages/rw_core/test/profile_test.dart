import 'dart:io';

import 'package:rw_core/rw_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatPhone', () {
    test('groups UK and Zimbabwean numbers', () {
      expect(formatPhone('+447700900123'), '+44 7700 900123');
      expect(formatPhone('+263771234567'), '+263 77 123 4567');
    });

    test('leaves anything else alone', () {
      expect(formatPhone('+15551234567'), '+15551234567');
      expect(formatPhone('0771234567'), '0771234567');
    });
  });

  test('a profile has initials and a phone for the screen', () {
    const tendai = Profile(
      firstName: 'Tendai',
      lastName: 'Moyo',
      phone: '+447700900123',
    );

    expect(tendai.fullName, 'Tendai Moyo');
    expect(tendai.initials, 'TM');
    expect(tendai.phoneDisplay, '+44 7700 900123');
    expect(tendai.toString(), isNot(contains('7700'))); // no number in logs
  });

  test('a bad profile.json fails with a FormatException', () {
    expect(
      () => ProfileDto.fromJson(const {'firstName': 'Tendai'}),
      throwsFormatException,
    );
  });

  group('MockProfileRepository', () {
    // Tests run from packages/rw_core, so the app's assets are two levels up.
    MockProfileRepository profiles() => MockProfileRepository(
      () => File('../../assets/mock/profile.json').readAsString(),
      latency: Duration.zero,
    );

    test('reads the seeded profile', () async {
      expect(
        await profiles().getProfile(),
        const Profile(
          firstName: 'Tendai',
          lastName: 'Moyo',
          phone: '+447700900123',
        ),
      );
    });

    test('offline throws OfflineException', () {
      final repository = profiles()..simulateOffline = true;

      expect(repository.getProfile(), throwsA(isA<OfflineException>()));
    });
  });
}
