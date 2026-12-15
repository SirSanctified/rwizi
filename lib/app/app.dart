import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/card/card.dart';
import '../features/identity/bloc/identity_cubit.dart';
import '../services/file_pick_service.dart';
import '../services/permission_service.dart';
import '../services/camera_service.dart';
import '../services/biometric_service.dart';
import '../services/platform_info.dart';
import 'app_gate.dart';
import 'auto_lock.dart';
import 'settings_cubit.dart';

/// The root widget, and the composition root: the one place that decides
/// which implementation each interface gets. Swap a mock for a real API
/// client here, and nothing else changes.
///
/// Order matters: repositories first, then the app-wide blocs built from
/// them, then MaterialApp, so every route can reach all of them.
class RwiziApp extends StatelessWidget {
  /// Everything here is created in main: [settings] must be loaded before
  /// the first frame, and the others share one secure store.
  const RwiziApp({
    required this.settings,
    required this.secrets,
    required this.pins,
    required this.vault,
    super.key,
  });

  final SettingsCubit settings;
  final SecretStore secrets;
  final PinRepository pins;
  final PhotoVault vault;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        // .value: main created these, so the providers share them but
        // don't own them.
        RepositoryProvider<PinRepository>.value(value: pins),
        RepositoryProvider<PhotoVault>.value(value: vault),
        // Keep your existing AuthRepository line if it differs from this.
        RepositoryProvider<AuthRepository>(create: (_) => MockAuthRepository()),
        RepositoryProvider<KycRepository>(
          create: (_) => MockKycRepository(secrets),
        ),
        RepositoryProvider<PermissionService>(
          create: (_) => const PermissionHandlerService(),
        ),
        RepositoryProvider<CameraService>(
          create: (_) => const PluginCameraService(),
        ),

        RepositoryProvider<FilePickService>(
          create: (_) => const PluginFilePickService(),
        ),
        RepositoryProvider<WalletRepository>(
          create: (_) => MockWalletRepository(
            () =>
                rootBundle.loadString('assets/mock/wallet.json', cache: false),
          ),
        ),
        RepositoryProvider<TransactionRepository>(
          create: (_) => MockTransactionRepository(
            () => rootBundle.loadString(
              'assets/mock/transactions.json',
              cache: false,
            ),
          ),
        ),
        RepositoryProvider<RecipientRepository>(
          create: (_) => MockRecipientRepository(
            () => rootBundle.loadString('assets/mock/recipients.json'),
          ),
        ),
        RepositoryProvider<TransferRepository>(
          create: (context) => MockTransferRepository(
            wallets: context.read<WalletRepository>(),
            transactions: context.read<TransactionRepository>(),
          ),
        ),
        RepositoryProvider<CardRepository>(
          create: (context) => MockCardRepository(
            secrets,
            wallets: context.read<WalletRepository>(),
          ),
        ),
        RepositoryProvider<WalletProvisioningService>(
          // The pretend phone has the wallet its platform would have.
          create: (_) => MockWalletProvisioningService(
            wallet: switch (defaultTargetPlatform) {
              TargetPlatform.iOS => PhoneWallet.apple,
              TargetPlatform.android => PhoneWallet.google,
              _ => null,
            },
          ),
        ),
        RepositoryProvider<ProfileRepository>(
          create: (_) => MockProfileRepository(
            () => rootBundle.loadString('assets/mock/profile.json'),
          ),
        ),
        RepositoryProvider<BiometricService>(
          create: (_) => LocalAuthBiometricService(),
        ),
        RepositoryProvider<PlatformInfo>(
          create: (_) => const ChannelPlatformInfo(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>.value(value: settings),
          // Read at once by AppGate, so lazy creation makes no difference.
          BlocProvider<AuthBloc>(
            create: (context) => AuthBloc(
              pins: context.read<PinRepository>(),
              // Read each time the app comes back, so a change in Profile
              // counts from the next time the app is hidden.
              lockAfter: () => settings.state.autoLock.duration,
            )..add(const AuthStarted()),
          ),
          // Created when Home or Profile first reads it. Its stream starts
          // with the current status, so starting late misses nothing.
          BlocProvider<IdentityCubit>(
            create: (context) =>
                IdentityCubit(context.read<KycRepository>())..start(),
          ),
          BlocProvider<CardCubit>(
            create: (context) => CardCubit(
              cards: context.read<CardRepository>(),
              wallets: context.read<WalletProvisioningService>(),
            )..start(),
          ),
        ],
        child: BlocSelector<SettingsCubit, SettingsState, ThemeMode>(
          selector: (state) => state.themeMode,
          builder: (context, themeMode) {
            return MaterialApp(
              title: 'Rwizi',
              debugShowCheckedModeBanner: false,
              theme: RwTheme.light(),
              darkTheme: RwTheme.dark(),
              themeMode: themeMode,
              // The bottom of the stack, chosen by AuthBloc. Nothing pushes
              // or replaces it.
              home: const AppGate(),
              // builder wraps the Navigator itself, so the lock covers every
              // route, including flows pushed above the tabs.
              builder: (context, child) =>
                  AutoLock(child: LockCover(child: child!)),
            );
          },
        ),
      ),
    );
  }
}
