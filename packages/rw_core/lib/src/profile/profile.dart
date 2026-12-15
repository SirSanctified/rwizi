/// The person using the app, as the server knows them.
final class Profile {
  const Profile({
    required this.firstName,
    required this.lastName,
    required this.phone,
  });

  final String firstName;
  final String lastName;

  /// In E.164 form, as stored: "+447700900123".
  final String phone;

  String get fullName => '$firstName $lastName';

  /// "TM", for the avatar.
  String get initials =>
      '${_first(firstName)}${_first(lastName)}'.toUpperCase();

  /// For the screen: "+44 7700 900123".
  String get phoneDisplay => formatPhone(phone);

  static String _first(String name) => name.isEmpty ? '' : name[0];

  @override
  bool operator ==(Object other) =>
      other is Profile &&
      other.firstName == firstName &&
      other.lastName == lastName &&
      other.phone == phone;

  @override
  int get hashCode => Object.hash(firstName, lastName, phone);

  // No phone number in logs.
  @override
  String toString() => 'Profile($initials)';
}

/// Groups an E.164 number the way people write it at home: UK numbers as
/// +44 7700 900123, Zimbabwean ones as +263 77 123 4567. Anything else is
/// returned as it is.
String formatPhone(String e164) {
  final digits = e164.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.startsWith('+44') && digits.length == 13) {
    final rest = digits.substring(3);
    return '+44 ${rest.substring(0, 4)} ${rest.substring(4)}';
  }
  if (digits.startsWith('+263') && digits.length == 13) {
    final rest = digits.substring(4);
    return '+263 ${rest.substring(0, 2)} ${rest.substring(2, 5)} '
        '${rest.substring(5)}';
  }
  return e164;
}

/// profile.json as it arrives. Checks the shape, so a bad file fails here
/// with a clear message rather than deep inside a screen.
final class ProfileDto {
  const ProfileDto({
    required this.firstName,
    required this.lastName,
    required this.phone,
  });

  factory ProfileDto.fromJson(Map<String, Object?> json) {
    return switch (json) {
      {
        'firstName': final String firstName,
        'lastName': final String lastName,
        'phone': final String phone,
      } =>
        ProfileDto(firstName: firstName, lastName: lastName, phone: phone),
      _ => throw FormatException('Not a profile: $json'),
    };
  }

  final String firstName;
  final String lastName;
  final String phone;
}

extension ProfileDtoMapping on ProfileDto {
  Profile toDomain() =>
      Profile(firstName: firstName, lastName: lastName, phone: phone);
}
