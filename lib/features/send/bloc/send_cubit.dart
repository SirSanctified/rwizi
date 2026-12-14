import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_core/rw_core.dart';

import 'send_state.dart';

export 'send_state.dart';

/// One transfer, from the amount to the answer. Provided above the flow's
/// Navigator, so the amount screen, the review and the PIN sheet share it.
///
/// A Cubit: the screens make plain calls, and the two "ignore if busy"
/// rules (a second quote refresh, a second send) are one-line checks.
class SendCubit extends Cubit<SendState> {
  SendCubit({
    required Recipient recipient,
    required this._wallets,
    required this._transfers,
    required this._pins,
    DateTime Function()? now,
    this._random,
  }) : _now = now ?? DateTime.now,
       super(SendState(recipient: recipient));

  final WalletRepository _wallets;
  final TransferRepository _transfers;
  final PinRepository _pins;
  final DateTime Function() _now;
  final Random? _random;

  /// This transfer's reference: made on the first send, kept for retries so
  /// the server sees a repeat rather than a second transfer. A new amount
  /// is a new transfer, so it starts over.
  String? _reference;

  String? get reference => _reference;

  /// Whether the quote still holds right now.
  bool get quoteLocked => state.quote?.isLockedAt(_now()) ?? false;

  /// The balance and a quote, side by side.
  Future<void> load() async {
    if (state.load != SendLoad.loading) {
      emit(state.copyWith(load: SendLoad.loading));
    }
    try {
      final (wallet, quote) = await (
        _wallets.getWallet(),
        _transfers.quote(),
      ).wait;
      if (isClosed) return;
      emit(state.copyWith(load: SendLoad.ready, wallet: wallet, quote: quote));
    } on ParallelWaitError catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) emit(state.copyWith(load: SendLoad.failed));
    }
  }

  void amountChanged(String text) {
    if (text == state.amountText) return;
    _reference = null;
    emit(state.copyWith(amountText: text));
  }

  /// A fresh quote once the lock has run out.
  Future<void> refreshQuote() async {
    if (state.refreshingQuote) return;
    emit(state.copyWith(refreshingQuote: true));
    try {
      final quote = await _transfers.quote();
      if (!isClosed) {
        emit(state.copyWith(quote: quote, refreshingQuote: false));
      }
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) emit(state.copyWith(refreshingQuote: false));
    }
  }

  /// Checks [pin], then sends. Returns null when the PIN was wrong, in
  /// which case nothing was sent.
  Future<TransferResult?> approve(String pin) async {
    final quote = state.quote;
    final sendPence = state.sendPence;
    if (quote == null || sendPence == null || state.sending) {
      throw StateError('approve() needs an amount and a quote, once at a time');
    }

    emit(state.copyWith(sending: true));
    try {
      if (!await _pins.checkPin(pin)) return null;
      final reference = _reference ??= TransferRequest.newReference(_random);
      return await _transfers.send(
        TransferRequest(
          reference: reference,
          recipient: state.recipient,
          sendPence: sendPence,
          quote: quote,
        ),
      );
    } on Exception catch (error, stackTrace) {
      // Something unexpected, like no connection. Nothing was confirmed,
      // so it's shown as "didn't go through"; the kept reference makes
      // Try again safe.
      addError(error, stackTrace);
      return const TransferTimedOut();
    } finally {
      if (!isClosed) emit(state.copyWith(sending: false));
    }
  }
}
