// The home screen on its own: three keyed buttons, and one route request per tap.
//
// The whole harness is `MaterialApp(home: HomeScreen(...))` plus a list that records what the
// screen asked for. Nothing here needs a router, a route table or `main()` — the screen names a
// route and does not perform it, which is what makes it testable before the shell bead exists.
//
// By key, never by label: `find.text('Red')` breaks when the copy changes and passes when the
// wrong button moves, and `redButton` has to mean the same thing here as it does in
// `integration_test/flows/tricolor.dart`.
//
// No `group(...)`: `dod[].evidence` names these tests by their reported name, and a group would
// prefix it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tricolor/app/routes.dart';
import 'package:tricolor/features/home/presentation/home_screen.dart';

const List<String> _keys = <String>['redButton', 'greenButton', 'blueButton'];

void main() {
  testWidgets('home shows three colour buttons', (WidgetTester tester) async {
    await tester.pumpWidget(_harness((_) {}));

    for (final String key in _keys) {
      expect(
        find.byKey(ValueKey<String>(key)),
        findsOneWidget,
        reason:
            '$key is the key the acceptance flows and the layout contract both '
            'find this button by',
      );
    }

    // Exactly three, not at least three. A fourth button on home is an affordance the flow
    // graph declares no edge for, and `flow_edge_coverage` counts edges walked — so it would
    // ship having never been driven, with the number still reading 100%.
    // `byWidgetPredicate`, not `byType`: `byType` compares the runtime type exactly, so it would
    // stop counting the day these become `FilledButton`s and the assertion would quietly pass
    // by finding nothing at all.
    expect(
      find.byWidgetPredicate(
        (Widget widget) => widget is ButtonStyleButton,
        description: 'button',
      ),
      findsNWidgets(_keys.length),
      reason: 'home offers exactly the three colour buttons and nothing else',
    );
  });

  testWidgets('each button requests its own colour route', (
    WidgetTester tester,
  ) async {
    final List<String> requested = <String>[];
    await tester.pumpWidget(_harness(requested.add));

    for (final String key in _keys) {
      await tester.tap(find.byKey(ValueKey<String>(key)));
      await tester.pump();
    }

    // Order matters as much as membership: three buttons wired to the same route, or wired
    // across each other, both satisfy "three routes were requested".
    expect(requested, <String>[Routes.red, Routes.green, Routes.blue]);
  });
}

Widget _harness(ValueChanged<String> onOpen) =>
    MaterialApp(home: HomeScreen(onOpen: onOpen));
