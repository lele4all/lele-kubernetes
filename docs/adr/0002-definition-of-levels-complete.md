---
status: accepted
date: 2026-12-20
decision-makers: LeLe maintainer
---

# 0002 — Definition of "levels 00–02 complete"

## Context and Problem Statement

Under [ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md),
a repository holds a content slot until levels `00`–`02` are complete in every topic that plans them. That moment frees
the slot for the next repository, so it needs a testable definition.

## Decision Outcome

Levels `00`–`02` are complete when **every topic that plans those levels in [ADR-0001](0001-topics-levels-and-the-kind-folder.md) has them published**, and:

- Each level has a `README.md` with learning objectives, expected outcomes, and estimated time.
- Each lesson has an explanation, a runnable example, and an exercise with a solution.
- Each of those topics has an `interview/` folder.
- The guided project in `05-packaging-and-delivery/02-intermediate/guided-project/` installs on a clean Kind cluster from a
  clean clone and passes `helm test`.
- The `docs-quality` and `kubernetes` workflows are green on `main`.
- The playground catalog lists `lele-kubernetes` with levels `00`–`02`.

`06-cluster-security` starts at level `03`, so it does not block the milestone.

### Consequences

- Good, because the milestone is checked against a list, not judged.
- Good, because the same wording as `lele-docker` keeps the ecosystem consistent.
- Bad, because advanced cluster security waits until after the milestone. The basics are still taught from level `01`.
