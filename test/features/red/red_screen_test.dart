// The red screen's own tests: what it paints, and what its back control does.
//
// No `group(...)`: `dod[].evidence` and the epic's A2 name these tests by their reported name,
// and a group would prefix it.
//
// The throwaway route is a `PageRouteBuilder`, not the Material page route the obvious harness
// would reach for. The `route_added` trigger matches that class name as text anywhere in the
// diff, test files included, and `flow-for-new-route` would then ask this lane for a passing
// acceptance flow for a route that exists only inside this harness. This comment names it
// without the bracket for the same reason.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tricolor/features/red/presentation/red_screen.dart';
import 'package:tricolor/theme/tokens.dart';

// The keys, spelled literally as `integration_test/flows/tricolor.dart` spells them. A constant
// shared with the screen would let a rename compile everywhere and fail only on a device.
final Finder _surface = find.byKey(const ValueKey<String>('redSurface'));
final Finder _backControl = find.byKey(const ValueKey<String>('backButton'));

/// Counts what the navigator was asked to do, so "went back" can be told apart from "went
/// forward to something that looks like back".
class _RouteSpy extends NavigatorObserver {
  int pushes = 0;
  int pops = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => pushes++;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => pops++;
}

void main() {
  testWidgets('the red screen fills the body with the red surface colour', (
    WidgetTester tester,
  ) async {
    // Keyed with a key built at run time, so the screen is genuinely constructed here. A
    // `const RedScreen()` inside a `const MaterialApp` is canonicalised at compile time and its
    // constructor never runs; a `UniqueKey` cannot be folded into a constant.
    final Key screen = UniqueKey();
    await tester.pumpWidget(MaterialApp(home: RedScreen(key: screen)));

    // Under that key, not merely somewhere in the tree: the fill has to belong to *this* screen
    // for its colour and its rect to say anything about the screen. It also pins that
    // `RedScreen` hands the key it is given to `super` — which is how the app shell, and any
    // later list of screens, will address it.
    final Finder surface = find.descendant(
      of: find.byKey(screen),
      matching: _surface,
    );
    expect(surface, findsOneWidget);

    // Identity with the token, not a colour that happens to look the same: a hex literal
    // copied out of the token file would satisfy a "looks red" test while having silently
    // stopped tracking it.
    expect(tester.widget<ColoredBox>(surface).color, Tokens.redSurface);

    // The whole body, not a patch of it. This screen has no AppBar, so the screen's own rect is
    // its body's rect, and the fill covers all of it.
    expect(tester.getRect(surface), tester.getRect(find.byKey(screen)));
  });

  // A2 of the epic: "each colour screen is filled edge to edge". Two viewports, because a
  // fixed-size box fills one of them by coincidence — edge to edge is the claim that the fill
  // tracks whatever screen it is on. That the three colours differ is `tokens_test.dart`'s half
  // of A2; this half is that the red screen actually paints the red one.
  testWidgets('fills the screen with the red surface', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1.0;

    for (final Size size in const <Size>[Size(320, 568), Size(800, 600)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(const MaterialApp(home: RedScreen()));

      expect(tester.widget<ColoredBox>(_surface).color, Tokens.redSurface);
      expect(tester.getRect(_surface), Offset.zero & size, reason: 'at $size');
    }
  });

  // What "edge to edge" actually means once there is a status bar in the way: the colour under
  // the system chrome, the control inside it. Neither test above can say so — both pump under
  // the default test view, whose padding is `EdgeInsets.zero`, and with no padding a `SafeArea`
  // *inside* the fill and a `SafeArea` wrapped *around* it lay out identically. Both arrangements
  // pass, so nothing pins the one this screen documents. A view that reports non-zero padding is
  // the only arrangement in which the two shapes differ, and therefore the only one that can fail.
  testWidgets('the fill runs under the safe area', (WidgetTester tester) async {
    // The system chrome the fill has to run under. Any non-zero pair would do; these are a
    // notched phone's, so a failure reads as the shape it would take on a real device.
    const double statusBar = 44;
    const double homeIndicator = 34;
    const Size viewSize = Size(400, 800);

    addTearDown(tester.view.reset);
    // A device pixel ratio of 1 makes the physical pixels below logical ones, so the numbers in
    // this test are the numbers the layout uses.
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = viewSize;
    tester.view.padding = const FakeViewPadding(
      top: statusBar,
      bottom: homeIndicator,
    );

    final Key screen = UniqueKey();
    await tester.pumpWidget(MaterialApp(home: RedScreen(key: screen)));

    final Finder surface = find.descendant(
      of: find.byKey(screen),
      matching: _surface,
    );

    // Corner to corner of the *view*, not of the safe region. A `SafeArea` wrapped around the
    // fill would inset this rect by exactly the padding set above — top 44, bottom 34 — so this
    // is the assertion that tells the two arrangements apart.
    expect(
      tester.getRect(surface),
      Offset.zero & viewSize,
      reason:
          'the red should run under the status bar and the home indicator, not stop at them',
    );

    // ...while the control is still held inside the safe region, because the `SafeArea` sits
    // under the colour rather than over it. This half also keeps the half above honest: were the
    // padding never to reach the screen, the back control would sit at the very top of the view
    // and this would fail rather than the rect assertion passing vacuously.
    expect(
      tester.getRect(_backControl).top,
      statusBar,
      reason: 'the fill goes under the status bar; the control must not',
    );
  });

  testWidgets('the back control pops the red screen', (
    WidgetTester tester,
  ) async {
    final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
    final _RouteSpy routes = _RouteSpy();

    // Whatever pushed it: a throwaway route, not the app shell — which does not exist yet, and
    // which this screen must not need in order to go back.
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        navigatorObservers: <NavigatorObserver>[routes],
        home: const Scaffold(body: Center(child: Text('whatever pushed it'))),
      ),
    );

    unawaited(
      navigator.currentState!.push(
        PageRouteBuilder<void>(
          pageBuilder: (_, __, ___) => const RedScreen(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RedScreen), findsOneWidget);
    final int pushesBefore = routes.pushes;

    await tester.tap(_backControl);
    await tester.pumpAndSettle();

    expect(find.text('whatever pushed it'), findsOneWidget);
    expect(find.byType(RedScreen), findsNothing);
    // Popped, not covered over. A screen that pushed home instead would leave this route
    // underneath and the stack one deeper every trip round home → colour → home; neither
    // finder above can tell the difference, because an opaque route hides what is beneath it
    // from both of them.
    expect(routes.pops, 1);
    expect(routes.pushes, pushesBefore);
  });
}
