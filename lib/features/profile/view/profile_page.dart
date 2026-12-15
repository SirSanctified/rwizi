import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../app/settings_cubit.dart';
import '../../../core/settings/auto_lock_delay.dart';
import '../../../core/ui/snack.dart';
import '../../../services/biometric_service.dart';
import '../../../services/platform_info.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/view/confirm_pin.dart';
import '../../gallery/view/foundations_page.dart';
import '../../identity/bloc/identity_cubit.dart';
import '../../kyc/kyc_flow.dart';
import '../bloc/profile_cubit.dart';
import 'auto_lock_sheet.dart';
import 'change_pin_page.dart';

/// Who's signed in, and the app's settings: appearance, security, about.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ProfileCubit(
        profiles: context.read<ProfileRepository>(),
        biometrics: context.read<BiometricService>(),
        platform: context.read<PlatformInfo>(),
      )..start(),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatefulWidget {
  const _ProfileView();

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  late final AppLifecycleListener _lifecycle;

  /// A PIN or biometric prompt is open, so the security rows wait.
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Back from the phone's settings, Face ID may now be set up.
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<ProfileCubit>().checkDevice(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _guard(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The current PIN first, then the new one twice.
  Future<void> _changePin() => _guard(() async {
    final pin = await confirmPin(
      context,
      title: 'Enter your current PIN',
      message: 'Then choose a new one.',
    );
    if (!mounted) return;
    switch (pin) {
      case RwPinAccepted():
        final changed = await Navigator.of(
          context,
          rootNavigator: true,
        ).push(ChangePinPage.route());
        if (mounted && changed == true) showSnack(context, 'PIN changed.');
      case RwPinTooManyTries():
        showSnack(context, 'Too many wrong PINs. Your PIN wasn’t changed.');
      case null:
        break;
    }
  });

  /// Turning it on needs the PIN and then the biometric itself: the PIN
  /// proves it's the account holder, the prompt proves it works. Turning it
  /// off needs neither.
  Future<void> _setBiometric(bool on, BiometricKind kind) => _guard(() async {
    final settings = context.read<SettingsCubit>();
    if (!on) {
      await settings.setBiometricUnlock(false);
      return;
    }

    final pin = await confirmPin(
      context,
      title: 'Enter your PIN',
      message: 'To turn on ${kind.label} for Rwizi.',
    );
    if (!mounted) return;
    switch (pin) {
      case RwPinAccepted():
        break;
      case RwPinTooManyTries():
        showSnack(context, 'Too many wrong PINs. ${kind.label} wasn’t turned on.');
        return;
      case null:
        return;
    }

    final passed = await context.read<BiometricService>().authenticate(
      'Turn on ${kind.label} for Rwizi',
    );
    if (!mounted) return;
    if (passed) {
      await settings.setBiometricUnlock(true);
    } else {
      showSnack(context, '${kind.label} wasn’t turned on.');
    }
  });

  Future<void> _pickAutoLock(AutoLockDelay current) async {
    final picked = await showAutoLockSheet(context, current: current);
    if (picked != null && mounted) {
      await context.read<SettingsCubit>().setAutoLock(picked);
    }
  }

  Future<void> _signOut() async {
    final sure = await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: const Text('Sign out of this phone?'),
        content: const Text(
          'Your PIN is removed from this phone. To use Rwizi here again, '
          'you’ll sign in with your phone number and a code.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: RwTokens.of(context).failedInk,
            ),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    // Face ID belongs to this person's sign-in, not to the phone.
    await context.read<SettingsCubit>().setBiometricUnlock(false);
    if (mounted) context.read<AuthBloc>().add(const SignOutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final settings = context.watch<SettingsCubit>().state;
    final profile = context.watch<ProfileCubit>().state;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                RwSpace.screen,
                RwSpace.sm,
                RwSpace.screen,
                RwSpace.xl,
              ),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Profile',
                    style: RwType.headline.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const SizedBox(height: RwSpace.sm),
                _PersonCard(state: profile),
                const SizedBox(height: RwSpace.lg),
                RwSection(
                  title: 'Appearance',
                  child: RwRowGroup(
                    children: [
                      _ThemeRow(selected: settings.themeMode),
                      RwSwitchRow(
                        label: 'Hide balance on Home',
                        value: settings.hideBalance,
                        onChanged: (_) =>
                            context.read<SettingsCubit>().toggleHideBalance(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: RwSpace.lg),
                RwSection(
                  title: 'Security',
                  child: RwRowGroup(
                    children: [
                      RwLinkRow(
                        label: 'Change PIN',
                        onTap: _busy ? null : _changePin,
                      ),
                      _BiometricRow(
                        state: profile,
                        enabled: settings.biometricUnlock,
                        busy: _busy,
                        onChanged: _setBiometric,
                      ),
                      RwLinkRow(
                        label: 'Auto-lock',
                        value: settings.autoLock.label,
                        onTap: () => _pickAutoLock(settings.autoLock),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: RwSpace.lg),
                RwSection(
                  title: 'About',
                  child: RwRowGroup(
                    children: [
                      RwLinkRow(
                        label: 'Running on',
                        value: profile.device?.runningOn ?? 'Checking…',
                      ),
                      RwLinkRow(
                        label: 'Licences',
                        value: switch (profile.device?.appVersion) {
                          final version? => 'Rwizi $version',
                          null => 'Rwizi',
                        },
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: 'Rwizi',
                          applicationVersion: profile.device?.appVersion,
                          applicationLegalese:
                              'A practice app. No real money moves.',
                        ),
                      ),
                      RwLinkRow(
                        label: 'Component gallery',
                        value: 'rw_ui',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const FoundationsPage(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: RwSpace.lg),
                Center(
                  child: TextButton.icon(
                    onPressed: _signOut,
                    style: TextButton.styleFrom(
                      foregroundColor: tokens.failedInk,
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign out of this phone'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The avatar, name, phone and identity status, with a way into KYC when
/// it's needed.
class _PersonCard extends StatelessWidget {
  const _PersonCard({required this.state});

  final ProfileState state;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final identity = context.watch<IdentityCubit>().state;
    final needsKyc =
        identity == IdentityStatus.notStarted ||
        identity == IdentityStatus.rejected;

    final Widget person = switch ((state.load, state.profile)) {
      (_, final profile?) => _PersonRow(profile: profile, identity: identity),
      (ProfileLoad.failed, null) => Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                'We couldn’t load your details.',
                style: RwType.body.copyWith(color: tokens.inkMuted),
              ),
            ),
          ),
          TextButton(
            onPressed: () => context.read<ProfileCubit>().loadProfile(),
            child: const Text('Try again'),
          ),
        ],
      ),
      (_, null) => Semantics(
        label: 'Loading your details',
        child: const Row(
          children: [
            RwSkeleton.bar(width: 56, height: 56),
            SizedBox(width: RwSpace.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RwSkeleton.bar(width: 130, height: 14),
                SizedBox(height: RwSpace.xs),
                RwSkeleton.bar(width: 110, height: 10),
              ],
            ),
          ],
        ),
      ),
    };

    return RwPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          person,
          if (needsKyc) ...[
            const SizedBox(height: RwSpace.xs),
            Divider(height: 1, color: tokens.line),
            RwLinkRow(
              label: identity == IdentityStatus.rejected
                  ? 'Try the identity check again'
                  : 'Verify your identity',
              subtitle: 'You need it to send money.',
              onTap: () => unawaited(
                Navigator.of(
                  context,
                  rootNavigator: true,
                ).push(KycFlow.route(entry: KycEntry.home)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.profile, required this.identity});

  final Profile profile;
  final IdentityStatus identity;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.accentTint,
              shape: BoxShape.circle,
            ),
            child: Text(
              profile.initials,
              style: RwType.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: tokens.accentInk,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.fullName,
                  style: RwType.title.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  profile.phoneDisplay,
                  style: RwType.label.copyWith(
                    fontWeight: FontWeight.w500,
                    color: tokens.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: RwSpace.xs),
        _IdentityChip(status: identity),
      ],
    );
  }
}

class _IdentityChip extends StatelessWidget {
  const _IdentityChip({required this.status});

  final IdentityStatus status;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String label, RwTone tone) = switch (status) {
      IdentityStatus.verified => (
        Icons.verified_user_outlined,
        'ID verified',
        RwTone.success,
      ),
      IdentityStatus.inReview => (
        Icons.hourglass_top_rounded,
        'In review',
        RwTone.processing,
      ),
      IdentityStatus.notStarted => (
        Icons.shield_outlined,
        'Not verified',
        RwTone.attention,
      ),
      IdentityStatus.rejected => (
        Icons.gpp_maybe_outlined,
        'Check failed',
        RwTone.failed,
      ),
    };
    final colors = RwTokens.of(context).tone(tone);

    return Semantics(
      label: 'Identity: $label',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.tint,
          borderRadius: BorderRadius.circular(RwRadius.pill),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: colors.onTint),
              const SizedBox(width: 5),
              Text(
                label,
                style: RwType.caption.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.onTint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Theme" and System, Light, Dark.
class _ThemeRow extends StatelessWidget {
  const _ThemeRow({required this.selected});

  final ThemeMode selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(
              'Theme',
              style: RwType.body.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 10),
          RwSegmentedControl<ThemeMode>(
            semanticLabel: 'Theme',
            segments: const [
              RwSegment(
                value: ThemeMode.system,
                label: 'System',
                icon: Icons.desktop_windows_outlined,
              ),
              RwSegment(
                value: ThemeMode.light,
                label: 'Light',
                icon: Icons.light_mode_outlined,
              ),
              RwSegment(
                value: ThemeMode.dark,
                label: 'Dark',
                icon: Icons.dark_mode_outlined,
              ),
            ],
            selected: selected,
            onChanged: context.read<SettingsCubit>().setThemeMode,
          ),
        ],
      ),
    );
  }
}

/// "Unlock with Face ID" (or fingerprint). Off and explained when the
/// phone has none set up.
class _BiometricRow extends StatelessWidget {
  const _BiometricRow({
    required this.state,
    required this.enabled,
    required this.busy,
    required this.onChanged,
  });

  final ProfileState state;
  final bool enabled;
  final bool busy;
  final void Function(bool on, BiometricKind kind) onChanged;

  @override
  Widget build(BuildContext context) {
    final apple = defaultTargetPlatform == TargetPlatform.iOS;
    final kind = state.biometric;

    if (kind == null) {
      return RwSwitchRow(
        label: apple ? 'Unlock with Face ID' : 'Unlock with fingerprint',
        value: false,
        onChanged: null,
        subtitle: !state.deviceChecked
            ? null
            : apple
            ? 'Set up Face ID or Touch ID in Settings first.'
            : 'Add a fingerprint in your phone’s settings first.',
      );
    }
    return RwSwitchRow(
      label: 'Unlock with ${kind.label}',
      subtitle: 'Sending money always needs your PIN.',
      value: enabled,
      onChanged: busy ? null : (on) => onChanged(on, kind),
    );
  }
}
