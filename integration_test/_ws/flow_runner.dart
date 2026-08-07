// The app as a flow graph, and the graph as the e2e suite. See ADR-0006.
//
// A project declares nodes (states a user can tell apart) and edges (things they can do from
// one). This walks every edge once, from the root, and emits one `testWidgets` per edge — so
// the standard JSON reporter records each edge's outcome and nothing new has to parse it.
//
// PROTECTED-WRITE. Lives in the pack rather than in each project for the same reason
// `layout_contract.dart` does: a copy in every project drifts, and then the metric means
// something different in each one.
//
//     import 'package:flutter_test/flutter_test.dart';
//     import 'flow_runner.dart';
//     import 'package:myapp/main.dart' as app;
//
//     void main() => runFlowGraph(
//           FlowGraph(
//             root: '/',
//             nodes: [
//               FlowNode('/', looksLike: (t) => expect(find.byKey(homeKey), findsOneWidget)),
//               FlowNode('/red', looksLike: (t) => expectFilled(t, Colors.red)),
//             ],
//             edges: [
//               FlowEdge('/', 'tap the red button', '/red',
//                   (t) => t.tap(find.byKey(const Key('red-button')))),
//               FlowEdge('/red', 'back', '/', (t) => t.pageBack()),
//             ],
//           ),
//           launch: app.main,
//         );

import 'dart:collection';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// What a node looks like when you have arrived at it. Failing this is how a wrong
/// destination is caught — the edge claims where it lands, and this is what checks the claim.
typedef Arrival = Future<void> Function(WidgetTester tester);

/// Something a user can do. Performing it should move the app along its edge.
typedef Action = Future<void> Function(WidgetTester tester);

class FlowNode {
  const FlowNode(this.id, {this.looksLike});

  /// A state the user can tell apart. `/cart` and `/cart-empty` are two nodes, not one node
  /// with two moods, because what you can *do* from them differs.
  final String id;

  /// Absent means this node cannot be told apart from any other, so an edge landing here
  /// proves only that nothing threw. `runFlowGraph` says so rather than implying otherwise.
  final Arrival? looksLike;
}

class FlowEdge {
  const FlowEdge(this.from, this.does, this.to, this.action);

  final String from;

  /// In the user's words — it becomes the test name, and that is what a DoD claim cites.
  final String does;

  final String to;
  final Action action;

  /// Deterministic, because a `dod[].evidence` string names it. Changing this shape breaks
  /// every claim that cites an edge.
  String get testName => 'flow: $from --[$does]--> $to';
}

class FlowGraph {
  FlowGraph({required this.root, required this.nodes, required this.edges});

  final String root;
  final List<FlowNode> nodes;
  final List<FlowEdge> edges;

  FlowNode? node(String id) {
    for (final n in nodes) {
      if (n.id == id) return n;
    }
    return null;
  }

  /// Edges leaving a node, in declaration order so a run is reproducible.
  List<FlowEdge> from(String id) => edges.where((e) => e.from == id).toList();

  /// The fewest edges from [root] to [target], or null when it cannot be reached.
  ///
  /// Breadth-first, so the path is shortest by edge count. Shortest is not always the
  /// *interesting* route — an alternate way in is a real flow that this will not exercise,
  /// which is why unreached nodes and unwalked edges are reported rather than assumed.
  List<FlowEdge>? pathTo(String target) {
    if (target == root) return const [];
    final seen = <String>{root};
    final queue = Queue<List<FlowEdge>>()..add(const []);
    while (queue.isNotEmpty) {
      final path = queue.removeFirst();
      final at = path.isEmpty ? root : path.last.to;
      for (final edge in from(at)) {
        if (!seen.add(edge.to)) continue;
        final next = [...path, edge];
        if (edge.to == target) return next;
        queue.add(next);
      }
    }
    return null;
  }

  /// Problems with the graph itself, as opposed to with the app.
  ///
  /// Reported before any test runs: a graph that names a node it never declares would
  /// otherwise fail as a mysterious arrival check, and an unreachable node would simply be
  /// skipped — silently shrinking the denominator, which is the failure this whole model is
  /// meant to prevent.
  List<String> problems() {
    final declared = {for (final n in nodes) n.id};
    final issues = <String>[];

    for (final edge in edges) {
      if (!declared.contains(edge.from)) {
        issues.add('edge "${edge.does}" leaves undeclared node ${edge.from}');
      }
      if (!declared.contains(edge.to)) {
        issues.add('edge "${edge.does}" lands on undeclared node ${edge.to}');
      }
    }
    if (!declared.contains(root)) {
      issues.add('root $root is not a declared node');
    }

    for (final node in nodes) {
      if (node.id != root && pathTo(node.id) == null) {
        issues.add(
          'node ${node.id} is unreachable from $root — no edge leads to it',
        );
      }
    }
    return issues;
  }
}

/// Emit one test per edge. Call from `main()` in an `integration_test/` file.
///
/// Every edge is walked from the root: shortest path to `edge.from`, then the edge itself. An
/// edge's result must not depend on another edge having run — `remove item` leaves
/// `/cart-empty`, from which `/cart`'s other edges are unreachable, and a suite that walked
/// them in sequence would report failures that are artefacts of its own ordering.
void runFlowGraph(FlowGraph graph, {required void Function() launch}) {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final problems = graph.problems();
  if (problems.isNotEmpty) {
    // A failing test rather than a thrown exception: the run must appear in the report, or a
    // broken graph reads downstream as "no e2e tests exist", which is indistinguishable from
    // a project that has not written any.
    test('flow graph is well formed', () {
      fail('the flow graph is inconsistent:\n  ${problems.join('\n  ')}');
    });
    return;
  }

  for (final edge in graph.edges) {
    testWidgets(edge.testName, (tester) async {
      final path = graph.pathTo(edge.from);
      if (path == null) {
        fail('no path from ${graph.root} to ${edge.from}');
      }

      launch();
      await tester.pumpAndSettle();
      await _arrive(tester, graph.node(graph.root), graph.root, 'launch');

      for (final step in path) {
        await step.action(tester);
        await tester.pumpAndSettle();
        await _arrive(
          tester,
          graph.node(step.to),
          step.to,
          'walking to ${edge.from}',
        );
      }

      await edge.action(tester);
      await tester.pumpAndSettle();
      await _arrive(
        tester,
        graph.node(edge.to),
        edge.to,
        'after "${edge.does}"',
      );
    });
  }
}

Future<void> _arrive(
  WidgetTester tester,
  FlowNode? node,
  String id,
  String context,
) async {
  final looksLike = node?.looksLike;
  // Declared without an invariant; `problems()` cannot see this.
  if (looksLike == null) {
    return;
  }
  try {
    await looksLike(tester);
  } on TestFailure catch (failure) {
    // Re-thrown with where it happened. Without this the report says "expected one widget,
    // found none" with no indication of which node was expected or how the app got there.
    fail(
      '$context: expected to be at $id, but it does not look like $id\n${failure.message}',
    );
  }
}
