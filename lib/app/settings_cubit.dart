import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/settings_store.dart';

/// App-wide settings. Only the theme for now; hide balance, biometric unlock
/// and auto-lock join it later, each as one more field.
@immutable
class SettingsState {
  /// Follows the phone's light or dark setting until the person picks one.
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.hideBalance = true,
  });

  /// System, Light or Dark, from Profile.
  final ThemeMode themeMode;
  final bool hideBalance;

  /// A copy with the given fields changed.
  SettingsState copyWith({ThemeMode? themeMode, bool? hideBalance}) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      hideBalance: hideBalance ?? this.hideBalance,
    );
  }

  // Written by hand because equatable isn't on the allowed package list.
  // Bloc skips emitting a state equal to the current one, so this matters.
  @override
  bool operator ==(Object other) =>
      other is SettingsState &&
      other.themeMode == themeMode &&
      other.hideBalance == hideBalance;

  @override
  int get hashCode => Object.hash(themeMode, hideBalance);
}

/// Holds the settings, applies changes at once and saves them.
///
/// A Cubit rather than a Bloc: changes are plain method calls with no event
/// timing to manage (no debounce, no dropping), so events would add nothing.
class SettingsCubit extends Cubit<SettingsState> {
  /// Use [load] in the app. This constructor is for tests that need a
  /// specific starting state.
  SettingsCubit(this._store, super.initialState);

  final SettingsStore _store;

  /// Reads the saved settings before the first frame, so someone who chose
  /// Dark never sees a flash of the light theme on launch.
  static Future<SettingsCubit> load(SettingsStore store) async {
    final (themeMode, hideBalance) = await (
      store.readThemeMode(),
      store.readHideBalance(),
    ).wait;
    return SettingsCubit(
      store,
      SettingsState(
        themeMode: themeMode ?? ThemeMode.system,
        hideBalance: hideBalance ?? false,
      ),
    );
  }

  /// Switches the theme straight away, then saves the choice. If saving
  /// fails, the new theme still holds until the app closes.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == state.themeMode) return;
    emit(state.copyWith(themeMode: mode));
    try {
      await _store.writeThemeMode(mode);
    } on Exception catch (error, stackTrace) {
      // Reported to BlocObserver for logging; not shown to the person,
      // because the theme they picked is already on screen.
      addError(error, stackTrace);
    }
  }

  /// Toggles the [hideBalance] to the new state and saves the new state
  Future<void> toggleHideBalance() async {
    emit(state.copyWith(hideBalance: !state.hideBalance));
    try {
      await _store.writeHideBalance(state.hideBalance);
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }
}
