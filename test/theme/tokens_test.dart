// The token contract. Three surface colours and one gap, asserted here so that a change to any
// of them fails on this bead rather than in a screen bead that only imports them.
//
// No `group(...)`: `dod[].evidence` names these tests by their reported name, and a group would
// prefix it.

import 'package:flutter_test/flutter_test.dart';
import 'package:tricolor/theme/tokens.dart';

void main() {
  test('the three surface colours are pairwise different', () {
    expect(Tokens.redSurface, isNot(Tokens.greenSurface));
    expect(Tokens.greenSurface, isNot(Tokens.blueSurface));
    expect(Tokens.redSurface, isNot(Tokens.blueSurface));
  });

  // Pairwise difference alone is not enough for A2: `Color(0x00FF0000)` and `Color(0x0000FF00)`
  // differ and both render as nothing, so three "different" translucent tokens would leave the
  // three screens looking identical.
  test('every surface colour is fully opaque', () {
    expect(Tokens.redSurface.a, 1.0);
    expect(Tokens.greenSurface.a, 1.0);
    expect(Tokens.blueSurface.a, 1.0);
  });

  // A4 compares home's two gaps to each other, so a zero token satisfies it while putting the
  // buttons flush against one another. Only this test says the gap is a gap.
  test('the vertical gap is a positive space', () {
    expect(Tokens.verticalGap, greaterThan(0));
  });
}
