// The app shell under its own router: what it opens on, what each route resolves to, and that a
// colour route pops back to home.
//
// Replaces `test/widget_test.dart`, the stock counter smoke test, which drove a screen this bead
// deletes; the bead declares `allows_test_removal: true` for exactly that.
//
// Every `TricolorApp` here is built with a runtime `UniqueKey`, never `const TricolorApp()`. A
// const widget inside a const expression is folded at compile time and its constructor never
// runs, so the test proves less than it looks like while coverage may still count the line
// (kapdroid-workspace-23w). The key is what each pump is then found by, so it cannot decay into a
// coverage prop.
//
// The colour screens are found `byType` and the buttons `byKey`: the keys are contract strings
// shared with `integration_test/flows/tricolor.dart`, and a label finder would break on a copy
// change and pass when the wrong button moved.
//
// No `group(...)`: `dod[].evidence` names these tests by their reported name, and a group would
// prefix it.

import 'dart:async' show unawaited;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tricolor/app/app.dart';
import 'package:tricolor/app/routes.dart';
import 'package:tricolor/features/blue/presentation/blue_screen.dart';
import 'package:tricolor/features/green/presentation/green_screen.dart';
import 'package:tricolor/features/home/presentation/home_screen.dart';
import 'package:tricolor/features/red/presentation/red_screen.dart';
import 'package:tricolor/main.dart' as entrypoint;

/// One colour destination: the button on home that asks for it, the path it asks for, and the
/// screen the route table owes in return.
typedef _Colour = ({String button, String route, Type screen});

const List<_Colour> _colours = <_Colour>[
  (button: 'redButton', route: Routes.red, screen: RedScreen),
  (button: 'greenButton', route: Routes.green, screen: GreenScreen),
  (button: 'blueButton', route: Routes.blue, screen: BlueScreen),
];

void main() {
  testWidgets('the app opens on the home route', (WidgetTester tester) async {
    final Key app = UniqueKey();

    await tester.pumpWidget(TricolorApp(key: app));
    await tester.pumpAndSettle();

    expect(find.byKey(app), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    // The route, not just the screen: `Routes.home` is where the flow graph's root node is, and
    // an app that showed home from some other location would walk every edge from the wrong
    // place.
    expect(_routerOnHome(tester).state.matchedLocation, Routes.home);
  });

  testWidgets('each colour route resolves to its own screen', (
    WidgetTester tester,
  ) async {
    for (final _Colour colour in _colours) {
      // A fresh app per colour, keyed differently so the old one is unmounted rather than
      // updated: each route is resolved from home, not from wherever the previous one left off.
      await tester.pumpWidget(TricolorApp(key: UniqueKey()));
      await tester.pumpAndSettle();

      // Driven by the path itself rather than by tapping, because the claim is about the route
      // table: this route, that screen. What the buttons ask for is
      // `test/features/home/home_screen_test.dart`'s claim, and the two meet in
      // `popping a colour route returns to home` below.
      final GoRouter router = _routerOnHome(tester);
      // Not awaited: the future a push returns completes when the route pops, so awaiting it
      // here would wait for the back navigation this test never performs.
      unawaited(router.push<void>(colour.route));
      await tester.pumpAndSettle();

      expect(
        find.byType(colour.screen),
        findsOneWidget,
        reason: '${colour.route} must resolve to ${colour.screen}',
      );
      expect(
        router.state.matchedLocation,
        colour.route,
        reason: 'the top route is ${colour.route}',
      );
      // Nothing else answered: three routes wired to one screen, or wired across each other,
      // would each satisfy "a colour screen is showing".
      for (final _Colour other in _colours) {
        if (other.screen != colour.screen) {
          expect(find.byType(other.screen), findsNothing);
        }
      }
    }
  });

  testWidgets('popping a colour route returns to home', (
    WidgetTester tester,
  ) async {
    for (final _Colour colour in _colours) {
      await tester.pumpWidget(TricolorApp(key: UniqueKey()));
      await tester.pumpAndSettle();

      // Through the real affordances, exactly as the acceptance edges drive them: the home
      // button, then the colour screen's own `backButton`.
      await tester.tap(find.byKey(ValueKey<String>(colour.button)));
      await tester.pumpAndSettle();
      expect(find.byType(colour.screen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('backButton')));
      await tester.pumpAndSettle();

      // This is what says the shell pushes rather than replaces. `context.go` would leave the
      // colour route as the only entry on the stack, `Navigator.maybePop` would find nothing
      // beneath it and do nothing at all, and the colour screen would still be on screen here.
      expect(
        find.byType(colour.screen),
        findsNothing,
        reason:
            '${colour.route} must be off the stack — a screen that survives its own back '
            'button was reached by replacing the location instead of pushing onto it',
      );
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_routerOnHome(tester).state.matchedLocation, Routes.home);
    }
  });

  testWidgets('an unmatched location lands on a page that can get home', (
    WidgetTester tester,
  ) async {
    // A location no `GoRoute` matches. Nothing in the app navigates here and no flow edge ends
    // here — on the web it is one typo in the address bar, which is the only way a user reaches
    // it and the reason it needs a screen at all.
    const String unmatched = '/not-a-screen';

    await tester.pumpWidget(TricolorApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    // Held now rather than asked for after: `_routerOnHome` needs home mounted, and the point
    // of the next line is that it is about to stop being.
    final GoRouter router = _routerOnHome(tester);
    router.go(unmatched);
    await tester.pumpAndSettle();

    // It names the problem. Without an `errorBuilder` this is go_router's own error page: the
    // exception and a stack trace, with no `unmatchedLocation` on it and no way back.
    expect(
      find.byKey(const ValueKey<String>('unmatchedLocation')),
      findsOneWidget,
    );
    // The location itself, not just some error copy — `textContaining` rather than `text` so
    // the wording around it stays free to change.
    expect(find.textContaining(unmatched), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    // And it offers the way home, which is driven here rather than assumed: a button that named
    // home and did nothing would satisfy every assertion above.
    await tester.tap(find.byKey(const ValueKey<String>('goHomeButton')));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(_routerOnHome(tester).state.matchedLocation, Routes.home);
    // `go`, not `push`. Home replaced the location that matched nothing instead of stacking on
    // top of it, so there is nothing left to go back to — a push would leave the dead location
    // one back gesture away, which is the opposite of what this page is for.
    expect(router.canPop(), isFalse);
  });

  testWidgets('the route table declares exactly the Routes paths', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(TricolorApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    // The literal `path:` strings in `lib/app/app.dart`, read back off the built table. They are
    // literals so that the workspace's static readers can see them at all; this is what keeps
    // them one source of truth with `Routes` anyway. Renaming a constant, or adding a fifth
    // route with no constant behind it, fails here rather than on a device.
    final List<String> paths = _declaredPaths(
      _routerOnHome(tester).configuration.routes,
    );

    expect(paths, <String>[Routes.home, Routes.red, Routes.green, Routes.blue]);

    // What the recursion above buys, proved rather than described. This table is flat today, so
    // a reader that stopped at the top level would agree with the assertion above and go on
    // agreeing with it the moment the table stopped being flat — a nested route would be a
    // fifth path with no `Routes` constant behind it and nothing here would say so. These two
    // routes are a fixture, not routes of this app: they are never mounted and never reached.
    expect(
      _declaredPaths(<RouteBase>[
        GoRoute(
          path: '/parent',
          builder: _nothing,
          routes: <RouteBase>[GoRoute(path: 'child', builder: _nothing)],
        ),
      ]),
      <String>['/parent', 'child'],
    );
  });

  testWidgets('main() mounts the app the acceptance flows launch', (
    WidgetTester tester,
  ) async {
    // `integration_test/_ws/flow_runner.dart` launches the app by calling `main()` once per
    // edge and pumping. Nothing else in the widget suite goes through the entry point, so
    // without this a `main()` that mounted the wrong thing would surface only on a device.
    entrypoint.main();
    await tester.pumpAndSettle();

    expect(find.byType(TricolorApp), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}

/// Every path a route table declares, parents first and each route's children after it.
///
/// `configuration.routes` is a tree, not a list: a `RouteBase` carries its own `routes`, so
/// `whereType<GoRoute>()` over the top level alone reads a nested route as no route at all —
/// and the pin that uses this exists precisely to catch a path the `Routes` constants do not
/// have. `RouteBase.routesRecursively` is go_router's own walk of that tree; flattening it by
/// hand here would be a second implementation of it to keep in step with the first.
List<String> _declaredPaths(List<RouteBase> routes) =>
    RouteBase.routesRecursively(
      routes,
    ).whereType<GoRoute>().map((GoRoute route) => route.path).toList();

/// A builder for a route that exists only to be read, never to be shown.
///
/// `GoRoute` asserts that one of `builder`, `pageBuilder` or `redirect` is given, so the
/// nested-route fixture needs something; nothing ever mounts it.
Widget _nothing(BuildContext context, GoRouterState state) =>
    const SizedBox.shrink();

/// The mounted app's router, asked for through the home screen.
///
/// [GoRouter.of] needs a context below the app's router, and a pushed colour route takes home
/// off stage — so this is only callable while home is the screen showing. The returned router
/// is the app's for as long as it stays mounted, so a caller that needs it mid-navigation holds
/// on to it rather than asking again.
GoRouter _routerOnHome(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(HomeScreen)));
