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
// Six tests, because three contracts name tests in this file by their reported name: the bead's
// `dod[]` names the contract test and the small-viewport test, the epic's acceptance criteria A4
// and A5 name the two below them, and kapdroid-workspace-l67 names the last two. They assert the
// same screen through deliberately different instruments — the contract measures each gap
// against the token, A4 measures the two gaps against each other, the viewport test does rect
// arithmetic, and A5 hit-tests. No `group(...)`: a group would prefix every one of those names.
//
// The last two exist because a claim was resolving on a test NAME rather than on what the test
// asserted (kapdroid-workspace-1jy, -bl5). Both close a hole the four above genuinely leave:
//
//   · Centring. `alignedCenterX` in the contract asserts the three buttons agree with each
//     other, which three buttons flush against the left edge also do. Nothing measured them
//     against the viewport, which is what "centred" means.
//   · The token. A4 asserts the two gaps are equal — a symmetry claim — and compares one of them
//     to `Tokens.verticalGap`. Nothing tied the `24` declared in `home.layout.json` to that
//     token, so the contract file could drift into being the thing that decides the spacing.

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

  // A4. The contract asserts each gap equals the value the contract declares; this asserts the
  // two gaps equal each other, which is A4's claim itself rather than a consequence of the
  // contract file being right.
  //
  // What it does not do, despite what this comment used to say, is pin the literal in
  // `home.layout.json` to `Tokens` — it never reads that file. The last test in this file does
  // (kapdroid-workspace-bl5).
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
  //
  // This test and the rect arithmetic above are what actually carry "all three are visible
  // without scrolling". The contract's `visible` rule does walk the ancestor chain rather than
  // reading paint bounds (kapdroid-workspace-l08), but it recognises only the four `RenderClip*`
  // types and only total occlusion, and this screen's chain contains none of them: a `Column`
  // overflow clips through `RenderFlex` itself, which the walk does not look for. Measured at
  // 320x150 the contract passes with `blueButton` 42pt below the fold. So `visible` is the
  // weakest of the three instruments here, and the claim does not rest on it.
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

  // Centring, measured against the viewport rather than between the buttons. Every assertion
  // below names a viewport edge, so a column pushed to the left or floated to the top fails
  // here while `alignedCenterX` in the contract still passes.
  testWidgets('the three buttons are centred in the viewport', (
    WidgetTester tester,
  ) async {
    await _pumpAt(tester, _smallPhone);

    // Read the viewport back off the view rather than reusing `_smallPhone`. If the pump and
    // the assertion disagree about the size, the test should say so, not average the two.
    final Size viewport =
        tester.view.physicalSize / tester.view.devicePixelRatio;
    final Map<String, Placed> placed = resolve(tester, _keys);

    for (final Placed button in placed.values) {
      expect(
        button.centerX,
        closeTo(viewport.width / 2, _slack),
        reason:
            '$button is not horizontally centred in a ${viewport.width}pt '
            'viewport — three buttons flush left agree with each other too',
      );
    }

    // Not also asserted as equal margins: `left == width - right` is the same equation as
    // `centerX == width / 2` rearranged, so it can never fail on its own. Whether the centred
    // button also fits inside those edges is a different claim, and the small-viewport test
    // above already makes it.

    // Vertically the claim is about the stack, not about any one button: the block of three is
    // centred, so the space above the first equals the space below the last.
    final double blockTop = placed['redButton']!.top;
    final double blockBottom = placed['blueButton']!.bottom;
    expect(
      blockTop,
      closeTo(viewport.height - blockBottom, _slack),
      reason:
          'the block of three sits ${blockTop.toStringAsFixed(1)}pt below the '
          'top and ${(viewport.height - blockBottom).toStringAsFixed(1)}pt '
          'above the bottom of a ${viewport.height}pt viewport',
    );
  });

  // The gap itself, against the token that declares it — both pairs, and both places the value
  // is written down. A4 next door asserts the two gaps match each other; this asserts what they
  // match, which is the part the DoD claims and symmetry cannot give you.
  testWidgets('the gap between each pair is the declared token', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_harness());

    final Map<String, Placed> placed = resolve(tester, _keys);

    for (var i = 0; i < _keys.length - 1; i++) {
      final Placed above = placed[_keys[i]]!;
      final Placed below = placed[_keys[i + 1]]!;
      expect(
        below.top - above.bottom,
        closeTo(Tokens.verticalGap, _slack),
        reason:
            'the gap ${above.name}→${below.name} is '
            '${(below.top - above.bottom).toStringAsFixed(1)}pt, and '
            'Tokens.verticalGap declares ${Tokens.verticalGap}pt',
      );
    }

    // The contract file writes the same number out as a literal. Pin it to the token, or the
    // screen can be moved to a new token with `home.layout.json` still passing on the old one —
    // and the contract, not `Tokens`, becomes where the spacing is decided.
    final List<double> declared =
        LayoutContract.fromFile('test/design/home.layout.json').rules
            .where((Map<String, dynamic> rule) => rule.containsKey('gap'))
            .map(
              (Map<String, dynamic> rule) =>
                  ((rule['gap']! as Map<String, dynamic>)['value']! as num)
                      .toDouble(),
            )
            .toList();

    expect(
      declared,
      hasLength(_keys.length - 1),
      reason: 'one declared gap per pair, or a pair is spaced by nothing',
    );
    expect(
      declared,
      everyElement(closeTo(Tokens.verticalGap, _slack)),
      reason:
          'home.layout.json must declare the token, not a literal beside it',
    );
  });
}

/// Sub-pixel, because centring and a gap token are both exact arithmetic on a laid-out tree.
///
/// `home.layout.json` declares 1pt, which is the right slack for "these two agree" across a real
/// device's rounding. It is too much for "this is the middle" and for "this equals that constant"
/// — at 1pt a 320pt viewport can be off centre by a visible amount and still pass, and a gap
/// token could be changed from 24 to 25 with nothing to say so.
const double _slack = 0.01;

Future<void> _pumpAt(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(_harness());
}

Widget _harness() => MaterialApp(home: HomeScreen(onOpen: (_) {}));
