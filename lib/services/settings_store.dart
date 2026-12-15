import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/settings/auto_lock_delay.dart';

/// Where settings are kept.
///
/// SettingsCubit depends on this interface, not on secure storage, so tests
/// pass a fake and run without platform channels. That is the repository
/// pattern, at its smallest.
abstract interface class SettingsStore {
  /// The saved theme mode, or null if there isn't one.
  Future<ThemeMode?> readThemeMode();

  /// Saves [mode] for the next launch.
  Future<void> writeThemeMode(ThemeMode mode);

  /// The saved choice, or null if there isn't one.
  Future<bool?> readHideBalance();

  /// Saves the [hideBalance] for the next launch
  Future<void> writeHideBalance(bool hideBalance);

  /// Whether Face ID or fingerprint unlock is on, or null if never set.
  Future<bool?> readBiometricUnlock();
  Future<void> writeBiometricUnlock(bool on);

  /// The saved auto-lock delay, or null if never set (or unknown).
  Future<AutoLockDelay?> readAutoLock();
  Future<void> writeAutoLock(AutoLockDelay delay);
}

/// Settings in the iOS Keychain or Android's Keystore-backed storage.
///
/// The theme isn't a secret, but flutter_secure_storage is the only key-value
/// store on the take-home's package list, so it holds settings as well as the
/// PIN record and keys.
class SecureSettingsStore implements SettingsStore {
  /// Wraps the app's single [FlutterSecureStorage], created in main.
  const SecureSettingsStore(this._storage);

  final FlutterSecureStorage _storage;

  static const String _themeModeKey = 'settings.theme_mode';
  static const String _hideBalanceKey = 'settings.hide_balance';
  static const String _biometricUnlockKey = 'settings.biometric_unlock';
  static const String _autoLockKey = 'settings.auto_lock';

  @override
  Future<ThemeMode?> readThemeMode() async {
    try {
      final String? raw = await _storage.read(key: _themeModeKey);
      // asNameMap returns null for a missing or unknown value, so an entry
      // from an older version falls back to the system theme.
      return ThemeMode.values.asNameMap()[raw];
    } on PlatformException {
      // Keystore entries can become unreadable, for example after a backup
      // is restored to a new phone. Starting on the system theme is better
      // than not starting.
      return null;
    }
  }

  @override
  Future<bool?> readHideBalance() async {
    try {
      return switch (await _storage.read(key: _hideBalanceKey)) {
        'true' => true,
        'false' => false,
        _ => null, // missing or unreadable
      };
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> writeThemeMode(ThemeMode mode) {
    return _storage.write(key: _themeModeKey, value: mode.name);
  }

  @override
  Future<void> writeHideBalance(bool hideBalance) {
    return _storage.write(key: _hideBalanceKey, value: hideBalance.toString());
  }

  @override
  Future<bool?> readBiometricUnlock() async {
    try {
      return switch (await _storage.read(key: _biometricUnlockKey)) {
        'true' => true,
        'false' => false,
        _ => null,
      };
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> writeBiometricUnlock(bool on) =>
      _storage.write(key: _biometricUnlockKey, value: '$on');

  @override
  Future<AutoLockDelay?> readAutoLock() async {
    try {
      // null for a missing or unknown name, so an old value falls back.
      return AutoLockDelay.values.asNameMap()[await _storage.read(
        key: _autoLockKey,
      )];
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> writeAutoLock(AutoLockDelay delay) =>
      _storage.write(key: _autoLockKey, value: delay.name);
}
