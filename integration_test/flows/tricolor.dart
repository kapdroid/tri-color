// The tricolor app as a flow graph: home, three colour screens, and back from each.
//
// This file declares `nodes` and `edges` and nothing else. `integration_test/flow_test.dart` is
// generated from every fragment under `flows/` and owns the only `main()` (ADR-0006), so adding
// a screen never means editing a file another lane is also editing.
//
// Written before any of it exists, and required to fail: `lib/main.dart` is still the counter
// demo, so no key named here can be found. An edge that passes today would mean the edge is
// wrong, not that the app is right.

import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';

import '../_ws/flow_runner.dart';

/// The widget keys the epic freezes, all `ValueKey<String>`.
///
/// By key rather than by label: a flow that finds `find.text('Red')` breaks when the copy
/// changes and passes when the wrong button moves, and `redButton` has to mean the same thing
/// here as it does in the widget tests.
Finder _key(String name) => find.byKey(ValueKey<String>(name));

/// The four states a user can tell apart, each with what arriving there looks like.
///
/// The invariants are identity only — "this is `/red`" — not appearance. That the fill is
/// actually the red token (A2) is a widget-level claim on the red screen's own bead; asserting
/// it from here would claim a stronger proof than the criterion needs and put geometry and
/// colour in a suite that has to boot a device to answer them.
final List<FlowNode> nodes = [
  FlowNode(
    '/',
    looksLike: (_) async {
      expect(_key('redButton'), findsOneWidget);
      expect(_key('greenButton'), findsOneWidget);
      expect(_key('blueButton'), findsOneWidget);
    },
  ),
  FlowNode(
    '/red',
    looksLike: (_) async => expect(_key('redSurface'), findsOneWidget),
  ),
  FlowNode(
    '/green',
    looksLike: (_) async => expect(_key('greenSurface'), findsOneWidget),
  ),
  FlowNode(
    '/blue',
    looksLike: (_) async => expect(_key('blueSurface'), findsOneWidget),
  ),
];

/// Everything a user can do, one test per edge.
///
/// `go back` taps the screen's own `backButton` rather than calling `tester.pageBack()`: the
/// back control is the affordance the epic froze and the thing that can be missing, and
/// `pageBack` drives the AppBar's implicit leading button, which would still work on a screen
/// whose `backButton` was never wired up.
final List<FlowEdge> edges = [
  FlowEdge(
    '/',
    'tap the red button',
    '/red',
    (tester) => tester.tap(_key('redButton')),
  ),
  FlowEdge(
    '/',
    'tap the green button',
    '/green',
    (tester) => tester.tap(_key('greenButton')),
  ),
  FlowEdge(
    '/',
    'tap the blue button',
    '/blue',
    (tester) => tester.tap(_key('blueButton')),
  ),
  FlowEdge('/red', 'go back', '/', (tester) => tester.tap(_key('backButton'))),
  FlowEdge(
    '/green',
    'go back',
    '/',
    (tester) => tester.tap(_key('backButton')),
  ),
  FlowEdge('/blue', 'go back', '/', (tester) => tester.tap(_key('backButton'))),
];
