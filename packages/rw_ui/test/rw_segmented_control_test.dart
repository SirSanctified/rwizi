import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';

void main() {
  Future<List<String>> pump(
    WidgetTester tester, {
    String selected = 'Light',
    bool enabled = true,
  }) async {
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: RwTheme.light(),
        home: Scaffold(
          body: RwSegmentedControl<String>(
            semanticLabel: 'Theme',
            segments: const [
              RwSegment(value: 'System', label: 'System'),
              RwSegment(value: 'Light', label: 'Light'),
              RwSegment(value: 'Dark', label: 'Dark'),
            ],
            selected: selected,
            onChanged: enabled ? taps.add : null,
          ),
        ),
      ),
    );
    return taps;
  }

  testWidgets('a tap reports the new choice', (tester) async {
    final taps = await pump(tester);

    await tester.tap(find.text('Dark'));

    expect(taps, ['Dark']);
  });

  testWidgets('tapping the chosen one sends nothing', (tester) async {
    final taps = await pump(tester);

    await tester.tap(find.text('Light'));

    expect(taps, isEmpty);
  });

  testWidgets('screen readers hear which one is selected', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);

    expect(
      tester.getSemantics(find.text('Light')),
      // containsSemantics checks only what's listed here.
      containsSemantics(
        label: 'Light',
        isButton: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        isEnabled: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('null onChanged disables every segment', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, enabled: false);

    expect(
      tester.getSemantics(find.text('Dark')),
      containsSemantics(label: 'Dark', isButton: true, isEnabled: false),
    );
    semantics.dispose();
  });
}
