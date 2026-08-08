---
id: PRJ-0003
status: accepted
date: 2026-08-09
title: A remembered preference is app state, passed down, and stored in shared_preferences
scope: ["lib/**", "pubspec.yaml"]
enforced_by: >
  prose, for axes 1 and 3 — no lint and no graph constraint can tell a value passed down a
  constructor from one read ambiently, nor a first frame that flashes from one that is blank.
  Axis 2 is mechanical: `no-undeclared-dep` reads the `allows_deps` below. A reviewer reading
  effective.yaml should see one check and two claims, and not mistake the claims for checks.
# The dependency this decision authorises. `no-undeclared-dep` accepts it because the decision
# was taken, rather than because each bead acting on the decision re-declares it by hand. The
# two store beads are what add it to `pubspec.yaml`; this ADR adds it nowhere.
allows_deps: [shared_preferences]
supersedes:
superseded_by:
---

## Decision

A value the app remembers between launches — the chosen theme mode, the favourite colour — is
answered on three axes, and all three are decided here because a bead cannot act on one without
acting on the others.

**1. Where the state lives.** In a `ValueNotifier` held by `_TricolorAppState`, with values and
callbacks passed down the way `onOpen` already is. **Not ambient.** No `InheritedNotifier`, no
`provider`, no `flutter_riverpod`.

**2. Where it is stored.** **`shared_preferences`**.

**3. What the first frame shows.** The app **mounts with a default and updates when the load
lands** — a visible flash of the default on cold start, accepted.

### Why, as given at HUMAN GATE 1

Recorded verbatim rather than paraphrased, because the reason is the decision; a summary of it
is what gets re-litigated.

> Parameters and callbacks keep the property home already has: it is tested with no router and
> no shell. Ambient state takes that away. It also keeps epic `f74`'s three-lane wave, which
> ambient state would collapse to one-then-two.

> `path_provider` is a plugin too, so "avoid native wiring" does not survive contact — and it
> adds our own serialisation and file format on top. A database for two values is machinery
> with no payer; the ADR should say so once so nobody re-asks.

> `main()` cannot be `async` — `integration_test/_ws/flow_runner.dart` is protected and calls
> `launch()` without awaiting it. So the choice is a flash or a blank frame. A flash is the
> ecosystem norm and keeps every acceptance edge's first `pumpAndSettle` unambiguous.

## Context

**Forces**

- Two epics need the same two things at once: a value that lives above the router and is read by
  more than one screen, and a place on disk for it. Resolved independently on two branches, the
  second to merge rewrites the first.
- Axes 1 and 2 are not separable in practice. A store is only useful once something holds what it
  loaded, and the holder is what every screen's constructor signature is a consequence of.
- Axis 3 is forced by code the project may not change. `integration_test/_ws/flow_runner.dart` is
  protected and calls `launch()` without awaiting it, so `void main()` cannot become `async` and
  the stored value cannot be read before `runApp`.
- The choice on axis 1 is not a preference but a shape: changing it later rewrites all four
  screens, their tests, the home layout contract and the shell.
- Whatever the answer on axis 2, an ADR was owed: `no-undeclared-dep` accepts a new runtime
  dependency only through a decision's `allows_deps:` or a per-bead `allows_new_deps`, and only
  the first survives the next bead.

**Assumptions** — if one of these becomes false, re-read this decision rather than following it.

- The number of remembered values stays small — two today. Passing each one down by hand is
  proportional at two and is not at ten; the tenth value is the moment to re-read axis 1, not the
  moment to add a state library quietly beside it.
- The screens stay shallow. `onOpen` reaches a screen one level below the shell; a value threaded
  through three intermediate widgets that do not use it is the prop-drilling this is accused of,
  and it would be a real cost rather than a stylistic one.
- `flow_runner.dart` keeps calling `launch()` without awaiting it. Axis 3 is a *consequence* of
  that line, not an independent preference: if the pack ever awaits the launch, a synchronous
  read before `runApp` becomes possible and the flash stops being forced.
- `shared_preferences` remains the ecosystem's default key-value store and keeps working on every
  platform this app is built for. It is a plugin; a platform it does not support is a platform
  this decision does not cover.
- The values stay primitives that a key-value store holds without help — a string and an enum
  name. A nested or list-shaped value would need serialisation, which is the cost this decision
  rejected `path_provider` for.

**Alternatives**

*Axis 1 — where the state lives. All four that were on the table.*

- **A `ValueNotifier` held by `_TricolorAppState`, values and callbacks passed down** — chosen.
  It is plain Flutter, it needs no dependency, and it is the arrangement `onOpen` already uses,
  so it is the one shape in this app that has been through a merge queue.
- **An `InheritedNotifier`, so screens read the value ambiently** — rejected. It is the cheapest
  ambient option and it needs no dependency either, so the cost is not the machinery: it is that
  a screen reading ambiently can no longer be mounted without an ancestor. Home is tested today
  with no router and no shell, and that property is what makes the screen beads independent of
  the store bead. Ambient state adds three blocking edges and collapses epic `f74`'s three-lane
  wave to one-then-two.
- **`provider`** — rejected. A dependency, and it buys the same ambient reads as an
  `InheritedNotifier` at the same cost to testability, plus a package.
- **`flutter_riverpod`** — rejected. The most capable of the four and the furthest from the
  problem: compile-safe providers, overrides and scoping, for two values read by four screens.
  It is also the hardest to remove once every screen reads through it.

*Axis 2 — where it is stored.*

- **`shared_preferences`** — chosen. Async at startup and a plugin that brings native wiring,
  both of which were held against it and neither of which is avoidable; see the verbatim
  reasoning above.
- **A JSON file via `path_provider` + `dart:io`** — rejected. The reason it looked cheaper was
  "no plugin", and `path_provider` is a plugin, so the comparison was wrong at its premise. It
  then adds our own file format and serialisation on top.
- **`hive` / `isar`** — rejected. A database for two values is machinery with no payer.

*Axis 3 — the first frame.*

- **Mount with a default, update when the load lands** — chosen. A flash of the default theme on
  cold start.
- **Mount a null state and show a blank first frame** — rejected. It trades a wrong-looking frame
  for an empty one, which is not obviously better to a user and is worse to a test: an acceptance
  edge's first `pumpAndSettle` would settle on a screen with nothing on it to recognise, so every
  flow's arrival check at the root becomes ambiguous.

## Consequences

**Positive**

- Every screen stays mountable on its own, with no router, no shell and no ancestor provider —
  which is what lets the screen beads and the store beads run as concurrent lanes.
- Both epics branch from the same answer, so neither rewrites the other on merge.
- `no-undeclared-dep` is satisfied for `shared_preferences` by this file, once, rather than by an
  `allows_new_deps` re-declared by hand on each bead that touches `pubspec.yaml`.
- No dependency is added for state management at all.

**Negative** — knowingly accepted.

- **A visible flash of the default on every cold start.** The most user-visible cost here, and it
  is accepted rather than mitigated.
- Every remembered value must be threaded from `_TricolorAppState` down to each screen that reads
  it, and back up as a callback. That is more code at each call site than an ambient read, and it
  grows with the number of values.
- `shared_preferences` is a plugin: `flutter pub get` rewrites the iOS and macOS `Podfile`s and
  the `.xcconfig` files, as adding `integration_test` already did once. The store beads carry
  that in their `touches`.
- Two beads — one per epic — each add `shared_preferences` to `pubspec.yaml`, so the two epic
  branches touch the same line and the second through the merge queue rebases onto the first.

## Notes

`PRJ-`, not `ADR-`: workspace and project decisions load into one namespace, so a project cannot
use an id the control plane has taken.

Decided by kapdroid at HUMAN GATE 1 on 2026-08-09, on decision bead `kapdroid-workspace-16y`,
which is closed. The answer being given is not the same as this file being on `main` — seven
beads across two epics wait on the file, because `no-undeclared-dep` reads the file and not the
bead. That is why this is standalone work landing on the default branch rather than a bead inside
either epic: both epics branch from `main`, and both need it there first.

This ADR adds no dependency itself. `pubspec.yaml` is written by the store beads.
