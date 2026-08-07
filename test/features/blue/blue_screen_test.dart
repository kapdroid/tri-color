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
