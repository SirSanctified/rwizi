import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../activity/activity.dart';
import '../bloc/send_cubit.dart';
import '../recipient_text.dart';
import '../send_flow.dart';
import 'send_review_page.dart';
import 'widgets/rate_lock_chip.dart';

/// How much: pounds in, dollars out, with the rate, fee and lock.
class SendAmountPage extends StatefulWidget {
  const SendAmountPage({super.key});

  @override
  State<SendAmountPage> createState() => _SendAmountPageState();
}

class _SendAmountPageState extends State<SendAmountPage> {
  late final TextEditingController _amount;

  @override
  void initState() {
    super.initState();
    // Starts from the cubit, so coming back from review keeps the amount.
    _amount = TextEditingController(
      text: context.read<SendCubit>().state.amountText,
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _review() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SendReviewPage()));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SendCubit>().state;
    final recipient = state.recipient;

    return Scaffold(
      appBar: AppBar(
        // The first screen of the flow: back closes the whole flow.
        leading: BackButton(onPressed: () => leaveSendFlow(context)),
        title: Text(
          'Send to ${recipient.shortName}',
          style: RwType.title.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: switch (state.load) {
          SendLoad.loading => const Center(
            child: CircularProgressIndicator.adaptive(),
          ),
          SendLoad.failed => _LoadFailed(
            onRetry: () => context.read<SendCubit>().load(),
          ),
          SendLoad.ready => Column(
            children: [
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        RwSpace.screen,
                        RwSpace.xs,
                        RwSpace.screen,
                        RwSpace.md,
                      ),
                      children: [
                        _RecipientCard(
                          recipient: recipient,
                          onChange: () => leaveSendFlow(
                            context,
                            const SendExitRecipients(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _AmountCard(controller: _amount, state: state),
                        const SizedBox(height: 14),
                        _QuoteCard(state: state),
                        const SizedBox(height: RwSpace.sm),
                        const _FixedNote(),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  RwSpace.screen,
                  RwSpace.xs,
                  RwSpace.screen,
                  RwSpace.md,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: state.canReview ? _review : null,
                      child: const Text('Review transfer'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}

class _RecipientCard extends StatelessWidget {
  const _RecipientCard({required this.recipient, required this.onChange});

  final Recipient recipient;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border.all(color: tokens.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          TransactionAvatar(
            avatar: recipient.avatarKind,
            palette: recipient.palette,
            initials: recipient.initials,
          ),
          const SizedBox(width: RwSpace.sm),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipient.displayName,
                    style: RwType.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    recipient.accountLine,
                    style: RwType.caption.copyWith(color: tokens.inkMuted),
                  ),
                ],
              ),
            ),
          ),
          TextButton(
            onPressed: onChange,
            child: const Text(
              'Change',
              semanticsLabel: 'Change recipient',
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({required this.controller, required this.state});

  final TextEditingController controller;
  final SendState state;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final quote = state.quote!;
    final wallet = state.wallet!;
    final send = state.sendPence ?? 0;
    final big = RwType.display.copyWith(fontSize: 38, letterSpacing: -1);
    final muted = RwType.caption.tabular.copyWith(
      fontWeight: FontWeight.w600,
      color: tokens.inkMuted,
    );

    final problem = switch (state.check) {
      AmountTooSmall() =>
        'The smallest transfer is ${Formats.gbp(SendLimits.minPence)}.',
      AmountTooLarge() =>
        'The largest single transfer is ${Formats.gbp(SendLimits.maxPence)}.',
      AmountOverBalance(:final maxSendPence) =>
        'That’s more than your balance. With the fee, you can send up to '
            '${Formats.gbp(maxSendPence)}.',
      AmountEmpty() || AmountOk() => null,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border.all(color: tokens.line),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Label('You send'),
          const SizedBox(height: 6),
          Row(
            children: [
              ExcludeSemantics(child: Text('£', style: big)),
              Expanded(
                child: TextField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [_AmountFormatter()],
                  onChanged: context.read<SendCubit>().amountChanged,
                  style: big,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: '0.00',
                    hintStyle: big.copyWith(
                      color: tokens.inkMuted.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: RwSpace.xs),
              const _CurrencyChip(code: 'GBP', flag: 'GB'),
            ],
          ),
          const SizedBox(height: 6),
          Text('Balance ${Formats.gbp(wallet.balancePence)}', style: muted),
          if (problem != null) ...[
            const SizedBox(height: RwSpace.xxs),
            Semantics(
              liveRegion: true,
              child: Text(
                problem,
                style: RwType.label.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.failedInk,
                ),
              ),
            ),
          ],
          const _Swap(),
          _Label('${state.recipient.shortName} gets'),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Formats.usd(quote.receiveCentsFor(send)),
                    style: big.copyWith(color: tokens.primary),
                  ),
                ),
              ),
              const SizedBox(width: RwSpace.xs),
              const _CurrencyChip(code: 'USD', flag: 'ZW'),
            ],
          ),
          const SizedBox(height: 6),
          Text(state.recipient.arrivalNote, style: muted),
        ],
      ),
    );
  }
}

/// Allows up to seven digits and two decimal places, nothing else. Some
/// keyboards type a comma for the decimal point, so commas become points.
class _AmountFormatter extends TextInputFormatter {
  static final _shape = RegExp(r'^\d{0,7}(\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(',', '.');
    if (!_shape.hasMatch(text)) return oldValue;
    return newValue.copyWith(text: text);
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: RwType.label.copyWith(
        fontWeight: FontWeight.w700,
        color: RwTokens.of(context).inkMuted,
      ),
    );
  }
}

class _CurrencyChip extends StatelessWidget {
  const _CurrencyChip({required this.code, required this.flag});

  final String code;

  /// The country's two letters, in the small circle.
  final String flag;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Container(
      height: 40,
      padding: const EdgeInsets.fromLTRB(6, 0, 12, 0),
      decoration: BoxDecoration(
        color: tokens.sandTint,
        borderRadius: BorderRadius.circular(RwRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tokens.surface,
                shape: BoxShape.circle,
              ),
              child: Text(
                flag,
                textScaler: TextScaler.noScaling,
                style: RwType.caption.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(code, style: RwType.label.copyWith(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

/// The line with the arrow between "You send" and "… gets". Decoration.
class _Swap extends StatelessWidget {
  const _Swap();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: 54,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Divider(height: 1, color: tokens.line),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tokens.primaryTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_downward_rounded,
                size: 18,
                color: tokens.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.state});

  final SendState state;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final quote = state.quote!;
    final send = state.sendPence;
    final label = RwType.label.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: tokens.inkMuted,
    );
    final value = RwType.label.tabular.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w800,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: tokens.sandTint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text('Exchange rate', style: label)),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('£1 = \$${quote.rate}', style: value),
                    const SizedBox(height: RwSpace.xs),
                    RateLockChip(
                      lockedUntil: quote.lockedUntil,
                      refreshing: state.refreshingQuote,
                      onRefresh: () => context.read<SendCubit>().refreshQuote(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: RwSpace.sm),
          MergeSemantics(
            child: Row(
              children: [
                Expanded(child: Text('Transfer fee', style: label)),
                Text(Formats.gbp(quote.feePence), style: value),
              ],
            ),
          ),
          const SizedBox(height: RwSpace.sm),
          Divider(height: 1, color: tokens.switchOff),
          const SizedBox(height: RwSpace.sm),
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    'You pay',
                    style: RwType.body.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  send == null ? '—' : Formats.gbp(quote.totalFor(send)),
                  style: RwType.title.tabular.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FixedNote extends StatelessWidget {
  const _FixedNote();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(Icons.verified_user_outlined, size: 16, color: tokens.primary),
        ),
        const SizedBox(width: RwSpace.xs),
        Expanded(
          child: Text(
            'The rate and fee are fixed once you approve. You see the full '
            'cost before you pay.',
            style: RwType.caption.copyWith(
              fontWeight: FontWeight.w500,
              color: tokens.inkMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(RwSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 36, color: tokens.failedInk),
            const SizedBox(height: RwSpace.sm),
            Semantics(
              liveRegion: true,
              child: Text(
                'We couldn’t get today’s rate',
                textAlign: TextAlign.center,
                style: RwType.title.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Nothing has been sent. Check your connection and try again.',
              textAlign: TextAlign.center,
              style: RwType.body.copyWith(color: tokens.inkMuted),
            ),
            const SizedBox(height: RwSpace.md),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
