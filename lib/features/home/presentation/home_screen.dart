// Home: three buttons that each name a colour route, and nothing that decides how to get there.
//
// Why `onOpen` rather than `context.go(Routes.red)`. PRJ-0001 puts navigation in go_router, and
// go_router is not a dependency of this package yet: `pubspec.yaml` and `allows_new_deps:
// [go_router]` belong to the shell bead (`.8`), which is the bead that builds the route table.
// A screen importing a package this lane may not add would not compile at all. So the screen
// asks for a route, by the constant every other lane reads, and whatever built it performs the
// request — which is also what lets the bead's own requirement hold, that this screen is
// testable with no app shell, no router and no `main()`, none of which exist yet.
//
// The layout is deliberately not scrollable. `test/design/home.layout.json` pins the order, the
// centring and the two gaps; the small-viewport test pins that all three fit 320x568 with no
// `Scrollable` anywhere. A `Column` that overflows renders a clipped button, which is the single
// most likely way this screen ships broken.

import 'package:flutter/material.dart';
import 'package:tricolor/app/routes.dart';
import 'package:tricolor/theme/tokens.dart';

/// The home screen: one button per colour route, stacked with an equal gap between each pair.
///
/// The three buttons are keyed `redButton`, `greenButton` and `blueButton`, top to bottom. Those
/// names are frozen by the epic — the acceptance flows drive the screen by them and the layout
/// contract resolves them — so they are written out literally below rather than generated.
class HomeScreen extends StatelessWidget {
  /// Creates the home screen, which reports each tap through [onOpen] and navigates nowhere
  /// itself.
  const HomeScreen({required this.onOpen, super.key});

  /// Called with the route path the tapped button asks to open.
  ///
  /// Always one of `Routes.red`, `Routes.green` or `Routes.blue`. This screen requests a route;
  /// the widget that builds it decides what performing that request means.
  final ValueChanged<String> onOpen;

  /// Lays the three colour buttons out as one centred, unscrollable column.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ElevatedButton(
              key: const ValueKey<String>('redButton'),
              onPressed: () => onOpen(Routes.red),
              child: const Text('Red'),
            ),
            // Both gaps read the one token. Two literals that happen to agree today are two
            // things to keep in step forever, and A4 asserts they are equal.
            const SizedBox(height: Tokens.verticalGap),
            ElevatedButton(
              key: const ValueKey<String>('greenButton'),
              onPressed: () => onOpen(Routes.green),
              child: const Text('Green'),
            ),
            const SizedBox(height: Tokens.verticalGap),
            ElevatedButton(
              key: const ValueKey<String>('blueButton'),
              onPressed: () => onOpen(Routes.blue),
              child: const Text('Blue'),
            ),
          ],
        ),
      ),
    );
  }
}
