import '../activity/transaction.dart';
import '../activity/transaction_repository.dart';
import '../common/offline_exception.dart';
import '../wallet/wallet_repository.dart';
import 'send_models.dart';

abstract interface class TransferRepository {
  /// Today's rate and fee, locked for a while.
  Future<Quote> quote();

  /// Sends [request]. Expected outcomes come back as a [TransferResult];
  /// only something unexpected throws.
  Future<TransferResult> send(TransferRequest request);
}

/// What the debug control on the review screen can force.
enum MockSendFailure { timeout, insufficientFunds, accountRejected }

/// A pretend transfer service, with the brief's test values:
/// - sending exactly £13.00 times out
/// - sending to "Test Reject" is declined
/// - sending more than the balance is declined
///
/// When a transfer goes through, it updates the wallet and transaction
/// mocks the way a server would update its database, so Home's balance and
/// the Activity list both show it. With a real backend this class goes, and
/// the server does that work.
class MockTransferRepository implements TransferRepository {
  MockTransferRepository({
    required this._wallets,
    required this._transactions,
    this.latency = const Duration(milliseconds: 1200),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final WalletRepository _wallets;
  final TransactionRepository _transactions;
  final DateTime Function() _now;
  final Duration latency;

  /// How long a quote holds, as in the design's "Rate locked for 29:41".
  static const Duration lockFor = Duration(minutes: 30);

  /// Every accepted reference and its answer: a repeat gets the same answer
  /// back instead of a second transfer.
  final Map<String, TransferSent> _accepted = {};

  MockSendFailure? _nextFailure;

  /// The debug menu switches this on to rehearse the error states.
  bool simulateOffline = false;

  /// Makes the next send fail this way, once. For the debug control.
  void failNextSend(MockSendFailure failure) => _nextFailure = failure;

  @override
  Future<Quote> quote() async {
    if (simulateOffline) throw const OfflineException();
    final wallet = await _wallets.getWallet();
    return Quote(
      rate: wallet.rate,
      feePence: wallet.feePence,
      lockedUntil: _now().add(lockFor),
    );
  }

  @override
  Future<TransferResult> send(TransferRequest request) async {
    await Future<void>.delayed(latency);

    final earlier = _accepted[request.reference];
    if (earlier != null) return earlier;

    final failure = _nextFailure;
    _nextFailure = null;

    if (simulateOffline ||
        failure == MockSendFailure.timeout ||
        request.sendPence == 1300) {
      return const TransferTimedOut();
    }
    if (failure == MockSendFailure.accountRejected ||
        request.recipient.name.toLowerCase() == 'test reject') {
      return const TransferDeclined(DeclineReason.accountRejected);
    }
    final now = _now();
    if (!request.quote.isLockedAt(now)) {
      return const TransferDeclined(DeclineReason.quoteExpired);
    }
    final wallet = await _wallets.getWallet();
    if (failure == MockSendFailure.insufficientFunds ||
        request.totalPence > wallet.balancePence) {
      return const TransferDeclined(DeclineReason.insufficientFunds);
    }

    final transfer = _newTransfer(request, now);
    if (_wallets case final MockWalletRepository wallets) {
      wallets.recordSpend(request.totalPence);
    }
    if (_transactions case final MockTransactionRepository transactions) {
      await transactions.record(transfer);
    }
    final result = TransferSent(transfer);
    _accepted[request.reference] = result;
    return result;
  }

  /// A new transfer, on its way: received, converted and handed over.
  static Transfer _newTransfer(TransferRequest request, DateTime now) {
    final recipient = request.recipient;
    final handOver = recipient.payoutMethod == PayoutMethod.cashPickup
        ? EventType.readyToCollect
        : EventType.sentToPartner;
    final at = now.toUtc();
    return Transfer(
      id: 'txn_${request.reference.replaceAll('-', '')}',
      status: TransactionStatus.processing,
      createdAt: at,
      reference: request.reference,
      recipient: recipient,
      sendPence: request.sendPence,
      feePence: request.quote.feePence,
      totalPence: request.totalPence,
      rate: request.quote.rate,
      receiveCents: request.receiveCents,
      events: [
        TransferEvent(type: EventType.paymentReceived, at: at),
        TransferEvent(
          type: EventType.converted,
          at: at.add(const Duration(seconds: 1)),
        ),
        TransferEvent(type: handOver, at: at.add(const Duration(seconds: 2))),
      ],
      expectedBy: at.add(expectedArrival(recipient)),
    );
  }

  /// How long each way of paying usually takes, for "Expected by".
  static Duration expectedArrival(Recipient recipient) {
    if (recipient.kind == RecipientKind.school) return const Duration(days: 1);
    return switch (recipient.payoutMethod) {
      PayoutMethod.mobileWallet => const Duration(minutes: 10),
      PayoutMethod.cashPickup => const Duration(minutes: 15),
      PayoutMethod.bank => const Duration(hours: 1),
    };
  }
}
