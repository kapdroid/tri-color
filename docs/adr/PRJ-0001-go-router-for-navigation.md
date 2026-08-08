---
id: PRJ-0001
status: accepted
date: 2026-08-07
title: go_router for navigation
scope: "lib/**"
enforced_by: stacks/flutter conditional `flow-for-new-route` (route_added)
# The dependency this decision authorises. `no-undeclared-dep` accepts it because the decision
# was taken, rather than because each bead acting on the decision re-declares it by hand.
allows_deps: [go_router]
supersedes:
superseded_by:
---

## Decision

Navigation uses **go_router**, in two files with one job each:

- `lib/app/routes.dart` holds the route **paths**, and nothing else — no table, no builders, no
  screen imports. Every lane imports it read-only, so it must not depend on any screen.
- `lib/app/app.dart` holds the `GoRoute` **table**, with **literal `path:` strings**.

Screens do not construct routes; they navigate by name, and they push rather than replace — a
`context.go` leaves nothing beneath a screen for its own back control to pop to.

**The rule is about screens with a back control, and `go` is correct where there is none.** The
`errorBuilder`'s unmatched-location page has no back control and nothing beneath it, so `push`
there would leave the dead location one back gesture away; it uses `context.go(Routes.home)`
and pins the difference with `expect(router.canPop(), isFalse)`. Written down here because the
reasoning lived only in a code comment, where the next reader would have found an apparent
violation of this ADR and no record that it was considered.

`pubspec.yaml` gains `go_router`, and this decision authorises it: see `allows_deps` above,
which is what `no-undeclared-dep` reads.

**The literal strings are not a style preference.** `route_names` extracts a route by matching
`path: '/red'`; `path: Routes.red` yields nothing, so `screen_flow_coverage` and
`flow.route_classes` both see an empty route set and `no-unmapped-affordance` has nothing to
check. The pin in `test/app/app_test.dart` is what keeps the two files honest: it asserts each
literal equals its `Routes` constant, so a drift fails a test instead of silently breaking the
landed acceptance edges.

## Context

**Forces**

- Three colour screens are built by three concurrent lanes. Without a decided navigation shape
  they would invent three — one `Navigator.push(MaterialPageRoute(...))`, one named route, one
  something else — and the first bead to merge would force the other two to be rewritten. That
  is the entire reason this was a `decision` bead blocking all of them.
- Every screen needs a back control (criterion A3), so *every* implementation bead is a
  navigation call site. The decision cannot be scoped to the shell alone.
- The workspace can only measure what it can see. `screen_flow_coverage` intersects the route
  table with `@route:` tags on acceptance flows, and its route reader recognises
  `GoRoute(path: '…')` and named-route map entries — but not anonymous
  `Navigator.push(MaterialPageRoute(...))`, which has no name to tag. An anonymous-navigation
  app scores nothing, and the metric is omitted rather than failed, so the gap would be silent.
- The `flow-for-new-route` conditional fires on `GoRoute(` and `MaterialPageRoute(`. A
  `'/red': (context) => …` map entry matches neither, so a plain named-route table adds a
  screen without the gate noticing.

**Assumptions**

- The app stays small enough that go_router's redirect, shell-route and deep-link machinery is
  unused weight rather than a liability. If this app grows a nested navigator or auth
  redirects, that is the moment to re-read this.
- A package dependency is acceptable. For four screens it is plainly more than the problem
  needs; it is chosen for what the workspace can *check*, not for what the screens require.
- `go_router`'s API stays compatible across the app's lifetime. It has had breaking major
  versions before.

**Alternatives**

- **`MaterialApp` named routes** — a `routes:` map, no dependency, and the obvious choice for
  four static screens. Rejected on one concrete ground: `flow-for-new-route` does not fire on a
  map entry, so a fifth screen added later would ship without an acceptance flow and nothing
  would say so. The measurement gap, not the API, decided this.
- **Anonymous `Navigator.push(MaterialPageRoute(...))`** — rejected outright. No route name
  means no `@route:` tag, which means `screen_flow_coverage` measures nothing at all and is
  omitted rather than failed. Unmeasurable is worse than unmet.
- **auto_route** — codegen, a `build.yaml`, and a `codegen` gate step for four screens.
  Rejected as more machinery than go_router for the same measurable outcome.

## Consequences

**Positive**

- Four lanes can write navigation without colliding, because the shape is settled before any of
  them starts.
- Adding a screen later trips `flow-for-new-route`, so it arrives with a flow or not at all.
- Route paths are literals in one file, which is what `screen_flow_coverage` reads.

**Negative** — knowingly accepted.

- A dependency, and a large one relative to this app.
- The choice is driven by what the workspace can measure rather than by what the code needs.
  That is defensible — an unmeasurable app is one whose gates are decoration — but it is worth
  naming, because the honest alternative reading is that the tooling should learn to read a
  named-route map. If that lands, this ADR should be revisited rather than kept out of habit.
- `bd` bead `.8` carries `pubspec.yaml` in its `touches` and `go_router` in `allows_new_deps`
  as a consequence of this decision, which is scope that did not exist before it.

## Notes

`PRJ-`, not `ADR-`: workspace and project decisions load into one namespace, so a
project cannot use `ADR-0001` — the control plane already has one. `PRJ-` is the prefix
`ws register` already writes for project-level records.

Decided by the human at HUMAN GATE 1, on bead `kapdroid-workspace-7yi.2`. The architect
deliberately left both options open rather than picking one, and wrote down what differs
mechanically between them — which is what made this decidable in one line rather than a
discussion.
