import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../core/navigation/app_tabs.dart';
import '../../activity/activity.dart';
import '../../identity/bloc/identity_cubit.dart';
import '../../kyc/kyc_flow.dart';
import '../bloc/recipients_cubit.dart';
import '../recipient_text.dart';
import '../send_flow.dart';

/// The Send tab: find someone, then the flow takes over full-screen.
class SendPage extends StatelessWidget {
  const SendPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          RecipientsCubit(context.read<RecipientRepository>())..load(),
      child: const _SendView(),
    );
  }
}

class _SendView extends StatefulWidget {
  const _SendView();

  @override
  State<_SendView> createState() => _SendViewState();
}

class _SendViewState extends State<_SendView> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  late final _RecipientSearch _search;

  @override
  void initState() {
    super.initState();
    _search = _RecipientSearch(context.read<RecipientRepository>());
  }

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    _query.dispose();
    super.dispose();
  }

  /// Opens the flow for [recipient], if identity allows, and follows the
  /// person wherever they left it.
  Future<void> _start(Recipient recipient) async {
    final identity = context.read<IdentityCubit>().state;
    if (identity != IdentityStatus.verified) {
      _say(
        context,
        identity == IdentityStatus.inReview
            ? 'You can send once your identity is verified.'
            : 'Verify your identity first, then you can send.',
      );
      return;
    }

    final exit = await Navigator.of(
      context,
      rootNavigator: true,
    ).push(SendFlow.route(recipient));
    if (!mounted) return;

    switch (exit) {
      case SendExitHome():
        AppTabs.go(context, AppTab.home);
      case SendExitTrack(:final transferId):
        unawaited(
          Navigator.of(context).push(TransactionDetailPage.route(transferId)),
        );
      case SendExitRecipients():
        _focus.requestFocus();
      case null:
        break;
    }
  }

  void _addNew([String name = '']) {
    _say(context, 'Adding recipients isn\t built yet.');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);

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
                RwSpace.lg,
              ),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Send money',
                    style: RwType.headline.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const SizedBox(height: RwSpace.xxs),
                Text(
                  'Who are you sending to?',
                  style: RwType.body.copyWith(color: tokens.inkMuted),
                ),
                const SizedBox(height: RwSpace.md),
                const _IdentityGate(),
                _SearchField(
                  controller: _query,
                  focusNode: _focus,
                  search: _search,
                  onSelected: (recipient) {
                    _query.clear();
                    _focus.unfocus();
                    unawaited(_start(recipient));
                  },
                  onAddNew: _addNew,
                ),
                // Autocomplete hides its list when nothing matches, so the
                // no-match message lives on the page instead.
                ValueListenableBuilder<String?>(
                  valueListenable: _search.noMatchFor,
                  builder: (context, query, _) => query == null
                      ? const SizedBox.shrink()
                      : _NoMatch(query: query, onAdd: () => _addNew(query)),
                ),
                const SizedBox(height: RwSpace.screen),
                Semantics(
                  header: true,
                  child: Text(
                    'RECENT',
                    semanticsLabel: 'Recent',
                    style: RwType.label.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: tokens.inkMuted,
                    ),
                  ),
                ),
                const SizedBox(height: RwSpace.xxs),
                BlocBuilder<RecipientsCubit, RecipientsState>(
                  builder: (context, state) => switch (state.status) {
                    RecipientsStatus.loading => const _RecentSkeleton(),
                    RecipientsStatus.failed => _RecentFailed(
                      onRetry: () => context.read<RecipientsCubit>().load(),
                    ),
                    RecipientsStatus.loaded when state.recent.isEmpty =>
                      const _NoRecipients(),
                    RecipientsStatus.loaded => Column(
                      children: [
                        for (final recipient in state.recent)
                          _RecipientRow(
                            recipient: recipient,
                            onTap: () => _start(recipient),
                          ),
                      ],
                    ),
                  },
                ),
                const SizedBox(height: RwSpace.md),
                OutlinedButton.icon(
                  onPressed: _addNew,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add a new recipient'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Search

/// Debounced search for Autocomplete.
///
/// Not a bloc: RawAutocomplete already keeps only the newest answer (each
/// call is numbered, and late answers are dropped). All this adds is the
/// pause, so typing "tat" asks once, and [noMatchFor] for the page.
class _RecipientSearch {
  _RecipientSearch(this._recipients);

  final RecipientRepository _recipients;

  /// The query that found nobody, or null.
  final ValueNotifier<String?> noMatchFor = ValueNotifier<String?>(null);

  int _call = 0;

  Future<Iterable<Recipient>> run(String text) async {
    final query = text.trim();
    final call = ++_call;
    noMatchFor.value = null;
    if (query.isEmpty) return const [];

    await Future<void>.delayed(const Duration(milliseconds: 250));
    // A newer keystroke arrived while waiting: don't ask for this one.
    if (call != _call) return const [];

    try {
      final found = await _recipients.search(query);
      if (call == _call && found.isEmpty) noMatchFor.value = query;
      return found;
    } on Exception {
      // Offline: no suggestions. The recent list still works.
      return const [];
    }
  }

  void dispose() => noMatchFor.dispose();
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.search,
    required this.onSelected,
    required this.onAddNew,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final _RecipientSearch search;
  final ValueChanged<Recipient> onSelected;
  final ValueChanged<String> onAddNew;

  @override
  Widget build(BuildContext context) {
    // The suggestions should be as wide as the field.
    return LayoutBuilder(
      builder: (context, constraints) => RawAutocomplete<Recipient>(
        textEditingController: controller,
        focusNode: focusNode,
        displayStringForOption: (recipient) => recipient.displayName,
        optionsBuilder: (value) => search.run(value.text),
        onSelected: onSelected,
        fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => TextField(
                controller: controller,
                focusNode: focusNode,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => onSubmitted(),
                decoration: InputDecoration(
                  hintText: 'Search names',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: controller.clear,
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                ),
              ),
            ),
        optionsViewBuilder: (context, select, options) => _Matches(
          query: controller.text.trim(),
          options: options.toList(),
          width: constraints.maxWidth,
          onSelected: select,
          onAddNew: () => onAddNew(controller.text.trim()),
        ),
      ),
    );
  }
}

/// The suggestions card under the field.
class _Matches extends StatelessWidget {
  const _Matches({
    required this.query,
    required this.options,
    required this.width,
    required this.onSelected,
    required this.onAddNew,
  });

  final String query;
  final List<Recipient> options;
  final double width;
  final ValueChanged<Recipient> onSelected;
  final VoidCallback onAddNew;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    // Which row the arrow keys are on, for keyboards and switch access.
    final highlighted = AutocompleteHighlightedOption.of(context);
    final count = options.length;

    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Material(
          color: tokens.surface,
          elevation: 8,
          shadowColor: tokens.ink.withValues(alpha: 0.4),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: tokens.line),
          ),
          child: SizedBox(
            width: width,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(6),
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                      child: Text(
                        '$count ${count == 1 ? 'match' : 'matches'} for “$query”',
                        style: RwType.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tokens.inkMuted,
                        ),
                      ),
                    ),
                  ),
                  for (var i = 0; i < count; i++)
                    _MatchRow(
                      recipient: options[i],
                      query: query,
                      highlighted: i == highlighted,
                      onTap: () => onSelected(options[i]),
                    ),
                  Divider(height: 9, color: tokens.line),
                  _AddRow(
                    label: 'Add “$query” as a new recipient',
                    onTap: onAddNew,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MatchRow extends StatelessWidget {
  const _MatchRow({
    required this.recipient,
    required this.query,
    required this.highlighted,
    required this.onTap,
  });

  final Recipient recipient;
  final String query;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final name = recipient.displayName;
    // Bold the letters that matched: "Ta" in "Tafadzwa Moyo".
    final start = nameMatchStart(recipient, query);
    final end = start < 0 ? 0 : start + query.length;
    final nameStyle = RwType.body.copyWith(fontWeight: FontWeight.w600);

    // Semantics outside, InkWell inside it, ExcludeSemantics inside that:
    // the sentence and the tap action end up on one node.
    return Semantics(
      container: true,
      button: true,
      selected: highlighted,
      label: '${recipient.displayName}, ${recipient.howPaid}',
      child: Material(
        color: highlighted
            ? Color.alphaBlend(
                tokens.primaryTint.withValues(alpha: 0.5),
                tokens.surface,
              )
            : Colors.transparent,
        borderRadius: BorderRadius.circular(RwRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(RwRadius.md),
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                children: [
                  TransactionAvatar(
                    avatar: recipient.avatarKind,
                    palette: recipient.palette,
                    initials: recipient.initials,
                  ),
                  const SizedBox(width: RwSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          start < 0
                              ? TextSpan(text: name)
                              : TextSpan(
                                  children: [
                                    TextSpan(text: name.substring(0, start)),
                                    TextSpan(
                                      text: name.substring(start, end),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: tokens.primary,
                                      ),
                                    ),
                                    TextSpan(text: name.substring(end)),
                                  ],
                                ),
                          style: nameStyle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          recipient.howPaid,
                          style: RwType.caption.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Add … as a new recipient", in the suggestions and the no-match card.
class _AddRow extends StatelessWidget {
  const _AddRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(RwRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: tokens.primary, width: 1.5),
              ),
              child: Icon(Icons.add_rounded, size: 18, color: tokens.primary),
            ),
            const SizedBox(width: RwSpace.sm),
            Expanded(
              child: Text(
                label,
                style: RwType.body.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoMatch extends StatelessWidget {
  const _NoMatch({required this.query, required this.onAdd});

  final String query;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Container(
      margin: const EdgeInsets.only(top: RwSpace.xs),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border.all(color: tokens.line),
        borderRadius: BorderRadius.circular(RwRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              'No one called “$query” yet',
              style: RwType.body.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Check the spelling, or add them as a new recipient.',
            style: RwType.caption.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: RwSpace.xxs),
          _AddRow(label: 'Add “$query” as a new recipient', onTap: onAdd),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Identity and recents

/// Sending needs a verified identity, so say so before anyone picks a name.
class _IdentityGate extends StatelessWidget {
  const _IdentityGate();

  @override
  Widget build(BuildContext context) {
    final status = context.select((IdentityCubit cubit) => cubit.state);
    final (tone, title, message, showVerify) = switch (status) {
      IdentityStatus.verified => (null, '', '', false),
      IdentityStatus.inReview => (
        RwTone.processing,
        'We\'re checking your identity',
        'You can send once it\'s verified. It usually takes under an hour.',
        false,
      ),
      IdentityStatus.notStarted || IdentityStatus.rejected => (
        RwTone.attention,
        'Verify your identity to send money',
        'It takes about 3 minutes: a photo of your ID and a quick face check.',
        true,
      ),
    };
    if (tone == null) return const SizedBox.shrink();

    final colors = RwTokens.of(context).tone(tone);
    return Container(
      margin: const EdgeInsets.only(bottom: RwSpace.md),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: BorderRadius.circular(RwRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: RwType.body.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.onTint,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            message,
            style: RwType.label.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.onTint,
            ),
          ),
          if (showVerify)
            TextButton(
              onPressed: () => unawaited(
                Navigator.of(
                  context,
                  rootNavigator: true,
                ).push(KycFlow.route(entry: KycEntry.home)),
              ),
              child: const Text('Verify now'),
            )
          else
            const SizedBox(height: RwSpace.xs),
        ],
      ),
    );
  }
}

class _RecipientRow extends StatelessWidget {
  const _RecipientRow({required this.recipient, required this.onTap});

  final Recipient recipient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Semantics(
      container: true,
      button: true,
      label: '${recipient.displayName}, ${recipient.howPaid}',
      child: InkWell(
        onTap: onTap,
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: tokens.line)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  TransactionAvatar(
                    avatar: recipient.avatarKind,
                    palette: recipient.palette,
                    initials: recipient.initials,
                    size: 42,
                  ),
                  const SizedBox(width: RwSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipient.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RwType.body.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          recipient.howPaid,
                          style: RwType.caption.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: tokens.inkMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentSkeleton extends StatelessWidget {
  const _RecentSkeleton();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: tokens.skeleton,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Loading recipients',
      child: ExcludeSemantics(
        child: Column(
          children: [
            for (var i = 0; i < 4; i++)
              SizedBox(
                height: 62,
                child: Row(
                  children: [
                    bar(42, 42),
                    const SizedBox(width: RwSpace.sm),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(i.isEven ? 140 : 110, 12),
                        const SizedBox(height: RwSpace.xs),
                        bar(i.isEven ? 120 : 150, 10),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecentFailed extends StatelessWidget {
  const _RecentFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: RwSpace.sm),
      child: Row(
        children: [
          Icon(Icons.cloud_off_outlined, size: 20, color: tokens.failedInk),
          const SizedBox(width: RwSpace.xs),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                'We couldn’t load your recipients.',
                style: RwType.body.copyWith(color: tokens.inkMuted),
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

class _NoRecipients extends StatelessWidget {
  const _NoRecipients();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: RwSpace.sm),
      child: Text(
        'No recipients yet. Add someone to send money to.',
        style: RwType.body.copyWith(color: RwTokens.of(context).inkMuted),
      ),
    );
  }
}

void _say(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
