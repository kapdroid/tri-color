// The route contract. These four strings are shared with the flow graph and the acceptance
// suite, and neither of those can tell you it broke without a device and an app that runs.
//
// No `group(...)`: `dod[].evidence` names these tests by their reported name, and a group would
// prefix it.

import 'package:flutter_test/flutter_test.dart';
import 'package:tricolor/app/routes.dart';

void main() {
  test('every route path is distinct and rooted at /', () {
    const paths = <String>[Routes.home, Routes.red, Routes.green, Routes.blue];

    expect(paths.toSet(), hasLength(paths.length));
    for (final path in paths) {
      expect(path, startsWith('/'));
    }
  });

  // Deliberately a change detector. `integration_test/flows/tricolor.dart` already declares six
  // edges between the node ids '/', '/red', '/green' and '/blue', and `flow_edge_coverage` is
  // ratchet-locked at 100. Renaming a constant here compiles, passes every widget test, and
  // fails only on a device — unless something pins the literals.
  test('the route paths are the flow graph node ids', () {
    expect(Routes.home, '/');
    expect(Routes.red, '/red');
    expect(Routes.green, '/green');
    expect(Routes.blue, '/blue');
  });
}
