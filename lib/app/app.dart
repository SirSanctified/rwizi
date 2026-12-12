import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../features/welcome/view/welcome_page.dart';
import 'settings_cubit.dart';

/// The root widget: theme, theme mode and, for now, the Foundations page.
class RwiziApp extends StatelessWidget {
  /// [settings] is loaded in main before the first frame.
  const RwiziApp({
    required this.settings,
    required this.pinRepository,
    super.key,
  });
  final PinRepository pinRepository;

  final SettingsCubit settings;

  @override
  Widget build(BuildContext context) {
    // .value because main created the cubit; BlocProvider shares it but
    // doesn't own it.
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>(
          create: (_) => const MockAuthRepository(),
        ),
        RepositoryProvider<PinRepository>.value(value: pinRepository),
      ],
      child: BlocProvider<SettingsCubit>.value(
        value: settings,
        // Rebuilds MaterialApp only when the theme mode changes, not when
        // other settings do.
        child: BlocSelector<SettingsCubit, SettingsState, ThemeMode>(
          selector: (SettingsState state) => state.themeMode,
          builder: (BuildContext context, ThemeMode themeMode) {
            return MaterialApp(
              title: 'Rwizi',
              debugShowCheckedModeBanner: false,
              theme: RwTheme.light(),
              darkTheme: RwTheme.dark(),
              // ThemeMode.system follows the phone. MaterialApp animates
              // between the two themes, which is what RwTokens.lerp is for.
              themeMode: themeMode,
              // Replaced by AppGate once sign-in exists.
              home: const WelcomePage(),
            );
          },
        ),
      ),
    );
  }
}
