import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rwizi/app/settings_cubit.dart';
import 'package:rwizi/core/settings/auto_lock_delay.dart';
import 'package:rwizi/services/settings_store.dart';

/// Stands in for secure storage, so these tests need no platform channels.
class _FakeSettingsStore implements SettingsStore {
  _FakeSettingsStore({this.saved, this.failWrites = false});

  ThemeMode? saved;
  bool? isBalHidden;
  final bool failWrites;
  int writes = 0;

  @override
  Future<ThemeMode?> readThemeMode() async => saved;

  @override
  Future<bool> readHideBalance() async => isBalHidden ?? false;

  @override
  Future<void> writeThemeMode(ThemeMode mode) async {
    writes++;
    if (failWrites) throw Exception('storage unavailable');
    saved = mode;
  }

  @override
  Future<void> writeHideBalance(bool hideBalance) {
    // TODO: implement writeBalanceStatus
    throw UnimplementedError();
  }

  @override
  Future<AutoLockDelay?> readAutoLock() {
    // TODO: implement readAutoLock
    throw UnimplementedError();
  }

  @override
  Future<bool?> readBiometricUnlock() {
    // TODO: implement readBiometricUnlock
    throw UnimplementedError();
  }

  @override
  Future<void> writeAutoLock(AutoLockDelay delay) {
    // TODO: implement writeAutoLock
    throw UnimplementedError();
  }

  @override
  Future<void> writeBiometricUnlock(bool on) {
    // TODO: implement writeBiometricUnlock
    throw UnimplementedError();
  }
}

void main() {
  group('SettingsCubit', () {
    test('follows the system theme when nothing is saved', () async {
      final SettingsCubit cubit = await SettingsCubit.load(
        _FakeSettingsStore(),
      );
      expect(cubit.state.themeMode, ThemeMode.system);
      await cubit.close();
    });

    test('starts with the saved choice', () async {
      final SettingsCubit cubit = await SettingsCubit.load(
        _FakeSettingsStore(saved: ThemeMode.dark),
      );
      expect(cubit.state.themeMode, ThemeMode.dark);
      await cubit.close();
    });

    test('applies a new choice and saves it', () async {
      final _FakeSettingsStore store = _FakeSettingsStore();
      final SettingsCubit cubit = await SettingsCubit.load(store);

      final Future<void> emitted = expectLater(
        cubit.stream,
        emits(const SettingsState(themeMode: ThemeMode.light)),
      );
      await cubit.setThemeMode(ThemeMode.light);
      await emitted;

      expect(store.saved, ThemeMode.light);
      await cubit.close();
    });

    test('does not write when the choice is unchanged', () async {
      final _FakeSettingsStore store = _FakeSettingsStore(
        saved: ThemeMode.dark,
      );
      final SettingsCubit cubit = await SettingsCubit.load(store);
      await cubit.setThemeMode(ThemeMode.dark);
      expect(store.writes, 0);
      await cubit.close();
    });

    test('keeps the new theme for this session if saving fails', () async {
      final SettingsCubit cubit = await SettingsCubit.load(
        _FakeSettingsStore(failWrites: true),
      );
      await cubit.setThemeMode(ThemeMode.dark);
      expect(cubit.state.themeMode, ThemeMode.dark);
      await cubit.close();
    });
  });
}
