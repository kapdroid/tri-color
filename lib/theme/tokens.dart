// The design values every screen reads and none of them writes.
//
// They live here and only here because `no-raw-design-values` excludes `lib/**/theme/**` and
// `lib/**/tokens*.dart` and nothing else under `lib/`: a `Color(0xFF...)` or a bare
// `SizedBox(height: 24)` added to a screen file fails the gate. Importing this file is not
// touching it, so the four screen lanes stay independent of each other.

import 'package:flutter/painting.dart' show Color;

/// The colour and spacing tokens of the tricolor app.
///
/// A namespace rather than a type, declared the way the Flutter SDK declares `Colors` and
/// `Icons`: `abstract final class` cannot be instantiated, extended, implemented or mixed in,
/// so there is no way to end up with a second set of these values.
abstract final class Tokens {
  /// Fills the `/red` screen, edge to edge.
  static const Color redSurface = Color(0xFFD32F2F);

  /// Fills the `/green` screen, edge to edge.
  static const Color greenSurface = Color(0xFF388E3C);

  /// Fills the `/blue` screen, edge to edge.
  static const Color blueSurface = Color(0xFF1976D2);

  /// The vertical space between two stacked controls, in logical pixels.
  ///
  /// One value, not one per gap. A4 asserts that home's two button gaps are equal, and that
  /// holds by construction only while both gaps read this single token; two literals that
  /// happen to agree today are two things to keep in step forever.
  static const double verticalGap = 24;
}
