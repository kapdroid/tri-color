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
// Why `context.push` and never `context.go`. `go` replaces the current location; `push` stacks it.
// Each colour screen ends in a bare `BackButton`, which calls `Navigator.maybePop`, so after a
// `go` there is nothing underneath to pop to: the pop silently does nothing, and the three
// `--[go back]--> /` edges fail on the emulator, on the last tier, after every screen has merged.
// `test/app/app_test.dart::popping a colour route returns to home` is what holds this.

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
