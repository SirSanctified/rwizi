import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:rw_core/rw_core.dart';

void main() {
  test('parses all 1,000 seeded records', () {
    final source = File('../../assets/mock/transactions.json')
        .readAsStringSync();
    final response = TransactionsResponseDto.fromJson(
      jsonDecode(source) as Map<String, Object?>,
    );

    expect(response.transactions, hasLength(1000));
    expect(response.transactions.whereType<TransferDto>(), hasLength(904));
    expect(
      response.transactions.first,
      isA<TransferDto>().having((t) => t.recipient.nickname, 'nickname', 'Mum'),
    );
  });
}
