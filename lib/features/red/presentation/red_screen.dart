// The `/red` screen: the red surface token edge to edge, and the control that leaves it.
//
// The fill is a `ColoredBox` — not a `Container` carrying a box decoration, and not the
// Scaffold's own background colour. The acceptance suite reads `.color` off this widget to
// prove the three colour screens differ; a decoration hides that colour one object deeper, and
// a themed background exposes nothing at this node at all.
//
// The two keys are spelled as literals here, exactly as `integration_test/flows/tricolor.dart`
// spells them. They are contract strings shared with a suite that cannot import this file, so a
// constant would only make one half of the contract renameable in silence.

import 'package:flutter/material.dart';

import 'package:tricolor/theme/tokens.dart';

/// The `/red` route: a screen filled edge to edge with [Tokens.redSurface].
///
/// It knows nothing about how it was reached. The back control pops whatever route is on top,
/// so the same screen works under the app shell and under a test that pushed it onto a
/// throwaway route — and going back never grows the navigation stack, which a screen that
/// pushed home instead would do once per trip round home → colour → home.
class RedScreen extends StatelessWidget {
  /// Creates the red screen.
  const RedScreen({super.key});

  /// Paints the red surface over the whole body, with the way back on top of it.
  ///
  /// The [ColoredBox] sits outside the [SafeArea] so the colour runs under the status bar and
  /// the home indicator: "edge to edge" is the criterion, and a fill inset by the system
  /// padding would leave two grey bands.
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SizedBox.expand(
        child: ColoredBox(
          key: ValueKey<String>('redSurface'),
          color: Tokens.redSurface,
          child: SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              // Flutter's own back control: with no `onPressed` it calls
              // `Navigator.maybePop`, which is the pop this screen owes the flow graph's
              // `/red --[go back]--> /` edge. Writing that call by hand would restate what
              // the framework already does, and would lose the platform icon, the tooltip and
              // the localised label that come with it.
              child: BackButton(key: ValueKey<String>('backButton')),
            ),
          ),
        ),
      ),
    );
  }
}
