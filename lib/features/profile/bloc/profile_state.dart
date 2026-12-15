import 'package:flutter/foundation.dart';
import 'package:rw_core/rw_core.dart';

import '../../../services/biometric_service.dart';
import '../../../services/platform_info.dart';

enum ProfileLoad { loading, ready, failed }

/// What Profile shows that isn't a setting: who's signed in, what the phone
/// unlocks with, and what it's running. Settings live in SettingsCubit,
/// identity in IdentityCubit; this holds the rest.
@immutable
final class ProfileState {
  const ProfileState({
    this.load = ProfileLoad.loading,
    this.profile,
    this.deviceChecked = false,
    this.biometric,
    this.device,
  });

  /// About [profile] only: the device facts never fail.
  final ProfileLoad load;
  final Profile? profile;

  /// The biometric and device checks have finished.
  final bool deviceChecked;

  /// What the phone unlocks with; null when none is set up.
  final BiometricKind? biometric;
  final DeviceInfo? device;

  ProfileState withProfile(ProfileLoad load, [Profile? profile]) {
    return ProfileState(
      load: load,
      profile: profile ?? this.profile,
      deviceChecked: deviceChecked,
      biometric: biometric,
      device: device,
    );
  }

  /// A whole new set of device facts, including "no biometrics" (null).
  ProfileState withDevice(BiometricKind? biometric, DeviceInfo? device) {
    return ProfileState(
      load: load,
      profile: profile,
      deviceChecked: true,
      biometric: biometric,
      device: device,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ProfileState &&
      other.load == load &&
      other.profile == profile &&
      other.deviceChecked == deviceChecked &&
      other.biometric == biometric &&
      other.device == device;

  @override
  int get hashCode =>
      Object.hash(load, profile, deviceChecked, biometric, device);

  @override
  String toString() => 'ProfileState($load, biometric: $biometric)';
}
