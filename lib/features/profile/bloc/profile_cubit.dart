import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_core/rw_core.dart';

import '../../../services/biometric_service.dart';
import '../../../services/platform_info.dart';
import 'profile_state.dart';

export 'profile_state.dart';

/// Loads what Profile shows besides settings. Created by ProfilePage, so it
/// lives as long as the tab does.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    required this._profiles,
    required this._biometrics,
    required this._platform,
  }) : super(const ProfileState());

  final ProfileRepository _profiles;
  final BiometricService _biometrics;
  final PlatformInfo _platform;

  /// The profile and the device facts, side by side: a failed profile
  /// doesn't hold up the "Running on" line, or the reverse.
  Future<void> start() => Future.wait([loadProfile(), checkDevice()]);

  /// Also Try again after a failed load.
  Future<void> loadProfile() async {
    if (state.load != ProfileLoad.loading) {
      emit(state.withProfile(ProfileLoad.loading));
    }
    try {
      final profile = await _profiles.getProfile();
      if (!isClosed) emit(state.withProfile(ProfileLoad.ready, profile));
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) emit(state.withProfile(ProfileLoad.failed));
    }
  }

  /// What the phone unlocks with, and what it's running. Profile calls it
  /// again when the app comes back, in case the person set up Face ID or a
  /// fingerprint in the phone's settings meanwhile.
  Future<void> checkDevice() async {
    try {
      final (biometric, device) = await (
        _biometrics.available(),
        _platform.describe(),
      ).wait;
      if (!isClosed) emit(state.withDevice(biometric, device));
    } on ParallelWaitError catch (error, stackTrace) {
      // Both services catch their own failures, so this is unexpected.
      addError(error, stackTrace);
      if (!isClosed) emit(state.withDevice(null, null));
    }
  }
}
