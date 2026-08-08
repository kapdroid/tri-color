---
id: PRJ-0002
status: accepted
date: 2026-08-08
title: A colour screen's back control is centred
scope: "lib/features/**"
enforced_by: >
  the back control is centred, per screen — test/features/{red,green,blue}/*_screen_test.dart.
  Named as prose because there is no lint or graph constraint behind it; a reviewer reading
  effective.yaml sees a claim, not a check.
supersedes:
superseded_by:
---

## Decision

Every colour screen centres its back control. None of them places it inside a `SafeArea`, and
none of them needs one for the control's sake.

## Context

The three screens disagreed and all three passed. Red and green put the control top-left inside
a `SafeArea`; blue centred it with no `SafeArea` at all. Nothing decided which was right — no
ADR, no rule, and the layout contract covers only the home screen. The acceptance flows pin the
widget *key* the flow taps, not where it sits.

There was no defect. A centred control is never under the system chrome, and blue's own test
proves its fill reaches under the status bar regardless.

The risk was the next screen. Blue is the one place where moving the control top-left — to
match its two siblings — would put it under the status bar on a notched device, and nothing in
the suite would have said so, because blue has no `SafeArea` for a control to sit inside.

## Alternatives

**All three top-left inside a `SafeArea`.** The conventional back-control position, and the
arrangement red and green already prove with real assertions. Rejected: it costs blue a
`SafeArea` it does not otherwise need, and it makes every screen's control depend on getting
that inset right — the exact thing that has no test today.

**Leave them different and record why.** Defensible only with a reason, and nobody had one.
Without one it promotes "three screens, three arrangements" to the status of a rule.

## Consequences

- Red and green move their control to centre, and their tests change with them: the assertions
  that pin a top-left inset are the ones that must go, because they describe the arrangement
  this decision replaces.
- **The fill tests do not change.** Their subject is the `ColoredBox` reaching under the
  chrome, not where the control sits — red and green currently infer "the padding arrived" from
  the control's inset, so each needs the padding proven at the fill itself, the way blue
  already does it.
- Chrome-immunity becomes structural rather than asserted. A centred control cannot be under
  the status bar, so there is nothing left to get wrong — which is the point of choosing it.
- **Each screen needs a test that fails when its control leaves the centre.** Stated as a
  consequence because the first version of this ADR named a per-screen *layout contract* as its
  enforcement, and no such contract exists — `test/design/` holds only the home screen's. A
  decision naming a mechanism that is not there is worse than one naming none: it reads as
  covered. The widget tests are what actually hold this, so they are what it names.
- The six landed acceptance edges are untouched: they find the control by key, and the key does
  not move.

**Assumptions**

- These screens stay single-purpose, with one control and nothing else competing for the
  centre. A screen with real content would want its control out of the way, and this decision
  would not survive that — it is about *these* screens, which is why its scope is
  `lib/features/**` and not the app.
