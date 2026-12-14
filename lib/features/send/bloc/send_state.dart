import 'package:flutter/foundation.dart';
import 'package:rw_core/rw_core.dart';

enum SendLoad {
  /// Getting the balance and a quote.
  loading,
  ready,

  /// Couldn't get them: the amount screen shows Try again.
  failed,
}

/// One transfer being put together: who, how much, at what rate.
@immutable
final class SendState {
  const SendState({
    required this.recipient,
    this.load = SendLoad.loading,
    this.wallet,
    this.quote,
    this.amountText = '',
    this.sending = false,
    this.refreshingQuote = false,
  });

  final Recipient recipient;
  final SendLoad load;
  final Wallet? wallet;
  final Quote? quote;

  /// Exactly what's in the amount box, so the cursor never jumps.
  final String amountText;

  /// The PIN is being checked or the transfer sent.
  final bool sending;
  final bool refreshingQuote;

  /// The amount in pence, or null while the box is empty.
  int? get sendPence => parsePence(amountText);

  /// What's wrong with the amount, if anything.
  AmountCheck get check {
    final wallet = this.wallet;
    final quote = this.quote;
    if (wallet == null || quote == null) return const AmountEmpty();
    return checkAmount(
      sendPence: sendPence,
      feePence: quote.feePence,
      balancePence: wallet.balancePence,
    );
  }

  bool get canReview => load == SendLoad.ready && check.isOk;

  SendState copyWith({
    SendLoad? load,
    Wallet? wallet,
    Quote? quote,
    String? amountText,
    bool? sending,
    bool? refreshingQuote,
  }) {
    return SendState(
      recipient: recipient,
      load: load ?? this.load,
      wallet: wallet ?? this.wallet,
      quote: quote ?? this.quote,
      amountText: amountText ?? this.amountText,
      sending: sending ?? this.sending,
      refreshingQuote: refreshingQuote ?? this.refreshingQuote,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SendState &&
      identical(other.recipient, recipient) &&
      other.load == load &&
      other.wallet == wallet &&
      other.quote == quote &&
      other.amountText == amountText &&
      other.sending == sending &&
      other.refreshingQuote == refreshingQuote;

  @override
  int get hashCode => Object.hash(
    recipient,
    load,
    wallet,
    quote,
    amountText,
    sending,
    refreshingQuote,
  );

  // No amounts in logs.
  @override
  String toString() => 'SendState($load, sending: $sending)';
}
