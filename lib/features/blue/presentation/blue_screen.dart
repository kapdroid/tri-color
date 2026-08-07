// The `/blue` screen: the blue surface token edge to edge, and a control that goes back.
//
// Under `presentation/` because that is where the gates look: `coverage_widget_layer` is scoped
// to `lib/**/presentation/**` and `widget-test-for-changed-widget` fires on the same glob. A
// screen anywhere else evades both silently.
//
// The colour is read from `Tokens` and never written here — `no-raw-design-values` fails a
// `Color(0xFF...)` added under `lib/`, and one token read by three screens is the only reason
// A2's "the three colours differ" can be answered by looking at one file.

import 'package:flutter/material.dart';
import 'package:tricolor/theme/tokens.dart';

/// The screen behind the `/blue` route, filled with [Tokens.blueSurface].
///
/// The fill is a [ColoredBox] keyed `blueSurface`, not a [Container] with a [BoxDecoration] and
/// not a themed `Scaffold.backgroundColor`. The acceptance suite reads `.color` off this widget
/// to prove the three colour screens differ, and neither alternative exposes one to read.
class BlueScreen extends StatelessWidget {
  /// Creates the blue screen.
  const BlueScreen({super.key});

  /// Fills the whole body with [Tokens.blueSurface] and centres the back control on it.
  ///
  /// The [Center] is load-bearing, not decoration: `Scaffold` lays its body out under *loose*
  /// constraints, so a [ColoredBox] with no child takes `constraints.smallest` and paints
  /// nothing at all. An [Align] with no size factors expands to the constraints it is given,
  /// which is what makes the fill edge to edge.
  ///
  /// The back control pops rather than navigating to home. Pushing home instead would grow the
  /// stack every time, so the acceptance walk home → colour → home three times would leave
  /// three dead routes underneath it. `Navigator.of(context).pop()` is also exactly what
  /// go_router's own `context.pop()` executes (PRJ-0001) — and go_router is not a dependency
  /// yet, being declared by the shell bead that adds it.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ColoredBox(
        key: const ValueKey<String>('blueSurface'),
        color: Tokens.blueSurface,
        child: Center(
          child: BackButton(
            key: const ValueKey<String>('backButton'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }
}
