// The favourite colour as a flow graph: each colour screen offering to become the favourite,
// and home naming whichever one is.
//
// This file declares `nodes` and `edges` and nothing else. `integration_test/flow_test.dart` is
// generated from every fragment under `flows/` and owns the only `main()` (ADR-0006), so adding
// a feature never means editing a file another lane is also editing.
//
// Written before any of it exists, and required to fail: no colour screen carries a
// `favouriteButton` yet, so every edge below dies on the tap that reaches for one. It is built,
// installed, launched and driven, and it fails on an assertion — which is not the same thing as
// failing to compile. A fragment that will not build proves nothing about the app, and the gate
// can tell the two apart.
//
//
// THE TWO KEYS THIS EPIC FREEZES
//
// `favouriteButton` — the control that makes this screen's colour the favourite. One name across
// all three colour screens, exactly as `backButton` already is: the flow taps it from three
// nodes, and a per-colour spelling would be three contracts to keep in step. It is present on
// every colour screen in every state. When the colour is ALREADY the favourite the control stays
// and carries the mark below, rather than being replaced by something else — a control that
// disappears in one state cannot be tapped by a walk that arrives in that state, and no ordering
// of a single-process run can promise which state a walk arrives in.
//
// `favouriteMark` — the mark that says "this colour is the favourite", rendered as a descendant
// of the control for the colour it belongs to. On home that is `redButton`, `greenButton` or
// `blueButton`, which is what lets an arrival invariant assert WHICH colour is the favourite
// rather than merely that something somewhere is marked. On a colour screen there is only one
// colour, so the control is `favouriteButton` itself: the same rule read on a screen that offers
// one choice instead of three.
//
// Both are spelled as literals here and again in the widgets, as `tricolor.dart` already spells
// `redButton` and `backButton`. They are contract strings shared with widgets this suite cannot
// import, so a constant would only make one half of the contract renameable in silence.
//
//
// WHY NOTHING HERE ASSERTS THAT THERE IS NO FAVOURITE
//
// The runner walks every edge from the root in ONE process, and the favourite is meant to
// outlive a relaunch — that is the feature. So the first edge that marks a colour leaves it
// marked for every edge that runs after it, and a node meaning "home, with nothing chosen" would
// be reachable exactly once and would then fail for the rest of the run through no fault of the
// app. `/` therefore keeps the invariant `tricolor.dart` already gave it — three buttons, and
// nothing said about a mark — so it holds whether or not a favourite exists. "With nothing ever
// chosen" is answered where a fresh object can be built to order: `home with no favourite marks
// nothing`, at the widget tier.
//
//
// WHY THE EDGES ARE IN THIS ORDER
//
// Load-bearing, and easy to destroy by tidying. `runFlowGraph` walks edges in declaration order,
// and reaching a `go back` edge means walking the mark edge that leads into it first. Marking
// all three colours before walking any of them back leaves the favourite on blue, so the walk
// into `/red-favourite` genuinely changes it, and so in turn do the walks into `/green-favourite`
// and `/blue-favourite`. Every tap in the run is a real change of favourite and none lands on a
// colour that is already chosen. Group the marks and the backs by colour instead — mark red, back
// from red, mark green — and three of the six taps become no-ops that would pass whatever the
// button did.

import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';

import '../_ws/flow_runner.dart';

/// The widget keys the epic freezes, all `ValueKey<String>`.
///
/// By key rather than by label, for the reason `tricolor.dart` gives: a flow that finds
/// `find.text('Favourite')` breaks when the copy changes and passes when the wrong control moves.
Finder _key(String name) => find.byKey(ValueKey<String>(name));

/// The mark, where the frozen contract says it lives: inside the control for the colour that is
/// the favourite.
Finder _markUnder(String button) =>
    find.descendant(of: _key(button), matching: _key('favouriteMark'));

/// Arriving on the colour screen whose colour has just become the favourite.
///
/// [surface] is the screen's own fill key, so this says "still on the red screen" as well as
/// "red is now the favourite". Without the second half `/red-favourite` would be indistinguishable
/// from `/red`, and the edge into it would prove only that a tap threw nothing (ADR-0006).
Arrival _chosen(String surface) => (_) async {
  expect(_key(surface), findsOneWidget);
  expect(_markUnder('favouriteButton'), findsOneWidget);
};

/// Arriving at home while the colour behind [button] is the favourite.
///
/// Exactly one mark, and it is under this button — "green is the favourite", not "something is
/// marked". That there is only one is the acceptance-tier reading of A3; the widget tier proves
/// it against a screen built to order.
Arrival _homeMarking(String button) => (_) async {
  expect(_key('redButton'), findsOneWidget);
  expect(_key('greenButton'), findsOneWidget);
  expect(_key('blueButton'), findsOneWidget);
  expect(_key('favouriteMark'), findsOneWidget);
  expect(_markUnder(button), findsOneWidget);
};

/// The six states this feature adds, each with what arriving there looks like.
///
/// Six and not three: "the red screen" and "the red screen, now the favourite" are states a user
/// can tell apart and can do different things from, and so are "home" and "home, with red as the
/// favourite". `/`, `/red`, `/green` and `/blue` are declared by `tricolor.dart` and deliberately
/// not repeated here — the generated entry point concatenates the fragments, and a second node
/// with the same id would shadow the first rather than merge with it.
final List<FlowNode> nodes = [
  FlowNode('/red-favourite', looksLike: _chosen('redSurface')),
  FlowNode('/green-favourite', looksLike: _chosen('greenSurface')),
  FlowNode('/blue-favourite', looksLike: _chosen('blueSurface')),
  FlowNode('/-favourite-red', looksLike: _homeMarking('redButton')),
  FlowNode('/-favourite-green', looksLike: _homeMarking('greenButton')),
  FlowNode('/-favourite-blue', looksLike: _homeMarking('blueButton')),
];

/// Everything a user can do with a favourite, one test per edge, in the order the note above
/// explains: all three marks, then all three returns to home.
///
/// `go back` taps the screen's own `backButton` rather than `tester.pageBack()`, for the reason
/// `tricolor.dart` gives — `pageBack` drives the AppBar's implicit leading button, which would
/// still work on a screen whose `backButton` was never wired up.
final List<FlowEdge> edges = [
  FlowEdge(
    '/red',
    'mark red as the favourite',
    '/red-favourite',
    (tester) => tester.tap(_key('favouriteButton')),
  ),
  FlowEdge(
    '/green',
    'mark green as the favourite',
    '/green-favourite',
    (tester) => tester.tap(_key('favouriteButton')),
  ),
  FlowEdge(
    '/blue',
    'mark blue as the favourite',
    '/blue-favourite',
    (tester) => tester.tap(_key('favouriteButton')),
  ),
  FlowEdge(
    '/red-favourite',
    'go back',
    '/-favourite-red',
    (tester) => tester.tap(_key('backButton')),
  ),
  FlowEdge(
    '/green-favourite',
    'go back',
    '/-favourite-green',
    (tester) => tester.tap(_key('backButton')),
  ),
  FlowEdge(
    '/blue-favourite',
    'go back',
    '/-favourite-blue',
    (tester) => tester.tap(_key('backButton')),
  ),
];
