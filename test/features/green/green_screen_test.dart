// The green screen on its own, with no app shell. `lib/main.dart` is still the counter demo and
// the route table is the last bead in the epic, so a test that needed either could not run yet.
//
// The throwaway route underneath is a plain named-route map, not go_router. That is a harness,
// not the app's navigation: PRJ-0001 governs `lib/**`, and the dependency it calls for arrives
// on the shell bead. What this test pins is that the screen pops whatever pushed it, which is
// true of either mechanism.
//
// The two key strings are written out literally rather than shared with the screen through a
// constant. A shared constant renames in one edit and both sides go on agreeing — and these two
// names are frozen by the epic, so both sides pin them independently or neither does.
//
// No `group(...)`: `dod[].evidence` names these tests by their reported name, and a group would
// prefix it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tricolor/app/routes.dart';
import 'package:tricolor/features/green/presentation/green_screen.dart';
import 'package:tricolor/theme/tokens.dart';

void main() {
  testWidgets('the green screen fills the body with the green surface colour', (
    WidgetTester tester,
  ) async {
    // Keyed with a key made at run time, so the screen is really constructed here. A `const
    // GreenScreen()` inside a `const MaterialApp` is canonicalised by the compiler and its
    // constructor never runs, which left the screen's only construction site unexecuted
    // (kapdroid-workspace-23w). A `UniqueKey` cannot be folded into a constant.
    final Key screen = UniqueKey();
    await tester.pumpWidget(MaterialApp(home: GreenScreen(key: screen)));

    // Under that key, not merely somewhere in the tree: the surface has to belong to this
    // screen for its colour and its size to say anything about the screen. It also pins that
    // `GreenScreen` forwards the key it is given, which is how the app shell will address it.
    final Finder surface = find.descendant(
      of: find.byKey(screen),
      matching: find.byKey(const ValueKey<String>('greenSurface')),
    );
    expect(surface, findsOneWidget);
    expect(tester.widget<ColoredBox>(surface).color, Tokens.greenSurface);

    // Edge to edge, not merely present. A `ColoredBox` that shrink-wrapped its child would
    // still be found and would still hold the right colour while painting a button-sized patch.
    expect(tester.getSize(surface), tester.getSize(find.byType(Scaffold)));
  });

  testWidgets('the back control pops the green screen', (
    WidgetTester tester,
  ) async {
    final _Pops observer = _Pops();
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: Routes.home,
        navigatorObservers: <NavigatorObserver>[observer],
        routes: <String, WidgetBuilder>{
          Routes.home: (BuildContext context) => Scaffold(
            body: TextButton(
              key: const ValueKey<String>('underneath'),
              onPressed: () => Navigator.of(context).pushNamed(Routes.green),
              child: const Text('underneath'),
            ),
          ),
          Routes.green: (BuildContext context) => const GreenScreen(),
        },
      ),
    );

    await tester.tap(find.byKey(const ValueKey<String>('underneath')));
    await tester.pumpAndSettle();
    expect(find.byType(GreenScreen), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('backButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('underneath')), findsOneWidget);

    // Popped, and popped once. Arriving back at the throwaway route is also what pushing home
    // on top of the green screen looks like from the outside, and that is the one this screen
    // must not do — it is how the acceptance walk ends up three dead routes deep.
    expect(observer.popped, <String>[Routes.green]);
  });
}

/// Records the name of every route popped, so that going back can be told from pushing home.
class _Pops extends NavigatorObserver {
  final List<String> popped = <String>[];

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    popped.add(route.settings.name ?? '');
  }
}
