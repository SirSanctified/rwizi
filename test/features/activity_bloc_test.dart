import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rwizi/features/activity/bloc/activity_bloc.dart';

/// Wraps the mock and counts requests, to prove the debounce works.
class _CountingRepository implements TransactionRepository {
  _CountingRepository(this._inner);

  final TransactionRepository _inner;
  int calls = 0;

  @override
  Future<List<Transaction>> getTransactions({
    int? limit,
    TransactionType? type,
    TransactionStatus? status,
    String? recipientId,
    String? search,
    DateTime? before,
    DateTime? after,
  }) {
    calls++;
    return _inner.getTransactions(
      limit: limit,
      type: type,
      status: status,
      recipientId: recipientId,
      search: search,
      before: before,
      after: after,
    );
  }

  @override
  Stream<void> get changes => _inner.changes;

  @override
  Future<Transaction> getTransaction(String id) => _inner.getTransaction(id);
}

void main() {
  // The file's generatedAt, so the mock moves no times.
  final generatedAt = DateTime.utc(2026, 12, 13, 9, 30);

  late _CountingRepository repository;
  late ActivityBloc bloc;

  setUp(() {
    repository = _CountingRepository(
      MockTransactionRepository(
        () => File('assets/mock/transactions.json').readAsString(),
        latency: Duration.zero,
        now: () => generatedAt,
      ),
    );
    bloc = ActivityBloc(
      transactions: repository,
      now: () => generatedAt.toLocal(),
      searchDelay: const Duration(milliseconds: 50),
    );
  });

  tearDown(() => bloc.close());

  Future<ActivityState> next(bool Function(ActivityState state) test) =>
      bloc.stream.firstWhere(test);

  Future<ActivityState> started() {
    bloc.add(const ActivityStarted());
    return next((s) => s.status == ActivityStatus.loaded);
  }

  test('first page: rows under day headers, plus the month summary', () async {
    final state = await started();

    expect(state.entries.whereType<ActivityItem>(), hasLength(40));
    expect(state.entries.first, const ActivityHeader('Today'));
    expect(state.hasMore, isTrue);

    // Failed transfers are counted but not added. (Worked out from the data
    // rather than written down: which transfers fall in December depends on
    // the machine's time zone. In Harare it's the design's £373.98.)
    final december = (await repository.getTransactions(
      type: TransactionType.transfer,
      after: DateTime(2026, 12),
    )).whereType<Transfer>();
    final sent = december.where((t) => t.status != TransactionStatus.failed);
    expect(state.summary?.title, 'Sent in December');
    expect(
      state.summary?.amount,
      Formats.gbp(sent.fold(0, (sum, t) => sum + t.totalPence)),
    );
    expect(state.summary?.sentCount, sent.length);
  });

  test('typing waits for a pause, then searches once', () async {
    await started();
    repository.calls = 0;

    bloc
      ..add(const ActivitySearchChanged('m'))
      ..add(const ActivitySearchChanged('mu'))
      ..add(const ActivitySearchChanged('mum'));
    final state = await next(
      (s) => s.status == ActivityStatus.loaded && s.search == 'mum',
    );

    expect(repository.calls, 1); // one page; no summary while searching
    expect(state.summary, isNull);
    final rows = state.entries.whereType<ActivityItem>();
    expect(rows, isNotEmpty);
    expect(rows.every((item) => item.row.title.startsWith('Mum')), isTrue);
  });

  test('the Failed chip fits every failed one on one page', () async {
    await started();

    bloc.add(const ActivityFilterChanged(ActivityFilter.failed));
    final state = await next(
      (s) =>
          s.status == ActivityStatus.loaded &&
          s.filter == ActivityFilter.failed,
    );

    expect(state.entries.whereType<ActivityItem>(), hasLength(26));
    expect(state.hasMore, isFalse);
  });

  test('the next page continues without repeating a day header', () async {
    await started();

    bloc.add(const ActivityNextPageRequested());
    final state = await next(
      (s) => !s.loadingMore && s.entries.whereType<ActivityItem>().length == 80,
    );

    final days = state.entries.whereType<ActivityHeader>().map((h) => h.label);
    expect(days.toSet(), hasLength(days.length));
  });
}
