import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../app/settings_cubit.dart';
import '../../../core/navigation/app_tabs.dart';
import '../../../core/ui/status_pill.dart';
import '../../activity/activity.dart';
import '../../identity/bloc/identity_cubit.dart';
import '../../kyc/kyc_flow.dart';
import '../bloc/dashboard_cubit.dart';

/// The radius the designs use for tiles and quick-action squares.
const double _tileRadius = 18;

/// Home: the balance, quick actions, identity and card tiles, and the
/// newest transactions.
///
/// It lives in the Home tab, which the shell keeps alive, so the cubit is
/// created once and survives tab switches.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => DashboardCubit(
        wallets: context.read<WalletRepository>(),
        transactions: context.read<TransactionRepository>(),
      )..load(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<DashboardCubit, DashboardState>(
      listenWhen: (previous, current) =>
          current.refreshFailures > previous.refreshFailures,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Couldn’t refresh. You’re seeing the last update.'),
            ),
          );
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          // .adaptive: Material's spinner on Android, Cupertino's on iOS.
          child: RefreshIndicator.adaptive(
            onRefresh: () => context.read<DashboardCubit>().refresh(),
            child: BlocBuilder<DashboardCubit, DashboardState>(
              builder: (context, state) => switch (state.status) {
                DashboardStatus.loading => const _Skeleton(),
                DashboardStatus.failed => const _Failed(),
                DashboardStatus.loaded => _Loaded(
                  wallet: state.wallet!,
                  recent: state.recent,
                ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The scroll view every state uses. Always scrollable, so pull to refresh
/// works even when the content is shorter than the screen.
class _Page extends StatelessWidget {
  const _Page({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        RwSpace.screen,
        RwSpace.sm,
        RwSpace.screen,
        RwSpace.lg,
      ),
      children: children,
    );
  }
}

// ---------------------------------------------------------------------------
// Loaded

class _Loaded extends StatelessWidget {
  const _Loaded({required this.wallet, required this.recent});

  final Wallet wallet;
  final List<TransactionRow> recent;

  @override
  Widget build(BuildContext context) {
    final summary = <Widget>[
      _BalanceCard(wallet: wallet),
      const SizedBox(height: RwSpace.md),
      const _QuickActions(),
      const SizedBox(height: RwSpace.md),
      _StatusTiles(cardLast4: wallet.cardLast4),
    ];
    final activity = _RecentActivity(rows: recent);

    // From 600 dp (a tablet, or a phone in landscape) the money and the
    // activity sit side by side; below that, one column.
    final wide = RwWindowSize.of(context) != RwWindowSize.compact;

    return _Page(
      children: [
        _Header(wallet: wallet),
        const SizedBox(height: RwSpace.md),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: summary,
                ),
              ),
              const SizedBox(width: RwSpace.lg),
              Expanded(child: activity),
            ],
          )
        else ...[
          ...summary,
          const SizedBox(height: RwSpace.md),
          activity,
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  /// Without a [wallet] (the error page), only the greeting shows.
  const _Header({this.wallet});

  final Wallet? wallet;

  static String _greeting(DateTime now) => switch (now.hour) {
    < 12 => 'Good morning',
    < 18 => 'Good afternoon',
    _ => 'Good evening',
  };

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final wallet = this.wallet;

    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.accentTint,
              shape: BoxShape.circle,
            ),
            child: wallet == null
                ? Icon(Icons.person_outline, size: 22, color: tokens.accentInk)
                : Text(
                    wallet.initials,
                    textScaler: TextScaler.noScaling,
                    style: RwType.body.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.accentInk,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: RwSpace.sm),
        Expanded(
          // One heading, read as "Good morning, Tendai".
          child: MergeSemantics(
            child: Semantics(
              header: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _greeting(DateTime.now()),
                    style: RwType.label.copyWith(
                      fontWeight: FontWeight.w500,
                      color: tokens.inkMuted,
                    ),
                  ),
                  if (wallet != null)
                    Text(
                      wallet.holderFirstName,
                      style: RwType.title.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () => _notBuiltYet(context, 'Notifications'),
          style: IconButton.styleFrom(
            fixedSize: const Size.square(44),
            backgroundColor: tokens.surface,
            shape: CircleBorder(side: BorderSide(color: tokens.line)),
          ),
          icon: Icon(
            Icons.notifications_none_rounded,
            size: 20,
            color: tokens.ink,
          ),
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.wallet});

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    // select: this card rebuilds when hideBalance changes, not when the
    // theme mode does.
    final hidden = context.select(
      (SettingsCubit cubit) => cubit.state.hideBalance,
    );
    final usd = Formats.usd(wallet.balanceUsdCents);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: BorderRadius.circular(RwRadius.xxl),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            bottom: -18,
            child: ExcludeSemantics(
              child: CustomPaint(
                size: const Size(250, 150),
                painter: _RiverLinesPainter(
                  accent: tokens.accent,
                  line: tokens.onCard,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              RwSpace.screen,
              18,
              RwSpace.screen,
              18,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 24,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'GBP balance',
                      style: RwType.label.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.cardMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // Scales down rather than wrapping at large text sizes: a
                // balance split over two lines is harder to read.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: RwMotion.of(context, RwMotion.fast),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, if (current != null) current],
                    ),
                    child: Text(
                      hidden ? '£••••••' : Formats.gbp(wallet.balancePence),
                      key: ValueKey(hidden),
                      semanticsLabel: hidden ? 'Balance hidden' : null,
                      style: RwType.display.copyWith(color: tokens.onCard),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // When hidden, the balance above already says so to screen
                // readers, so this line stays quiet.
                ExcludeSemantics(
                  excluding: hidden,
                  child: Text(
                    hidden ? 'Balance hidden' : '≈ US$usd at today’s rate',
                    semanticsLabel: 'About US $usd at today’s rate',
                    style: RwType.label.tabular.copyWith(
                      fontWeight: FontWeight.w500,
                      color: tokens.cardMuted,
                    ),
                  ),
                ),
                const SizedBox(height: RwSpace.sm),
                _RateChip(rate: wallet.rate),
              ],
            ),
          ),
          // Centred on the "GBP balance" line, and 44 dp, so it's easy to hit.
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              tooltip: hidden ? 'Show balance' : 'Hide balance',
              onPressed: context.read<SettingsCubit>().toggleHideBalance,
              style: IconButton.styleFrom(fixedSize: const Size.square(44)),
              icon: Icon(
                hidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: tokens.cardMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RateChip extends StatelessWidget {
  const _RateChip({required this.rate});

  final String rate;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.onCard.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(RwRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: RwSpace.sm, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: tokens.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: RwSpace.xs),
            Flexible(
              child: Text(
                '£1 = \$$rate today',
                semanticsLabel: 'Today’s rate: 1 pound is $rate dollars',
                style: RwType.caption.tabular.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.onCard,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The river lines in the corner of the balance card. Decoration only.
class _RiverLinesPainter extends CustomPainter {
  const _RiverLinesPainter({required this.accent, required this.line});

  final Color accent;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Path river(double y) => Path()
      ..moveTo(0, h * y)
      ..cubicTo(w * 0.3, h * (y - 0.28), w * 0.6, h * (y + 0.22), w, h * (y - 0.12));

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawPath(
        river(0.55),
        paint
          ..color = accent.withValues(alpha: 0.6)
          ..strokeWidth = 3,
      )
      ..drawPath(
        river(0.72),
        paint
          ..color = line.withValues(alpha: 0.14)
          ..strokeWidth = 2,
      )
      ..drawPath(
        river(0.88),
        paint
          ..color = line.withValues(alpha: 0.1)
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_RiverLinesPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.line != line;
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  void _send(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    switch (context.read<IdentityCubit>().state) {
      case IdentityStatus.notStarted || IdentityStatus.rejected:
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Verify your identity before sending money.'),
            action: SnackBarAction(
              label: 'Verify',
              onPressed: () => _startVerification(context),
            ),
          ),
        );
      case IdentityStatus.inReview:
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'We’re still checking your identity. You can send once it’s verified.',
            ),
          ),
        );
      case IdentityStatus.verified:
        _notBuiltYet(context, 'Send money');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _QuickAction(
            icon: Icons.north_east_rounded,
            label: 'Send',
            filled: true,
            onTap: () => _send(context),
          ),
        ),
        const SizedBox(width: RwSpace.xs),
        Expanded(
          child: _QuickAction(
            icon: Icons.add_rounded,
            label: 'Add money',
            onTap: () => _notBuiltYet(context, 'Add money'),
          ),
        ),
        const SizedBox(width: RwSpace.xs),
        Expanded(
          child: _QuickAction(
            icon: Icons.school_outlined,
            label: 'School fees',
            onTap: () => _notBuiltYet(context, 'School fees'),
          ),
        ),
        const SizedBox(width: RwSpace.xs),
        Expanded(
          child: _QuickAction(
            icon: Icons.trending_up_rounded,
            label: 'Rate alert',
            onTap: () => _notBuiltYet(context, 'Rate alerts'),
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// The main action: a solid teal square.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RwRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: RwSpace.xxs),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: filled ? tokens.primary : tokens.surface,
                  borderRadius: BorderRadius.circular(_tileRadius),
                  border: filled ? null : Border.all(color: tokens.line),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: filled ? tokens.onPrimary : tokens.primary,
                ),
              ),
              const SizedBox(height: RwSpace.xs),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: RwType.caption.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusTiles extends StatelessWidget {
  const _StatusTiles({required this.cardLast4});

  final String cardLast4;

  @override
  Widget build(BuildContext context) {
    // IntrinsicHeight + stretch: both tiles take the taller one's height
    // when a label wraps at large text sizes.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(child: _IdentityTile()),
          const SizedBox(width: 10),
          Expanded(child: _CardTile(last4: cardLast4)),
        ],
      ),
    );
  }
}

class _IdentityTile extends StatelessWidget {
  const _IdentityTile();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final status = context.select((IdentityCubit cubit) => cubit.state);

    final (label, detail, tone) = switch (status) {
      IdentityStatus.notStarted => (
        'Not started',
        'Needed before sending',
        RwTone.attention,
      ),
      IdentityStatus.inReview => (
        'In review',
        'Usually under an hour',
        RwTone.processing,
      ),
      IdentityStatus.verified => (
        'Verified',
        'ID and liveness done',
        RwTone.success,
      ),
      IdentityStatus.rejected => (
        'Not accepted',
        'Tap to try again',
        RwTone.failed,
      ),
    };
    final VoidCallback? onTap = switch (status) {
      IdentityStatus.notStarted ||
      IdentityStatus.rejected => () => _startVerification(context),
      IdentityStatus.verified => () => AppTabs.go(context, AppTab.profile),
      IdentityStatus.inReview => null,
    };

    return _Tile(
      onTap: onTap,
      semanticsLabel: 'Identity, $label. $detail',
      leading: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: tokens.primaryTint,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.verified_user_outlined,
          size: 16,
          color: tokens.primary,
        ),
      ),
      pill: StatusPill(label: label, tone: tone),
      title: 'Identity',
      detail: detail,
    );
  }
}

class _CardTile extends StatelessWidget {
  const _CardTile({required this.last4});

  final String last4;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    // The card's phone-wallet status arrives with flow B (CardCubit). Until
    // then the card isn't in any wallet, which is what this shows.
    return _Tile(
      onTap: () => AppTabs.go(context, AppTab.card),
      semanticsLabel: 'Rwizi debit card ending $last4. Not in your phone wallet',
      leading: Container(
        width: 36,
        height: 24,
        decoration: BoxDecoration(
          color: tokens.card,
          borderRadius: BorderRadius.circular(5),
        ),
        alignment: Alignment.bottomLeft,
        padding: const EdgeInsets.only(left: 5, bottom: 5),
        child: Container(
          width: 14,
          height: 3,
          decoration: BoxDecoration(
            color: tokens.accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
      pill: const StatusPill(label: 'Not in wallet', tone: RwTone.neutral),
      title: 'Rwizi card',
      detail: 'Debit •• $last4',
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.leading,
    required this.pill,
    required this.title,
    required this.detail,
    required this.semanticsLabel,
    this.onTap,
  });

  final Widget leading;
  final Widget pill;
  final String title;
  final String detail;
  final String semanticsLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final content = Padding(
      padding: const EdgeInsets.all(RwSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              leading,
              const SizedBox(width: 6),
              Expanded(
                child: Align(alignment: Alignment.centerRight, child: pill),
              ),
            ],
          ),
          const SizedBox(height: RwSpace.xs),
          Text(
            title,
            style: RwType.body.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: RwType.caption.tabular.copyWith(color: tokens.inkMuted),
          ),
        ],
      ),
    );

    return Semantics(
      container: true,
      button: onTap != null,
      label: semanticsLabel,
      child: Material(
        color: tokens.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_tileRadius),
          side: BorderSide(color: tokens.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: ExcludeSemantics(child: content),
        ),
      ),
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.rows});

  final List<TransactionRow> rows;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Recent activity',
                  style: RwType.title.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            TextButton(
              onPressed: () => AppTabs.go(context, AppTab.activity),
              child: const Text('See all', semanticsLabel: 'See all activity'),
            ),
          ],
        ),
        const SizedBox(height: RwSpace.xxs),
        // A Material, not a DecoratedBox: the rows' ripples are painted on
        // the nearest Material, and a coloured box would hide them.
        Material(
          color: tokens.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RwRadius.xl),
            side: BorderSide(color: tokens.line),
          ),
          child: rows.isEmpty
              ? const _NoActivity()
              : Column(
                  children: [
                    for (var i = 0; i < rows.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 14,
                          endIndent: 14,
                          color: tokens.line,
                        ),
                      TransactionTile(
                        row: rows[i],
                        // Inside the tap area, so the ripple fills the row.
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        onTap: () => Navigator.of(
                          context,
                        ).push(TransactionDetailPage.route(rows[i].id)),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _NoActivity extends StatelessWidget {
  const _NoActivity();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: RwSpace.screen,
      ),
      child: Column(
        children: [
          Text(
            'No activity yet',
            style: RwType.body.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: RwSpace.xxs),
          Text(
            'Money you send or add shows up here.',
            textAlign: TextAlign.center,
            style: RwType.caption.copyWith(color: tokens.inkMuted),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loading and failed

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    // Bars on the page use `skeleton`; bars inside white cards use
    // `skeletonBase`; bars on the dark balance block are a shade deeper.
    final onBlock = Color.alphaBlend(
      tokens.ink.withValues(alpha: 0.06),
      tokens.skeleton,
    );

    Widget bar(double width, double height, {Color? color, double? radius}) =>
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color ?? tokens.skeleton,
            borderRadius: BorderRadius.circular(radius ?? height / 2),
          ),
        );

    BoxDecoration card(double radius) => BoxDecoration(
      color: tokens.surface,
      border: Border.all(color: tokens.line),
      borderRadius: BorderRadius.circular(radius),
    );

    Widget tile(double leadWidth, double leadHeight) => Container(
      height: 100,
      padding: const EdgeInsets.all(RwSpace.sm),
      decoration: card(_tileRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              bar(leadWidth, leadHeight, color: tokens.skeletonBase, radius: 6),
              bar(64, 20, color: tokens.skeletonBase),
            ],
          ),
          bar(84, 12, color: tokens.skeletonBase),
        ],
      ),
    );

    Widget row() => SizedBox(
      height: 63,
      child: Row(
        children: [
          bar(40, 40, color: tokens.skeletonBase),
          const SizedBox(width: RwSpace.sm),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(140, 12, color: tokens.skeletonBase),
                const SizedBox(height: RwSpace.xs),
                bar(96, 10, color: tokens.skeletonBase),
              ],
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              bar(64, 12, color: tokens.skeletonBase),
              const SizedBox(height: RwSpace.xs),
              bar(56, 18, color: tokens.skeletonBase),
            ],
          ),
        ],
      ),
    );

    return _Page(
      children: [
        // One announcement for the whole skeleton; the bars themselves are
        // hidden from screen readers.
        Semantics(
          container: true,
          liveRegion: true,
          label: 'Loading your dashboard',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    bar(44, 44),
                    const SizedBox(width: RwSpace.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(72, 10),
                        const SizedBox(height: RwSpace.xs),
                        bar(104, 16),
                      ],
                    ),
                    const Spacer(),
                    bar(44, 44),
                  ],
                ),
                const SizedBox(height: RwSpace.md),
                Container(
                  height: 176,
                  padding: const EdgeInsets.all(RwSpace.screen),
                  decoration: BoxDecoration(
                    color: tokens.skeleton,
                    borderRadius: BorderRadius.circular(RwRadius.xxl),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      bar(92, 12, color: onBlock),
                      bar(196, 38, color: onBlock, radius: 10),
                      bar(150, 12, color: onBlock),
                      bar(140, 26, color: onBlock),
                    ],
                  ),
                ),
                const SizedBox(height: RwSpace.md),
                Row(
                  children: [
                    for (final width in const [44.0, 56.0, 56.0, 52.0])
                      Expanded(
                        child: Column(
                          children: [
                            bar(52, 52, radius: _tileRadius),
                            const SizedBox(height: 10),
                            bar(width, 10),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: RwSpace.md),
                Row(
                  children: [
                    Expanded(child: tile(28, 28)),
                    const SizedBox(width: 10),
                    Expanded(child: tile(36, 24)),
                  ],
                ),
                const SizedBox(height: RwSpace.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [bar(130, 16), bar(48, 12)],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: card(RwRadius.xl),
                  child: Column(
                    children: [
                      row(),
                      Divider(height: 1, color: tokens.line),
                      row(),
                      Divider(height: 1, color: tokens.line),
                      row(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return _Page(
      children: [
        const _Header(),
        const SizedBox(height: 64),
        Container(
          padding: const EdgeInsets.fromLTRB(
            RwSpace.screen,
            28,
            RwSpace.screen,
            RwSpace.lg,
          ),
          decoration: BoxDecoration(
            color: tokens.surface,
            border: Border.all(color: tokens.line),
            borderRadius: BorderRadius.circular(RwRadius.xxl),
          ),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: tokens.failedTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cloud_off_outlined,
                  size: 28,
                  color: tokens.failedInk,
                ),
              ),
              const SizedBox(height: RwSpace.md),
              // liveRegion: a screen reader announces the failure as soon
              // as it replaces the skeleton.
              Semantics(
                liveRegion: true,
                header: true,
                child: Text(
                  'We couldn’t load your dashboard',
                  textAlign: TextAlign.center,
                  style: RwType.title.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(height: RwSpace.xs),
              Text(
                'Check your connection and try again. Your money is safe, and '
                'nothing in your account has changed.',
                textAlign: TextAlign.center,
                style: RwType.body.copyWith(color: tokens.inkMuted),
              ),
              const SizedBox(height: RwSpace.screen),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => context.read<DashboardCubit>().load(),
                  child: const Text('Try again'),
                ),
              ),
              const SizedBox(height: RwSpace.sm),
              Text(
                'Pulling down to refresh works too.',
                textAlign: TextAlign.center,
                style: RwType.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Shared

/// Opens the identity check over the tabs. IdentityCubit hears the new
/// status from KycRepository, so Home updates without being told.
void _startVerification(BuildContext context) {
  unawaited(
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(KycFlow.route(entry: KycEntry.home)),
  );
}

/// For buttons whose screens come in later steps.
void _notBuiltYet(BuildContext context, String feature) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$feature isn’t built yet.')));
}
