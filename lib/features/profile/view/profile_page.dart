import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../auth/bloc/auth_bloc.dart';
import '../../identity/bloc/identity_cubit.dart';
import '../../kyc/bloc/kyc_flow_state.dart';
import '../../kyc/kyc_flow.dart';

/// Placeholder Profile with what's needed to test the app's base: the
/// identity status, a way into the KYC flow, and Sign out.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.watch<IdentityCubit>().state;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(RwSpace.screen),
        children: [
          Text('Identity: ${status.name}', style: RwType.title),
          const SizedBox(height: RwSpace.md),
          if (status == IdentityStatus.notStarted ||
              status == IdentityStatus.rejected)
            FilledButton(
              // Root Navigator: the flow covers the tab bar.
              onPressed: () => Navigator.of(context, rootNavigator: true)
                  .push(KycFlow.route(entry: KycEntry.home)),
              child: const Text('Verify identity'),
            ),
          const SizedBox(height: RwSpace.md),
          OutlinedButton(
            onPressed: () =>
                context.read<AuthBloc>().add(const SignOutRequested()),
            child: const Text('Sign out of this phone'),
          ),
        ],
      ),
    );
  }
}
