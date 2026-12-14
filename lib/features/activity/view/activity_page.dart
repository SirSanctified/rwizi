import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../core/navigation/app_tabs.dart';
import '../../../core/ui/illustration.dart';
import '../bloc/activity_bloc.dart';
import '../transaction_row.dart';
import 'transaction_detail_page.dart';
import 'widgets/transaction_tile.dart';

/// The radius the designs use for row cards.
const double _cardRadius = 18;

/// Every transaction, newest first, grouped by day, with chips, search and
/// the month summary. Pages load as you scroll.
class ActivityPage extends StatelessWidget {
  const ActivityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ActivityBloc(
        transactions: context.read<TransactionRepository>(),
      )..add(const ActivityStarted()),
      child: const _ActivityView(),
    );
  }
}

class _ActivityView extends StatefulWidget {
  const _ActivityView();

  @override
  State<_ActivityView> createState() => _ActivityViewState();
}

class _ActivityViewState extends State<_ActivityView> {
  final _search = TextEditingController();

  // keepScrollOffset: false, so each new list (another chip, another search)
  // starts at the top instead of where the old one was.
  final _scroll = ScrollController(keepScrollOffset: false);

  /// Keeps the list column's state (scroll position, search focus) when a
  /// change of width moves it between the one-column and two-pane layouts.
  final _listKey = GlobalKey();

  /// The transfer whose details are open: in the pane when wide, in a pushed
  /// page when narrow. It lives here, in State, so it survives rotation.
  String? _selectedId;

  /// The details page this screen pushed, while it's open.
  Route<void>? _detailRoute;

  /// The layout last time the size changed, to notice rotation.
  bool? _wasWide;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs when this screen's width changes, because TabAreaWidth.of depends
    // on it, even while the details page covers it. Pushing or removing a
    // route isn't allowed mid-build, so the move happens just after this
    // frame.
    final wide = _isWide(context);
    if (_wasWide != null && wide != _wasWide) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _moveDetails(wide: wide);
      });
    }
    _wasWide = wide;
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  /// The list's width beside the details.
  static const double _listWidth = 400;

  /// The least the details need beside the list: the pane's margins, the
  /// avatar, the title and the Copy details button.
  static const double _detailsMinWidth = 400;

  /// Two panes when this screen fits both. Measured beside the rail, not
  /// across the window: a phone on its side is an expanded window, but
  /// beside the rail the details would get under 300 dp and overflow.
  static bool _isWide(BuildContext context) =>
      TabAreaWidth.of(context) >= _listWidth + _detailsMinWidth;

  /// Asks for the next page about ten rows before the end, so it's usually
  /// there before you reach it. Runs on every scroll frame, so it checks the
  /// state first; the bloc's droppable handler is the second guard.
  void _maybeLoadMore() {
    if (_scroll.position.extentAfter > 800) return;
    final bloc = context.read<ActivityBloc>();
    final state = bloc.state;
    if (state.hasMore && !state.loadingMore && !state.loadMoreFailed) {
      bloc.add(const ActivityNextPageRequested());
    }
  }

  void _clearSearch() {
    // clear() doesn't call onChanged, so the bloc is told directly.
    _search.clear();
    context.read<ActivityBloc>().add(const ActivitySearchChanged(''));
  }

  Future<void> _refresh() {
    final event = ActivityRefreshed();
    context.read<ActivityBloc>().add(event);
    return event.done;
  }

  /// A row was tapped.
  void _open(String id) {
    setState(() => _selectedId = id);
    if (!_isWide(context)) _pushDetails(id);
  }

  void _pushDetails(String id) {
    final route = TransactionDetailPage.route(id);
    _detailRoute = route;
    Navigator.of(context).push(route).then((_) {
      // Back was pressed, so the selection goes too. (When the screen grows
      // wide, _moveDetails clears _detailRoute before removing the page, so
      // this does nothing and the pane keeps the selection.)
      if (mounted && identical(_detailRoute, route)) {
        setState(() {
          _detailRoute = null;
          _selectedId = null;
        });
      }
    });
  }

  /// The width crossed 840 dp: move the open details between the pushed
  /// page and the pane, keeping the same transfer.
  void _moveDetails({required bool wide}) {
    final route = _detailRoute;
    final selected = _selectedId;
    if (wide && route != null) {
      _detailRoute = null;
      if (route.isActive) Navigator.of(context).removeRoute(route);
    } else if (!wide && route == null && selected != null) {
      _pushDetails(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = _isWide(context);
    final selected = _selectedId;
    final list = KeyedSubtree(key: _listKey, child: _listColumn(wide: wide));

    return BlocListener<ActivityBloc, ActivityState>(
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
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: _listWidth, child: list),
                    Expanded(
                      child: selected == null
                          ? const TransactionDetailPlaceholder()
                          : TransactionDetailPane(
                              key: ValueKey(selected),
                              id: selected,
                            ),
                    ),
                  ],
                )
              // One readable column on phones and narrow tablets.
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: list,
                  ),
                ),
        ),
      ),
    );
  }

  /// Title, search, chips and the list: the left pane when wide, the whole
  /// screen when narrow.
  Widget _listColumn({required bool wide}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            RwSpace.screen,
            RwSpace.sm,
            RwSpace.screen,
            0,
          ),
          child: Semantics(
            header: true,
            child: Text(
              'Activity',
              style: RwType.headline.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: RwSpace.screen),
          child: _SearchField(controller: _search, onClear: _clearSearch),
        ),
        const SizedBox(height: RwSpace.xxs),
        const _FilterChips(),
        const SizedBox(height: RwSpace.xxs),
        Expanded(
          child: RefreshIndicator.adaptive(
            onRefresh: _refresh,
            child: BlocBuilder<ActivityBloc, ActivityState>(
              builder: (context, state) => switch (state.status) {
                ActivityStatus.loading => const _SkeletonList(),
                ActivityStatus.failed => const _ErrorBody(),
                ActivityStatus.loaded when state.entries.isEmpty =>
                  state.isFiltered
                      ? _NoMatches(state: state, onClearSearch: _clearSearch)
                      : const _NoActivity(),
                ActivityStatus.loaded => _ActivityList(
                  state: state,
                  controller: _scroll,
                  // Only highlighted where the details sit beside the list.
                  selectedId: wide ? _selectedId : null,
                  onOpen: _open,
                ),
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Controls

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onClear});

  final TextEditingController controller;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    // Rebuilds as you type, only to show or hide the clear button. The
    // controller keeps the text and the cursor; the bloc keeps the query.
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: (text) =>
            context.read<ActivityBloc>().add(ActivitySearchChanged(text)),
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search names or references',
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    // select: only the chips rebuild when the filter changes, and they
    // don't rebuild when a page of rows arrives.
    final current = context.select((ActivityBloc bloc) => bloc.state.filter);

    // Scrolls sideways if the four chips don't fit, as at 200% text.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: RwSpace.screen),
      child: Row(
        children: [
          for (final filter in ActivityFilter.values)
            Padding(
              padding: const EdgeInsets.only(right: RwSpace.xs),
              // ChoiceChip brings the 48 dp tap area and the "selected"
              // state for screen readers; only its colours are changed.
              child: ChoiceChip(
                label: Text(filter.label),
                selected: filter == current,
                onSelected: (_) => context.read<ActivityBloc>().add(
                  ActivityFilterChanged(filter),
                ),
                showCheckmark: false,
                shape: const StadiumBorder(),
                selectedColor: tokens.primary,
                backgroundColor: tokens.surface,
                side: filter == current
                    ? BorderSide.none
                    : BorderSide(color: tokens.line),
                padding: const EdgeInsets.symmetric(horizontal: RwSpace.xs),
                labelStyle: RwType.label.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: filter == current ? tokens.onPrimary : tokens.ink,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The list

class _ActivityList extends StatelessWidget {
  const _ActivityList({
    required this.state,
    required this.controller,
    required this.onOpen,
    this.selectedId,
  });

  final ActivityState state;
  final ScrollController controller;
  final ValueChanged<String> onOpen;

  /// The row shown in the pane, outlined in teal.
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final summary = state.summary;
    final entries = state.entries;
    final lead = summary == null ? 0 : 1;

    // builder: only the rows on screen (plus a little either side) exist at
    // any moment, whether the list holds 40 entries or 1,000.
    return ListView.builder(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        RwSpace.screen,
        RwSpace.xs,
        RwSpace.screen,
        RwSpace.lg,
      ),
      // The summary, the entries, then one footer.
      itemCount: lead + entries.length + 1,
      itemBuilder: (context, index) {
        if (summary != null && index == 0) {
          return _SummaryCard(summary: summary);
        }
        final i = index - lead;
        if (i == entries.length) return _Footer(state: state);
        return switch (entries[i]) {
          ActivityHeader(:final label) => _DayHeader(
            label: label,
            first: i == 0,
          ),
          ActivityItem(:final row) => _RowCard(
            row: row,
            selected: row.id == selectedId,
            onTap: () => onOpen(row.id),
          ),
        };
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final failed = summary.failedLabel;
    final muted = RwType.caption.copyWith(
      fontWeight: FontWeight.w700,
      color: tokens.inkMuted,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: RwSpace.sm),
      child: Semantics(
        container: true,
        label: [
          '${summary.title}: ${summary.spokenAmount}',
          summary.countLabel,
          ?failed,
        ].join(', '),
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.sandTint,
              borderRadius: BorderRadius.circular(RwRadius.lg),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: RwSpace.md,
                vertical: RwSpace.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(summary.title, style: muted),
                        const SizedBox(height: 2),
                        Text(
                          summary.amount,
                          style: RwType.title.tabular.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: RwSpace.sm),
                  Text(
                    [summary.countLabel, ?failed].join('\n'),
                    textAlign: TextAlign.right,
                    style: muted,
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

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label, required this.first});

  final String label;

  /// The first header sits right under the summary, without the gap.
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : RwSpace.sm, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(
          label.toUpperCase(),
          // Read as "5 December", not letter by letter.
          semanticsLabel: label,
          style: RwType.caption.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: RwTokens.of(context).inkMuted,
          ),
        ),
      ),
    );
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard({
    required this.row,
    required this.selected,
    required this.onTap,
  });

  final TransactionRow row;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    // No shadow and no Opacity: both cost extra painting on every frame of
    // a fast scroll.
    return Padding(
      padding: const EdgeInsets.only(bottom: RwSpace.xs),
      child: Material(
        color: selected
            ? Color.alphaBlend(
                tokens.primaryTint.withValues(alpha: 0.5),
                tokens.surface,
              )
            : tokens.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardRadius),
          side: selected
              ? BorderSide(color: tokens.primary, width: 2)
              : BorderSide(color: tokens.line),
        ),
        child: TransactionTile(
          row: row,
          selected: selected,
          onTap: onTap,
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: RwSpace.sm,
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.state});

  final ActivityState state;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);

    if (state.loadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: RwSpace.md),
        child: Center(
          child: Semantics(
            label: 'Loading more activity',
            child: const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2.5),
            ),
          ),
        ),
      );
    }

    if (state.loadMoreFailed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: RwSpace.xs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                'Couldn’t load more.',
                style: RwType.body.copyWith(color: tokens.inkMuted),
              ),
            ),
            TextButton(
              onPressed: () => context.read<ActivityBloc>().add(
                const ActivityNextPageRequested(),
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    if (!state.hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: RwSpace.md),
        child: Text(
          'That’s everything',
          textAlign: TextAlign.center,
          style: RwType.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
      );
    }

    return const SizedBox(height: RwSpace.xl);
  }
}

// ---------------------------------------------------------------------------
// Loading, failed and empty
//
// Each is a ListView with AlwaysScrollableScrollPhysics, so pull to refresh
// works on them too.

class _SkeletonList extends StatelessWidget {
  const _SkeletonList();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);

    Widget bar(double width, double height, {Color? color}) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? tokens.skeleton,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        RwSpace.screen,
        RwSpace.xs,
        RwSpace.screen,
        RwSpace.lg,
      ),
      children: [
        Semantics(
          container: true,
          liveRegion: true,
          label: 'Loading activity',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(80, 12),
                const SizedBox(height: RwSpace.xs),
                for (var i = 0; i < 8; i++)
                  Container(
                    height: 64,
                    margin: const EdgeInsets.only(bottom: RwSpace.xs),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      border: Border.all(color: tokens.line),
                      borderRadius: BorderRadius.circular(_cardRadius),
                    ),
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
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        RwSpace.screen,
        RwSpace.lg,
        RwSpace.screen,
        RwSpace.lg,
      ),
      children: [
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
              Semantics(
                liveRegion: true,
                header: true,
                child: Text(
                  'We couldn’t load your activity',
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
                'Your transfers are safe. The problem is on our side, so '
                'please try again in a moment.',
                textAlign: TextAlign.center,
                style: RwType.body.copyWith(color: tokens.inkMuted),
              ),
              const SizedBox(height: RwSpace.screen),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => context.read<ActivityBloc>().add(
                    const ActivityRetried(),
                  ),
                  child: const Text('Try again'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// No history at all: a new account.
class _NoActivity extends StatelessWidget {
  const _NoActivity();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        RwSpace.screen,
        RwSpace.xxl,
        RwSpace.screen,
        RwSpace.lg,
      ),
      children: [
        const IllustrationImage(Illustration.activityEmpty),
        const SizedBox(height: 18),
        Text(
          'No transfers yet',
          textAlign: TextAlign.center,
          style: RwType.title.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: RwSpace.xs),
        Text(
          'When you send money home, each transfer shows up here with its '
          'status.',
          textAlign: TextAlign.center,
          style: RwType.body.copyWith(color: tokens.inkMuted),
        ),
        const SizedBox(height: 22),
        Center(
          child: FilledButton(
            onPressed: () => ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(content: Text('Send money isn’t built yet.')),
              ),
            child: const Text('Send your first transfer'),
          ),
        ),
      ],
    );
  }
}

/// History exists, but nothing matches the chip or the search.
class _NoMatches extends StatelessWidget {
  const _NoMatches({required this.state, required this.onClearSearch});

  final ActivityState state;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final searching = state.search.isNotEmpty;
    final inFilter = state.filter == ActivityFilter.all
        ? ''
        : ' in ${state.filter.label}';
    final detail = searching
        ? 'Nothing matches “${state.search}”$inFilter.'
        : 'Nothing here yet.';

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        RwSpace.screen,
        RwSpace.xxl,
        RwSpace.screen,
        RwSpace.lg,
      ),
      children: [
        Icon(Icons.search_off_rounded, size: 40, color: tokens.inkMuted),
        const SizedBox(height: RwSpace.sm),
        Semantics(
          liveRegion: true,
          child: Text(
            'No matches',
            textAlign: TextAlign.center,
            style: RwType.title.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: RwType.body.copyWith(color: tokens.inkMuted),
        ),
        const SizedBox(height: RwSpace.sm),
        Center(
          child: searching
              ? TextButton(
                  onPressed: onClearSearch,
                  child: const Text('Clear search'),
                )
              : TextButton(
                  onPressed: () => context.read<ActivityBloc>().add(
                    const ActivityFilterChanged(ActivityFilter.all),
                  ),
                  child: const Text('Show all'),
                ),
        ),
      ],
    );
  }
}
