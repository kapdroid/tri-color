// The entry point, and nothing else. Everything about the app — the route table, the shell —
// is in `lib/app/app.dart`.
//
// `main` is frozen by the epic: `integration_test/_ws/flow_runner.dart` launches the app by
// calling this function once per edge, so it stays a top-level `void main()` that mounts the
// whole app and returns.

import 'package:flutter/widgets.dart' show runApp;

import 'package:tricolor/app/app.dart';

/// Runs the tricolor app.
void main() {
  runApp(const TricolorApp());
}
