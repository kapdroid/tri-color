// The four route paths, and nothing else.
//
// No route table, no builders, no screen imports. The table belongs to the app shell; writing it
// here would make this file depend on four screens that do not exist yet, and would turn a
// contract every lane imports into the last thing in the epic that can compile.
//
// These strings are the node ids of the flow graph in `integration_test/flows/tricolor.dart` and
// the `@route:` tags the acceptance suite is measured by. Changing one silently breaks six
// already-landed edges, which is why `test/app/routes_test.dart` pins them literally.

/// The named routes of the tricolor app.
///
/// A namespace rather than a type: `abstract final class` cannot be instantiated, extended,
/// implemented or mixed in, so these four strings have exactly one definition.
abstract final class Routes {
  /// Home: the three colour buttons.
  static const String home = '/';

  /// The red screen.
  static const String red = '/red';

  /// The green screen.
  static const String green = '/green';

  /// The blue screen.
  static const String blue = '/blue';
}
