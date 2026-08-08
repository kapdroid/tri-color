/// Layout contract assertions for widget tests.
///
/// The design half of the Definition of Done (DESIGN.md §10.2). A screenshot or a Figma node is
/// read **once, at plan time**, to author a contract; verification never touches the image.
/// This is what verifies it: walk the rendered element tree and assert the relationships.
///
/// Relational rather than absolute. `emailField` sits above `passwordField` is stable across
/// device size, text scale and pixel ratio — and it is what actually breaks. Two widgets a few
/// pixels apart from a Figma export is not.
///
/// What this does NOT check is appearance. A button in the right place with the wrong colour
/// passes here; that is the token layer's job (`no-raw-design-values`). Keeping the two
/// separate is deliberate — one is geometry and deterministic, the other is values and exact.
///
/// Copy into `test/design/` — see `stacks/flutter/design/README.md`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// One component's rendered geometry, resolved from its [Key].
class Placed {
  Placed(this.name, this.rect, {required this.clipped});

  final String name;
  final Rect rect;

  /// True when an ancestor clips this away. A widget can be in the tree, have a size, and
  /// still be invisible — `RenderFlex overflow` is the commonest real UI bug there is, and
  /// "is it in the tree" would call it fine.
  final bool clipped;

  double get top => rect.top;
  double get bottom => rect.bottom;
  double get left => rect.left;
  double get right => rect.right;
  double get centerX => rect.center.dx;
  double get centerY => rect.center.dy;

  @override
  String toString() =>
      '$name(${rect.left.toStringAsFixed(1)},'
      '${rect.top.toStringAsFixed(1)} ${rect.width.toStringAsFixed(1)}×'
      '${rect.height.toStringAsFixed(1)})';
}

/// Reads a contract emitted by `ws design contract <bead>`.
class LayoutContract {
  LayoutContract({
    required this.bead,
    required this.expect,
    required this.rules,
    this.tolerance = 1.0,
    this.viewport,
  });

  factory LayoutContract.fromJson(Map<String, dynamic> json) {
    final size = json['viewport'] as Map<String, dynamic>?;
    return LayoutContract(
      bead: json['bead'] as String? ?? '',
      expect: (json['expect'] as List<dynamic>? ?? const []).cast<String>(),
      rules: (json['layout'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>(),
      tolerance: (json['tolerance'] as num? ?? 1).toDouble(),
      viewport: size == null
          ? null
          : Size(
              (size['width'] as num).toDouble(),
              (size['height'] as num).toDouble(),
            ),
    );
  }

  factory LayoutContract.fromFile(String path) => LayoutContract.fromJson(
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>,
  );

  final String bead;
  final List<String> expect;
  final List<Map<String, dynamic>> rules;
  final double tolerance;

  /// The screen this contract is about, when it says.
  ///
  /// A layout rule is only worth anything at a size where it could fail. `visible` on a 192pt
  /// column is vacuous at the 800x600 default test view — nothing can be pushed off it — and
  /// the contract had no way to know or say which size it had been handed. So the strongest
  /// rule in the harness was silently inert in the one place it was invoked, and strengthening
  /// it changed nothing.
  ///
  /// Optional, because an existing contract that declares no size keeps working exactly as it
  /// did. Declaring one turns the size from an accident of whichever `pumpWidget` ran into a
  /// stated condition that is checked.
  final Size? viewport;
}

/// Resolve every component the contract names.
///
/// A missing key fails immediately and by name. The alternative — reporting a relationship
/// that could not be evaluated — reads as a layout problem when it is actually a missing
/// `Key`, and sends the implementer to the wrong file.
Map<String, Placed> resolve(WidgetTester tester, List<String> names) {
  // What the system paints over, in logical pixels. Read from the view rather than from a
  // `MediaQuery` in the tree, because a `SafeArea` *consumes* the padding on its way down — so
  // by the time it reaches a component the answer is zero, which is the opposite of what this
  // question needs.
  final view = tester.view;
  final chrome = EdgeInsets.fromViewPadding(
    view.padding,
    view.devicePixelRatio,
  );
  final placed = <String, Placed>{};
  final missing = <String>[];

  for (final name in names) {
    final finder = find.byKey(ValueKey<String>(name));
    if (finder.evaluate().isEmpty) {
      missing.add(name);
      continue;
    }
    final element = finder.evaluate().first;
    final box = element.renderObject as RenderBox?;
    if (box == null || !box.hasSize) {
      missing.add('$name (no size)');
      continue;
    }
    final topLeft = box.localToGlobal(Offset.zero);
    placed[name] = Placed(
      name,
      topLeft & box.size,
      clipped: _isClipped(box, topLeft & box.size, chrome),
    );
  }

  if (missing.isNotEmpty) {
    fail(
      'layout contract: no widget found for ${missing.join(', ')}.\n'
      'Components named in a contract need `key: ValueKey(\'<name>\')` — the same keys an '
      'acceptance flow uses to drive the UI.',
    );
  }
  return placed;
}

/// Whether anything cuts this rect off — wholly or in part.
///
/// Three things were wrong with the first version of this, and each let a real bug through.
///
/// **It asked for overlap, not containment.** A button half below a clip boundary overlapped
/// it, so it counted as visible. Half a button is not a visible button.
///
/// **It knew four `RenderClip*` types and nothing else** — while the doc comment on
/// `Placed.clipped` names `RenderFlex overflow` as "the commonest real UI bug there is". A
/// `Column` that overflows paints its last child past its own bounds; that child is exactly
/// what a layout contract exists to catch, and this walked straight past it.
///
/// **It never looked at the view.** Nothing painted below the bottom of the screen is visible,
/// whatever its ancestors say. On a 320x150 view the tricolor contract passed with a button
/// 42pt under the fold — found by a verifier reading the test, not by the contract.
bool _isClipped(RenderBox box, Rect rect, EdgeInsets chrome) {
  Rect? outermost;
  RenderObject? node = box.parent;

  while (node != null) {
    if (node is RenderBox && node.hasSize) {
      final bounds = node.localToGlobal(Offset.zero) & node.size;
      outermost = bounds;

      // A flex is not a clipper — Flutter paints the overflow and stripes it in debug — but a
      // child outside a flex's bounds IS the overflow bug, so it bounds this question in the
      // way that matters.
      final bounding =
          node is RenderClipRect ||
          node is RenderClipRRect ||
          node is RenderClipOval ||
          node is RenderClipPath ||
          node is RenderFlex;
      if (bounding && !_contains(bounds, rect)) return true;
    }
    node = node.parent;
  }

  // The outermost sized ancestor is the view, and it bounds everything whether or not it
  // clips. This is what the 320x150 case needed: a `Column` overflowing a small screen paints
  // its last button 42pt below the fold, and every ancestor in between is happy.
  //
  // Inset by the view's own padding, because "inside the view" is not the same question as
  // "a finger can reach it". A button drawn under the navigation bar is inside the view, is
  // unoccluded by any in-app widget, passes `hitTestable()`, and a driven `tester.tap()` on it
  // succeeds — while on a device the system bar takes the touch. Flutter's hit testing
  // resolves against the render tree and the view rect and never consults `MediaQuery.padding`,
  // so nothing in a widget test notices unless something asks.
  //
  // Costs nothing where there is no chrome: a test that sets no `FakeViewPadding` reports
  // `EdgeInsets.zero`, the inset is a no-op, and every existing contract keeps its exact
  // meaning. Which is the point — this had to be free, or it would be opt-in, and an opt-in
  // guard leaves the defect as the default.
  if (outermost == null) return false;
  return !_contains(chrome.deflateRect(outermost), rect);
}

/// Containment with the contract's own tolerance for floating point, not `Rect.contains`.
///
/// Sub-pixel rounding puts a full-bleed surface a hundredth of a point outside its parent
/// often enough that exact containment would report every one of them clipped.
bool _contains(Rect outer, Rect inner) =>
    inner.left >= outer.left - 0.01 &&
    inner.top >= outer.top - 0.01 &&
    inner.right <= outer.right + 0.01 &&
    inner.bottom <= outer.bottom + 0.01;

/// Assert every rule in the contract. Reports all failures, not the first.
///
/// An implementer that fixes one ordering problem only to be told about the next has been sent
/// round a loop the tool could have collapsed.
void assertContract(WidgetTester tester, LayoutContract contract) {
  // Before anything is measured. A contract asserted at a size it was not written for reports
  // on a layout nobody is shipping, and every rule in it is then about the wrong screen — the
  // failures it does not report being the point rather than the ones it does.
  final declared = contract.viewport;
  if (declared != null) {
    final actual = tester.view.physicalSize / tester.view.devicePixelRatio;
    if ((actual.width - declared.width).abs() > contract.tolerance ||
        (actual.height - declared.height).abs() > contract.tolerance) {
      fail(
        'layout contract ${contract.bead} declares a '
        '${declared.width.toStringAsFixed(0)}x${declared.height.toStringAsFixed(0)} viewport '
        'and was asserted at '
        '${actual.width.toStringAsFixed(0)}x${actual.height.toStringAsFixed(0)}.\n'
        'Rules such as `visible` cannot fail on a screen large enough to hold everything, so '
        'a contract checked at the wrong size passes for a reason unrelated to the layout.\n'
        'Pump at the declared size, or change the `viewport` the contract declares.',
      );
    }
  }

  final placed = resolve(tester, contract.expect);
  final failures = <String>[];

  for (final rule in contract.rules) {
    final problem = _check(rule, placed, contract.tolerance);
    if (problem != null) failures.add(problem);
  }

  if (failures.isNotEmpty) {
    fail(
      'layout contract ${contract.bead} — ${failures.length} violation(s):\n'
      '${failures.map((f) => '  · $f').join('\n')}\n'
      '\nPlacement only. Colour and type come from the token layer, not from here.',
    );
  }
}

String? _check(
  Map<String, dynamic> rule,
  Map<String, Placed> placed,
  double tolerance,
) {
  Placed? at(String key) => placed[rule[key] as String? ?? ''];

  if (rule.containsKey('order')) {
    final names = (rule['order'] as List<dynamic>).cast<String>();
    for (var i = 0; i < names.length - 1; i++) {
      final a = placed[names[i]]!;
      final b = placed[names[i + 1]]!;
      if (a.bottom > b.top + tolerance) {
        return 'order: ${a.name} should sit above ${b.name}, but '
            '${a.name} ends at ${a.bottom.toStringAsFixed(1)} and '
            '${b.name} starts at ${b.top.toStringAsFixed(1)}';
      }
    }
    return null;
  }

  if (rule.containsKey('visible')) {
    final names = (rule['visible'] as List<dynamic>).cast<String>();
    for (final name in names) {
      final widget = placed[name]!;
      if (widget.rect.width <= 0 || widget.rect.height <= 0) {
        return 'visible: ${widget.name} has zero size';
      }
      if (widget.clipped) {
        return 'visible: ${widget.name} is clipped out of view by an ancestor '
            '(this is what a RenderFlex overflow looks like from the outside)';
      }
    }
    return null;
  }

  if (rule.containsKey('alignedCenterX') ||
      rule.containsKey('alignedLeft') ||
      rule.containsKey('alignedRight')) {
    final key = rule.containsKey('alignedCenterX')
        ? 'alignedCenterX'
        : rule.containsKey('alignedLeft')
        ? 'alignedLeft'
        : 'alignedRight';
    final names = (rule[key] as List<dynamic>).cast<String>();
    double edge(Placed p) => key == 'alignedCenterX'
        ? p.centerX
        : key == 'alignedLeft'
        ? p.left
        : p.right;
    final first = placed[names.first]!;
    for (final name in names.skip(1)) {
      final other = placed[name]!;
      if ((edge(first) - edge(other)).abs() > tolerance) {
        return '$key: ${first.name} at ${edge(first).toStringAsFixed(1)} but '
            '${other.name} at ${edge(other).toStringAsFixed(1)}';
      }
    }
    return null;
  }

  if (rule.containsKey('gap')) {
    final gap = rule['gap'] as Map<String, dynamic>;
    final a = placed[gap['from'] as String]!;
    final b = placed[gap['to'] as String]!;
    final expected = (gap['value'] as num).toDouble();
    final slack = (gap['tolerance'] as num? ?? tolerance).toDouble();
    final actual = b.top - a.bottom;
    if ((actual - expected).abs() > slack) {
      return 'gap ${a.name}→${b.name}: expected $expected ±$slack, '
          'got ${actual.toStringAsFixed(1)}';
    }
    return null;
  }

  final relation = rule['relation'] as String?;
  final a = at('from');
  final b = at('to');
  if (relation == null || a == null || b == null) {
    return 'unreadable rule: $rule';
  }

  switch (relation) {
    case 'above':
      if (a.bottom > b.top + tolerance) {
        return 'above: ${a.name} ends at ${a.bottom.toStringAsFixed(1)}, '
            '${b.name} starts at ${b.top.toStringAsFixed(1)}';
      }
    case 'below':
      if (b.bottom > a.top + tolerance) {
        return 'below: ${a.name} starts at ${a.top.toStringAsFixed(1)}, '
            '${b.name} ends at ${b.bottom.toStringAsFixed(1)}';
      }
    case 'leftOf':
      if (a.right > b.left + tolerance) {
        return 'leftOf: ${a.name} ends at ${a.right.toStringAsFixed(1)}, '
            '${b.name} starts at ${b.left.toStringAsFixed(1)}';
      }
    case 'rightOf':
      if (b.right > a.left + tolerance) {
        return 'rightOf: ${a.name} starts at ${a.left.toStringAsFixed(1)}, '
            '${b.name} ends at ${b.right.toStringAsFixed(1)}';
      }
    case 'inside':
      if (!b.rect.inflate(tolerance).contains(a.rect.topLeft) ||
          !b.rect.inflate(tolerance).contains(a.rect.bottomRight)) {
        return 'inside: ${a.name} $a is not contained by ${b.name} $b';
      }
    case 'sameRow':
      if ((a.centerY - b.centerY).abs() > tolerance) {
        return 'sameRow: ${a.name} centre y ${a.centerY.toStringAsFixed(1)}, '
            '${b.name} ${b.centerY.toStringAsFixed(1)}';
      }
    case 'sameColumn':
      if ((a.centerX - b.centerX).abs() > tolerance) {
        return 'sameColumn: ${a.name} centre x ${a.centerX.toStringAsFixed(1)}, '
            '${b.name} ${b.centerX.toStringAsFixed(1)}';
      }
    default:
      return 'unknown relation "$relation"';
  }
  return null;
}
