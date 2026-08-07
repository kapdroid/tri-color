// The app shell: one `MaterialApp`, one `GoRouter`, and the four-entry route table PRJ-0001
// settled on. The screens are built elsewhere and know nothing about routing; `lib/main.dart`
// only starts this.
//
// Why the `path:` strings are literals rather than `Routes.red`. The workspace reads this table
// statically — `screen_flow_coverage` and `no-unmapped-affordance` both parse `GoRoute(path: '…')`
// out of the source — and a constant reference reads as no route at all: the route set comes back
// empty, and an empty set is *omitted* rather than failed, so six already-landed acceptance edges
// would stop being measured with nothing to say so. PRJ-0001 says literal `path:` strings for
// exactly this reason. The one source of truth is kept by `test/app/app_test.dart`, which asserts
// every literal here equals its `Routes` constant, so drift fails a test on this lane instead of
// six flows on a device. Everything that is not a `path:` — `initialLocation` here, the route each
// button asks for in `HomeScreen` — reads the constant.
//
// Why `context.push` and never `context.go` out of home. `go` replaces the current location;
// `push` stacks it. Every colour screen leaves by popping the enclosing `Navigator` and by
// nothing else — red's `BackButton` is bare, so pressing it calls `Navigator.maybePop`, while
// green's and blue's pass `onPressed: () => Navigator.of(context).pop()`. Three screens, one
// mechanism, spelled two ways. So after a `go` there is nothing underneath for any of them to
// return to, and the three `--[go back]--> /` edges fail on the emulator, on the last tier,
// after every screen has merged. `test/app/app_test.dart::popping a colour route returns to
// home` is what holds this.
//
// The one place that does `go` is `errorBuilder`, and for the same reason read the other way
// round: an unmatched location has nothing beneath it either, so the way home has to replace it
// rather than stack on it — a push would leave the dead location one back gesture away.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tricolor/app/routes.dart';
import 'package:tricolor/features/blue/presentation/blue_screen.dart';
import 'package:tricolor/features/green/presentation/green_screen.dart';
import 'package:tricolor/features/home/presentation/home_screen.dart';
import 'package:tricolor/features/red/presentation/red_screen.dart';

/// The tricolor app: the home screen over the three colour routes, navigated by go_router.
///
/// Stateful only to own the [GoRouter] for the lifetime of one mounted app. A router built in
/// `build` is rebuilt on every frame and takes the navigation stack with it, and one held in a
/// top-level variable is shared by every test in the process — neither is a property this app
/// can afford, because the back control on each colour screen pops a stack that has to survive.
class TricolorApp extends StatefulWidget {
  /// Creates the app shell. The route table is built once, with the state.
  const TricolorApp({super.key});

  /// Creates the state that owns this app's router.
  @override
  State<TricolorApp> createState() => _TricolorAppState();
}

class _TricolorAppState extends State<TricolorApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: Routes.home,
    // Everything the table below does not match. No affordance in the app leads here, so this
    // is reached exactly one way: a location typed into a web address bar. Without an
    // `errorBuilder` go_router renders its own error page — an exception and a stack trace,
    // with nothing on it that gets the user back into the app.
    errorBuilder: (BuildContext context, GoRouterState state) =>
        _UnmatchedLocationScreen(
          location: state.uri.toString(),
          onGoHome: () => context.go(Routes.home),
        ),
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) => HomeScreen(
          // `push`, never `go`: the colour screens pop back, and `go` would leave nothing
          // beneath them to pop to. See the note at the top of this file.
          onOpen: (String route) => context.push<void>(route),
        ),
      ),
      GoRoute(
        path: '/red',
        builder: (BuildContext context, GoRouterState state) =>
            const RedScreen(),
      ),
      GoRoute(
        path: '/green',
        builder: (BuildContext context, GoRouterState state) =>
            const GreenScreen(),
      ),
      GoRoute(
        path: '/blue',
        builder: (BuildContext context, GoRouterState state) =>
            const BlueScreen(),
      ),
    ],
  );

  /// Disposes the router with the app that owns it.
  ///
  /// A [GoRouter] is a [Listenable] holding a delegate and a route information provider; the
  /// widget test suite mounts and unmounts this app several times per run, and a router left
  /// behind each time is a listener still attached to a tree that no longer exists.
  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  /// Builds the one [MaterialApp] this app has, driven by the route table above.
  ///
  /// `MaterialApp.router`, not `MaterialApp(home: …)`: the router owns the navigator, which is
  /// what makes a pushed colour route something the back control can pop.
  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(routerConfig: _router);
}

/// What an unmatched location gets instead of go_router's default error page: the location that
/// matched nothing, said plainly, and one control that leaves it.
///
/// Private, and not under `lib/features/**/presentation/`, because it is not a screen of the
/// app: it has no route, no affordance leads to it, and it is not a node of the flow graph. It
/// belongs to the router that builds it, and `test/app/app_test.dart::an unmatched location
/// lands on a page that can get home` is what reaches it.
///
/// Keyed rather than found by its copy — `unmatchedLocation` and `goHomeButton` — so the
/// wording can change without changing what the test is about.
class _UnmatchedLocationScreen extends StatelessWidget {
  /// Creates the page for [location], with [onGoHome] as the way out of it.
  const _UnmatchedLocationScreen({
    required this.location,
    required this.onGoHome,
  });

  /// The location the user asked for, which no route in the table matches.
  ///
  /// Shown as written. A page that said only "not found" would leave a user on the web with no
  /// idea which of the address they typed was wrong.
  final String location;

  /// Called when the user takes the way home.
  ///
  /// The router decides what going home means; this page only offers it. That is what keeps the
  /// `go`-versus-`push` choice in one place, next to the table it is a consequence of.
  final VoidCallback onGoHome;

  /// Names the location that matched nothing, and offers home under it.
  ///
  /// No spacing, colour or type is set here: `no-raw-design-values` fails a literal added under
  /// `lib/`, and there is no token this page needs that the theme does not already give it.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'No screen at $location',
              key: const ValueKey<String>('unmatchedLocation'),
            ),
            ElevatedButton(
              key: const ValueKey<String>('goHomeButton'),
              onPressed: onGoHome,
              child: const Text('Go home'),
            ),
          ],
        ),
      ),
    );
  }
}
