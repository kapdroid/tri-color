// The `/green` screen: the green surface token edge to edge, and the way back.
//
// The fill is a `ColoredBox` rather than `Scaffold.backgroundColor` or a `Container` with a
// `BoxDecoration`. The acceptance suite reads `.color` off this widget to prove the three colour
// screens differ, and neither alternative puts a colour anywhere a `Finder` can reach.
//
// Every value comes from `Tokens`: `no-raw-design-values` scans added lines under `lib/**` and
// excludes only the theme directory, so a `Color(0xFF...)` here fails the gate. That is the
// point of the rule rather than an obstacle to it — one definition of green, in one file.

import 'package:flutter/material.dart';
import 'package:tricolor/theme/tokens.dart';

/// The screen behind the `/green` route: a full-bleed green surface with a back control.
///
/// Route-agnostic on purpose. It never names its own path and never constructs a route — the
/// route table belongs to the app shell (PRJ-0001) — so it can be pumped on its own in a widget
/// test while `lib/main.dart` is still the counter demo.
class GreenScreen extends StatelessWidget {
  /// Creates the green screen.
  const GreenScreen({super.key});

  /// Paints the green surface and the control that leaves it.
  ///
  /// Back pops rather than navigating to home. The acceptance flows walk home → colour → home
  /// three times over, and a push would leave a dead colour route under every pass and grow the
  /// stack forever. `Navigator.pop` rather than go_router's `context.pop`: go_router is not a
  /// dependency until the shell bead adds it, and popping the enclosing `Navigator` is what
  /// `context.pop` delegates to in any case.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ColoredBox(
        key: const ValueKey<String>('greenSurface'),
        color: Tokens.greenSurface,
        // `Align` with no size factors takes the biggest size its constraints allow, so the
        // `ColoredBox` above it is the full body rather than the size of one button. `SafeArea`
        // is inside the colour, not around it: the fill goes under the status bar, and only the
        // control is inset.
        child: SafeArea(
          child: Align(
            alignment: Alignment.topLeft,
            child: BackButton(
              key: const ValueKey<String>('backButton'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ),
    );
  }
}
