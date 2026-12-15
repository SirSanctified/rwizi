import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';

void main() {
  // A phone-sized screen, so the keypad fits as it does on a device.
  void phoneScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  /// Opens the sheet from a button and returns a getter for its result,
  /// which is only there once the sheet has closed.
  Future<RwPinSheetResult<String>? Function()> open(
    WidgetTester tester, {
    required Future<String?> Function(String pin) onSubmit,
  }) async {
    RwPinSheetResult<String>? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: RwTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await showRwPinSheet<String>(
                    context,
                    title: 'Enter your PIN',
                    onSubmit: onSubmit,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return () => result;
  }

  /// Taps the keypad. The keys show their digit as text.
  Future<void> type(WidgetTester tester, String digits) async {
    for (final digit in digits.split('')) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<String?> onlyRight(String pin) async =>
      pin == '246810' ? 'ok $pin' : null;

  testWidgets('a right PIN closes with what onSubmit returned', (
    tester,
  ) async {
    phoneScreen(tester);
    final result = await open(tester, onSubmit: onlyRight);

    await type(tester, '246810');

    expect(find.text('Enter your PIN'), findsNothing);
    expect(
      result(),
      isA<RwPinAccepted<String>>().having(
        (accepted) => accepted.value,
        'value',
        'ok 246810',
      ),
    );
  });

  testWidgets('a wrong PIN says how many tries are left', (tester) async {
    phoneScreen(tester);
    final result = await open(tester, onSubmit: onlyRight);

    await type(tester, '111111');

    expect(find.text('That PIN isn’t right. 2 tries left.'), findsOneWidget);
    expect(result(), isNull); // still open

    await type(tester, '246810');
    expect(result(), isA<RwPinAccepted<String>>());
  });

  testWidgets('three wrong PINs give up', (tester) async {
    phoneScreen(tester);
    final result = await open(tester, onSubmit: onlyRight);

    await type(tester, '111111');
    await type(tester, '222222');
    await type(tester, '333333');

    expect(result(), isA<RwPinTooManyTries<String>>());
  });

  testWidgets('Cancel closes with null', (tester) async {
    phoneScreen(tester);
    final result = await open(tester, onSubmit: onlyRight);

    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your PIN'), findsNothing);
    expect(result(), isNull);
  });
}
