import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/view/splash_page.dart';
import '../features/welcome/view/welcome_page.dart';
import 'tab_shell.dart';

/// The bottom of the app's Navigator: picks the root screen from AuthBloc.
///
/// Nothing pushes Home. Onboarding pushes its screens on top of Welcome;
/// when the PIN is saved, AuthBloc becomes signedIn and this swaps to the
/// tabs underneath, so they're waiting when the KYC flow pops.
class AppGate extends StatelessWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select((AuthBloc bloc) => bloc.state.status);
    return BlocListener<AuthBloc, AuthState>(
      // Signing out swaps this screen, but anything pushed above it (a flow
      // left open) would stay on top. Clear the stack back to this route.
      // Only on sign-out: when the PIN is created, the onboarding screens
      // above must stay until Create PIN's Continue moves on.
      listenWhen: (previous, current) =>
          previous.status == AuthStatus.signedIn &&
          current.status == AuthStatus.signedOut,
      listener: (context, _) =>
          Navigator.of(context).popUntil((route) => route.isFirst),
      child: switch (status) {
        AuthStatus.unknown => const SplashPage(),
        AuthStatus.signedOut => const WelcomePage(),
        AuthStatus.signedIn => const TabShell(),
      },
    );
  }
}
