---
status: accepted
date: 2026-12-20
decision-makers: LeLe maintainer
---

# 0005 — Kubernetes CI checks and version policy

## Context and Problem Statement

Every manifest and chart must keep working as Kubernetes and its tools change. Kubernetes ships about three minor
releases a year and removes deprecated APIs. CI must catch invalid and insecure manifests without making documentation
pull requests slow, and without trusting third-party GitHub Actions more than necessary.

## Decision Drivers

- Free GitHub Actions minutes for public repositories.
- Supply-chain safety: the `trivy-action` compromise of March 2026 ([GHSA-69fq-xp46-6x23](https://github.com/aquasecurity/trivy/security/advisories/GHSA-69fq-xp46-6x23)).
- One maintainer: one planned upgrade a year, not three.

## Decision Outcome

### Version policy

- One Kubernetes minor version is pinned: the newest one with an official Kind node image. Today that is
  **Kubernetes 1.37** (`kindest/node:v1.37.0`, pinned by digest) with **Kind 0.33.0** and **kubectl 1.37**.
- The repository moves to a newer minor version once a year, or earlier when the pinned one leaves upstream support.
  The move updates every file in `kind/`, this workflow, and the version notes in lessons in one pull request.
- Tool versions (Kind, kubectl, kubeconform, and Helm when it arrives) and the Kind node image are reviewed quarterly.
  Trivy is pinned and reviewed in the shared workflow.

### Workflows

| Workflow | Checks | Runs on |
| --- | --- | --- |
| `docs-quality` | Markdown lint and link check, shared from the organization `.github` repository | Every pull request, push, and weekly |
| `kubernetes` | kubeconform schema validation, Trivy misconfiguration scan, creation of every Kind cluster | Changes to YAML files, and weekly |

The `kubernetes` workflow grows with the content:

- With the first lessons: a Kind cluster and `kubectl apply --dry-run=server` on every lesson example.
- With the first chart: `helm lint`, and `helm template` piped to kubeconform.
- With the guided project: an end-to-end job that installs the chart with `--wait`, runs `helm test`, and deletes the cluster.

Rules for every workflow:

- Kind, kubectl, kubeconform, and Helm are downloaded at pinned versions and checked against a SHA-256 checksum.
  No third-party action installs them.
- Third-party actions are pinned by commit SHA; `permissions` default to `contents: read`.
- Trivy runs through `reusable-trivy-config.yml` in `lele4all/.github`, called at `@main`
  ([ecosystem ADR-0010](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0010-reusable-workflows-in-organization-repository.md)).
  It fails on CRITICAL or HIGH misconfigurations. A deliberately insecure lesson example is listed in `.trivyignore`
  with the reason and the lesson that uses it.
- No image is built or pushed here. Images come from the repositories that own them.

### Consequences

- Good, because removed APIs and typos fail in CI before a learner meets them.
- Good, because the misconfiguration scan is shared with `lele-terraform` and maintained in one place.
- Bad, because pinned tools need manual updates. Dependabot covers actions only.
- Bad, because the Kind jobs add a few minutes to pull requests that change YAML.
