// The blue screen's own tests: the fill, and the back control.
//
// Neither test boots the app shell — it does not exist yet, and a screen that can only be
// tested through the real route table is a screen whose bead cannot run as its own lane. The
// second test builds a two-route throwaway table instead, so "goes back to whatever pushed it"
// is asserted against something this file owns rather than against home.
//
// No `group(...)`: `dod[].evidence` names these tests by their reported name, and a group would
// prefix it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tricolor/app/routes.dart';
import 'package:tricolor/features/blue/presentation/blue_screen.dart';
import 'package:tricolor/theme/tokens.dart';

// The keys the epic froze, written as literals rather than read off the widget: a test that
// asks the screen what its key is passes whatever the screen answers, and these three strings
// have to mean the same thing here, in `integration_test/flows/tricolor.dart` and on the shell.
final Finder _surface = find.byKey(const ValueKey<String>('blueSurface'));
final Finder _back = find.byKey(const ValueKey<String>('backButton'));

// What sits underneath the blue screen in the second test. Any widget would do; a findable one
// is what makes "back went *there*" different from "back went somewhere".
const String _underneath = 'the route that pushed blue';

void main() {
  testWidgets('the blue screen fills the body with the blue surface colour', (
    tester,
  ) async {
    // Built with a key made at run time, and so *not* `const BlueScreen()`. Two reasons, and
    // both matter. The key is what the rect assertion below measures against: the fill has to
    // cover the screen this test put on stage, and `find.byType` would happily measure a
    // different instance if one ever appeared. And `const` is not free here — Dart canonicalises
    // a const invocation at compile time, so a const-folded construction site never runs the
    // constructor at all and its coverage reads as executed or not depending on the run
    // (kapdroid-workspace-23w). A key the compiler cannot fold makes the construction real.
    final Key screen = UniqueKey();
    await tester.pumpWidget(MaterialApp(home: BlueScreen(key: screen)));

    // `.color` off the ColoredBox is what the acceptance suite reads to tell the three screens
    // apart, so it is what this asserts. A Container with a BoxDecoration would already have
    // failed at the finder.
    expect(tester.widget<ColoredBox>(_surface).color, Tokens.blueSurface);

    // Edge to edge, not merely present: a ColoredBox that shrink-wrapped its child would still
    // be found and would still have the right colour while painting a 48×48 square.
    expect(
      tester.getRect(_surface),
      tester.getRect(find.byKey(screen)),
      reason: 'the fill should cover the whole screen, corner to corner',
    );
  });

  // Edge to edge once there is system chrome in the way. The test above cannot speak to it: it
  // pumps under the default test view, whose padding is `EdgeInsets.zero`, so the fill's rect
  // and the screen's rect coincide whether the colour runs under the status bar or is inset out
  // of it. Both arrangements pass there, which is to say neither is pinned. A view that reports
  // real padding is the only arrangement in which the two differ.
  //
  // Unlike red and green, this screen wraps nothing in a `SafeArea` — its control is centred and
  // so is never near the chrome — so there is no inset content here to assert against, and this
  // test deliberately does not pin where the control lands. The MediaQuery assertion takes that
  // job instead: without it a view reporting no padding would make the rect below true under
  // either arrangement, and the test would be the same do-nothing it was written to replace.
  testWidgets('the fill runs under the safe area', (tester) async {
    // Any non-zero padding would do; these are a notched phone's, so a failure reads as the
    // shape it would take on a device.
    const statusBar = 44.0;
    const homeIndicator = 34.0;
    const viewSize = Size(400, 800);

    addTearDown(tester.view.reset);
    // Ratio 1, so the physical pixels below are the logical ones the layout works in.
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = viewSize;
    tester.view.padding = const FakeViewPadding(
      top: statusBar,
      bottom: homeIndicator,
    );

    final screen = UniqueKey();
    await tester.pumpWidget(MaterialApp(home: BlueScreen(key: screen)));

    final surface = find.descendant(of: find.byKey(screen), matching: _surface);

    // The chrome really did reach the screen. Everything this test claims is about what the
    // fill does with system padding, and a view that reports none has nothing to claim.
    expect(
      MediaQuery.of(tester.element(surface)).padding,
      const EdgeInsets.only(top: statusBar, bottom: homeIndicator),
      reason:
          'without real padding the assertion below holds under either arrangement',
    );

    // Corner to corner of the *view*, chrome bands included. A `SafeArea` anywhere above this
    // `ColoredBox` would inset the rect by exactly that padding, and that is the single
    // difference between the arrangement this screen documents and the one it does not.
    expect(
      tester.getRect(surface),
      Offset.zero & viewSize,
      reason:
          'the blue should run under the status bar and the home indicator, not stop at them',
    );
  });

  testWidgets('the back control pops the blue screen', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: const Scaffold(body: Center(child: Text(_underneath))),
        routes: <String, WidgetBuilder>{
          Routes.blue: (context) => const BlueScreen(),
        },
      ),
    );

    navigator.currentState!.pushNamed<void>(Routes.blue);
    await tester.pumpAndSettle();
    expect(_back, findsOneWidget, reason: 'the screen under test should be up');

    await tester.tap(_back);
    await tester.pumpAndSettle();

    expect(find.text(_underneath), findsOneWidget);
    expect(find.byType(BlueScreen), findsNothing);

    // Popped, not pushed. Covering the blue screen with a new route to home would satisfy both
    // assertions above and leave a dead route on the stack every time; only the depth says
    // which of the two happened.
    expect(
      navigator.currentState!.canPop(),
      isFalse,
      reason: 'back should pop the blue route, not push another one over it',
    );
  });
}
