// The geometry half of home's Definition of Done. Placement only.
//
// Nothing here mentions a colour: appearance is exact and comes from `Tokens`, enforced on added
// lines by `no-raw-design-values`, while placement is relational and comes from the contract.
// Keeping the two apart is what lets this file survive a theme change.
//
// The contract harness is imported from `test/_ws/`, where `ws scaffold` delivers it, rather
// than copied into `test/design/`. A second editable copy of a shared harness is precisely what
// `scaffold-current` exists to prevent, and `test/_ws/**` is not this bead's to write.
//
// Four tests, because two contracts name tests in this file by their reported name: the bead's
// `dod[]` names the contract test and the small-viewport test, and the epic's acceptance
// criteria A4 and A5 name the two below them. They assert the same screen through deliberately
// different instruments — the contract measures each gap against the token, A4 measures the two
// gaps against each other, the viewport test does rect arithmetic, and A5 hit-tests. No
// `group(...)`: a group would prefix every one of those names.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tricolor/features/home/presentation/home_screen.dart';
import 'package:tricolor/theme/tokens.dart';

import '../_ws/layout_contract.dart';

const List<String> _keys = <String>['redButton', 'greenButton', 'blueButton'];

/// The smallest phone the epic commits to: all three buttons, no scrolling.
const Size _smallPhone = Size(320, 568);

void main() {
  testWidgets('home matches its layout contract', (WidgetTester tester) async {
    await tester.pumpWidget(_harness());

    final LayoutContract contract = LayoutContract.fromFile(
      'test/design/home.layout.json',
    );

    // Before trusting the contract, check it covers the screen. Every rule below names only
    // components from `expect`, so a contract that quietly lost `blueButton` would assert real
    // relationships between the two that remain and report a pass — the vacuous-contract
    // failure mode, and the one this file cannot detect from the inside.
    expect(
      contract.expect,
      _keys,
      reason: 'the contract must still cover all three buttons, in order',
    );

    assertContract(tester, contract);
  });

  // A4. The contract asserts each gap equals the token; this asserts the two gaps equal each
  // other and equal the token, which is the claim itself rather than a consequence of the
  // contract file being right. It also pins the literal in `home.layout.json` to `Tokens`:
  // change the token and this test still passes while the contract test fails, which points at
  // the file that actually went stale.
  testWidgets('stacks three buttons with equal gaps', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_harness());

    final Map<String, Placed> placed = resolve(tester, _keys);
    final double upper =
        placed['greenButton']!.top - placed['redButton']!.bottom;
    final double lower =
        placed['blueButton']!.top - placed['greenButton']!.bottom;

    expect(
      upper,
      closeTo(lower, 0.01),
      reason: 'the two gaps must be one token, not two values that agree today',
    );
    expect(upper, closeTo(Tokens.verticalGap, 0.01));
  });

  testWidgets('three buttons fit a small phone viewport without scrolling', (
    WidgetTester tester,
  ) async {
    await _pumpAt(tester, _smallPhone);

    for (final Placed button in resolve(tester, _keys).values) {
      expect(button.left, greaterThanOrEqualTo(0.0), reason: '$button');
      expect(button.top, greaterThanOrEqualTo(0.0), reason: '$button');
      expect(
        button.right,
        lessThanOrEqualTo(_smallPhone.width),
        reason: '$button runs off the right of a ${_smallPhone.width}pt screen',
      );
      expect(
        button.bottom,
        lessThanOrEqualTo(_smallPhone.height),
        reason:
            '$button falls below the fold of a ${_smallPhone.height}pt screen',
      );
    }

    expect(
      find.byType(Scrollable),
      findsNothing,
      reason:
          'a scrollable body would satisfy "all three are reachable" while '
          'failing "all three are visible without scrolling"',
    );
  });

  // A5. Fitting the viewport is arithmetic on rectangles; this asks the framework the question a
  // user asks, which is whether the button can actually be tapped where it is. A widget can be
  // laid out entirely on screen and still be covered by something painted over it.
  testWidgets('shows all three without scrolling', (WidgetTester tester) async {
    await _pumpAt(tester, _smallPhone);

    for (final String key in _keys) {
      expect(
        find.byKey(ValueKey<String>(key)).hitTestable(),
        findsOneWidget,
        reason: '$key is on screen but nothing can reach it',
      );
    }

    expect(find.byType(Scrollable), findsNothing);
  });
}

Future<void> _pumpAt(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(_harness());
}

Widget _harness() => MaterialApp(home: HomeScreen(onOpen: (_) {}));
