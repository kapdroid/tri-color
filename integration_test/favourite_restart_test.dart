// The one acceptance test in this project where order is the point.
//
// Everything else about the favourite is an edge of the flow graph, and the graph exists to make
// each edge independent: every edge is walked from the root, so no edge's result depends on
// another edge having run first. This test is the opposite by design — choose, then relaunch,
// then look — and that is exactly why it is a separate file with its own `main()` rather than an
// edge. ADR-0006 carves it out in those words: "a flow where order matters is a separate,
// deliberate test, not the default."
//
// It declares no `FlowEdge`, so `flow_edge_coverage`'s denominator does not move. It adds a
// claim, not a screen.
//
// WHAT IT PROVES, AND WHAT IT DOES NOT
//
// A4, exactly as the epic words it: the favourite survives a second call to `main()` against a
// fresh widget tree, within one process. It does not prove the value outlives the OS process —
// nothing in this workspace's acceptance tier can, because the tier is one process. That half is
// A5, scripted by hand at the human gate: install, mark green, force-stop from the task switcher,
// relaunch.
//
// WHY IT IS DRIVEN ENTIRELY THROUGH THE UI
//
// No storage package is imported here, and none may be. Reading the store directly would make
// this test a second unit test of the store — which `test/features/favourite/favourite_store_test
// .dart` already is, in an environment where a fake can be handed in. What is unproven without
// the UI is that the app ASKS the store on startup and shows what it gets back, and only a tap
// and a relaunch can say so. Importing no storage also means this file compiles against today's
// `main`, where no store exists at all: it fails on the tap that reaches for a control nobody has
// built, on the device, which is a red test rather than a build error.
//
// Green rather than red or blue: whatever a previous run of the suite left behind, the flow
// graph's last marking edge leaves the favourite on blue, so marking green here is always a real
// change of favourite rather than a tap on a control that already shows the mark.

import 'package:flutter/widgets.dart' show SizedBox, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tricolor/main.dart' as app;

/// The keys `integration_test/flows/favourite.dart` freezes, read here by the same spelling.
Finder _key(String name) => find.byKey(ValueKey<String>(name));

/// Runs the relaunch test.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the favourite chosen before a relaunch is the one shown after it', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();

    await tester.tap(_key('greenButton'));
    await tester.pumpAndSettle();
    await tester.tap(_key('favouriteButton'));
    await tester.pumpAndSettle();

    // The relaunch. Emptying the tree first is what makes the second `main()` a launch rather
    // than a rebuild: `runApp(const TricolorApp())` twice hands the framework a widget that can
    // update the mounted one, so the element — and every piece of state hanging off it,
    // including the favourite it is meant to have forgotten — is kept. A different root widget
    // in between cannot be updated into, so the second `main()` builds the app from nothing and
    // has to ask for the favourite again.
    await tester.pumpWidget(const SizedBox());
    app.main();
    await tester.pumpAndSettle();

    expect(_markUnder('greenButton'), findsOneWidget);
  });
}

/// The mark inside the control for the colour it belongs to — home's own green button here.
///
/// Asserting the mark's parent rather than its mere presence is what makes this test about
/// *which* colour came back. A relaunched app that remembered "something" and marked red would
/// satisfy `findsOneWidget` on the mark alone.
Finder _markUnder(String button) =>
    find.descendant(of: _key(button), matching: _key('favouriteMark'));
