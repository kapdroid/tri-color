// Tests about a document, deliberately.
//
// PRJ-0003 decides three axes and only one of them is held by a check: `no-undeclared-dep` reads
// `allows_deps` out of this file at gate time. Nothing else in the suite would notice the file
// being renamed, downgraded to `proposed`, scoped away from the beads that need it, or losing
// that one field — and the way we would find out is seven beads across two epics bouncing on a
// dependency this decision exists to authorise. These read the same frontmatter the gate reads,
// on this lane, where it is still cheap to fix.
//
// No `group(...)`: `dod[].evidence` names these tests by their reported name, and a group would
// prefix it.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the preference ADR allows the storage dependency it decided on', () {
    final frontmatter = _frontmatterOf(_adrText());

    // Read out of the `allows_deps` value, not out of the file and not even out of the whole
    // frontmatter block: the title line above it also says "shared_preferences", so a search over
    // either would still pass with `allows_deps` deleted — which is the one state that breaks
    // every bead downstream.
    expect(
      _field(frontmatter, 'allows_deps'),
      contains('shared_preferences'),
      reason:
          'no-undeclared-dep accepts a new runtime dependency through a decision\'s '
          'allows_deps: or a per-bead allows_new_deps, and this ADR is the first route. '
          'Without shared_preferences named in that field, every bead that adds it to '
          'pubspec.yaml fails its gate whatever was decided at the gate.',
    );

    expect(
      _field(frontmatter, 'status').trim(),
      'accepted',
      reason:
          'only a binding decision authorises anything, and a non-binding one is filtered '
          'out before allows_deps is read at all — so a downgrade to proposed '
          'un-authorises the dependency silently.',
    );

    // An ADR reaches a bead only where its scope covers that bead's touches[]. Both halves are
    // load-bearing and fail for different reasons: pubspec.yaml is the file the dependency is
    // actually added to, and lib/** is what carries the decision into all seven dependent beads'
    // effective.yaml rather than only the two that touch the manifest.
    final scope = _field(frontmatter, 'scope');
    expect(
      scope,
      contains('pubspec.yaml'),
      reason:
          'the change no-undeclared-dep fires on is a new line in pubspec.yaml; a scope that '
          'does not cover that file authorises nothing at the point of the check.',
    );
    expect(
      scope,
      contains('lib/**'),
      reason:
          'the seven beads waiting on this decision all touch lib/; without lib/** the '
          'decision never lands in their effective.yaml.',
    );
  });

  test('the ADR records the alternatives it rejected', () {
    final alternatives = _stateAlternatives(_adrText());

    expect(
      alternatives,
      isNotEmpty,
      reason:
          'no `- **subject** — verdict` bullets were found under Axis 1. Either the '
          'alternatives were removed, or the section was restructured and this parser no '
          'longer reads it — repair the second before believing the first.',
    );

    // The four candidates that were on the table on axis 1, each with the verdict it was given.
    // A decision that records its own answer and nothing else gets re-litigated by the next
    // agent, who has no way to tell a considered rejection from an option nobody thought of.
    //
    // Matched against the bullet SUBJECT rather than the block, and that is the point: the
    // `provider` bullet's prose also mentions `InheritedNotifier`, so a block-wide search would
    // still pass with the `InheritedNotifier` alternative deleted outright.
    //
    // Backticked, and that is load-bearing for `provider`: the storage axis rejects
    // `path_provider`, whose name ends in the same word.
    const candidates = <String, String>{
      '`ValueNotifier`': 'chosen',
      '`InheritedNotifier`': 'rejected',
      '`provider`': 'rejected',
      '`flutter_riverpod`': 'rejected',
    };

    for (final candidate in candidates.entries) {
      final named = alternatives
          .where((alternative) => alternative.subject.contains(candidate.key))
          .toList();

      expect(
        named,
        hasLength(1),
        reason:
            'the state axis had four candidates and ${candidate.key} should be the subject '
            'of exactly one of them; found ${named.length}. Named only in another '
            'alternative\'s prose does not count — the next reader cannot tell that from an '
            'option nobody raised.',
      );
      expect(
        named.single.verdict,
        candidate.value,
        reason:
            'naming ${candidate.key} is not the same as recording what was done with it; '
            'without the verdict the ADR reads as a menu rather than a decision.',
      );
    }
  });
}

/// The one `docs/adr/PRJ-0003-*.md`, read as it sits on disk.
///
/// Found by prefix rather than by full name so renaming the slug stays free, and asserted to be
/// exactly one so a second copy of the decision cannot appear beside the first — two files
/// answering one fork is the state this ADR exists to end.
String _adrText() {
  final directory = Directory('docs/adr');
  expect(
    directory.existsSync(),
    isTrue,
    reason:
        'docs/adr is resolved against the working directory, which `flutter test` sets to '
        'the package root. Not found from ${Directory.current.path}.',
  );

  final matches = directory
      .listSync()
      .whereType<File>()
      .where(
        (file) =>
            file.uri.pathSegments.last.startsWith('PRJ-0003-') &&
            file.path.endsWith('.md'),
      )
      .toList();
  expect(
    matches,
    hasLength(1),
    reason:
        'exactly one docs/adr/PRJ-0003-*.md should exist; found '
        '${matches.map((File file) => file.path).toList()}',
  );

  return matches.single.readAsStringSync();
}

/// The YAML frontmatter block, without the `---` fences.
///
/// Isolated from the body on purpose: every field the gate reads is a frontmatter field, and the
/// prose below repeats the same words. A check that cannot tell the two apart passes on a file
/// that authorises nothing.
String _frontmatterOf(String text) {
  final match = RegExp(
    r'^---\r?\n(.*?)\r?\n---\r?\n',
    dotAll: true,
  ).firstMatch(text);
  expect(
    match,
    isNotNull,
    reason:
        'the ADR opens with no --- fenced frontmatter block, so nothing the gate reads out '
        'of it — allows_deps, status, scope — is there to read.',
  );

  return match!.group(1)!;
}

/// One top-level frontmatter key's value, including any indented continuation lines.
///
/// Deliberately not a YAML parse: the project has no YAML dependency, `pubspec.yaml` is outside
/// this bead, and one field lookup does not justify either. Reading to the next unindented line
/// accepts both `allows_deps: [a, b]` and a block list, so reformatting the frontmatter does not
/// fail a test that is about its content.
String _field(String frontmatter, String key) {
  final value = StringBuffer();
  var inField = false;

  for (final line in frontmatter.split('\n')) {
    if (inField) {
      // A new top-level key, or a comment, ends the value. Blank and indented lines continue it.
      if (line.isNotEmpty && !line.startsWith(' ')) break;
      value.writeln(line);
      continue;
    }
    if (line.startsWith('$key:')) {
      inField = true;
      value.writeln(line.substring(key.length + 1));
    }
  }

  return value.toString();
}

/// The state-axis alternatives, as the subject each bullet is about and the verdict it carries.
///
/// Narrowed in two steps so that neither the Decision section above nor the storage and
/// first-frame axes below can stand in for what this is about, then split per bullet so that a
/// candidate mentioned only in another candidate's prose does not read as having been considered.
/// A restructure that removes the markers yields nothing and fails loudly rather than passing on
/// an empty string.
List<({String subject, String verdict})> _stateAlternatives(String text) {
  final section = RegExp(
    r'\*\*Alternatives\*\*(.*?)\n## ',
    dotAll: true,
  ).firstMatch(text);
  expect(
    section,
    isNotNull,
    reason:
        'the ADR has no Alternatives section, so it records what was chosen and nothing '
        'about what was turned down.',
  );

  final axisOne = RegExp(
    r'\*Axis 1 —(.*?)\n\*Axis 2 —',
    dotAll: true,
  ).firstMatch(section!.group(1)!);
  expect(
    axisOne,
    isNotNull,
    reason:
        'the alternatives are recorded per axis, and the state axis is the one with four '
        'candidates; without its block there is nothing to check them against.',
  );

  return RegExp(r'^- \*\*(.+?)\*\*\s*—\s*(\w+)', multiLine: true, dotAll: true)
      .allMatches(axisOne!.group(1)!)
      .map((match) => (subject: match.group(1)!, verdict: match.group(2)!))
      .toList();
}
