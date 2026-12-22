# Interview preparation — Packaging and delivery

Ten questions interviewers ask about Helm, Kustomize, and how teams deliver Kubernetes applications, from junior to
senior roles. For each one: the reasoning a good answer shows, a common wrong answer, and the follow-up you are likely
to get.

Try to answer out loud before you read. Interviewers care more about **why** than about command flags.

| # | Question | Level |
| --- | --- | --- |
| 1 | [Why package manifests](#1-why-not-just-keep-a-folder-of-yaml-files-per-environment) | 01 |
| 2 | [Chart, release, revision](#2-what-are-a-chart-a-release-and-a-revision) | 01 |
| 3 | [Values precedence](#3-how-does-helm-decide-which-value-wins) | 01 |
| 4 | [ConfigMap changes and rollouts](#4-you-changed-a-value-that-only-affects-a-configmap-and-the-pods-did-not-restart-why) | 01 |
| 5 | [A failed upgrade](#5-an-upgrade-failed-in-production-what-do-you-do) | 01 |
| 6 | [Where Helm keeps state](#6-where-does-helm-store-its-releases-and-why-does-it-matter) | 02 |
| 7 | [How Kustomize works](#7-how-does-kustomize-work-and-what-is-a-base-and-an-overlay) | 02 |
| 8 | [Testing a chart](#8-how-do-you-test-a-helm-chart) | 02 |
| 9 | [Helm or Kustomize](#9-when-would-you-choose-helm-and-when-kustomize) | 02 |
| 10 | [Secrets in charts](#10-how-do-you-handle-secrets-in-helm-values) | 02 |

## 1. Why not just keep a folder of YAML files per environment?

**A good answer:** copies drift. A fix made in one copy is forgotten in another, the meaningful differences hide
among hundreds of identical lines, and nothing records which files belong together or what ran before. Packaging puts
the shared part in one place and keeps each environment's differences small and reviewable, and Helm adds a release
history with rollback.

**Common wrong answer:** "Because Kubernetes requires Helm." Plain manifests are perfectly valid; the problem is
maintenance across environments, not Kubernetes.

**Follow-ups:** Is a folder per environment ever fine? (Yes, for one small application in one environment, or when a
GitOps tool renders and commits the output on purpose.)

## 2. What are a chart, a release, and a revision?

**A good answer:** a chart is the package: templates, default values, and metadata, versioned with its own `version`
(and an informative `appVersion`). A release is one installation of a chart in a namespace, under a unique name, so
the same chart can be installed many times. Each install, upgrade, or rollback of a release creates a new revision,
which Helm keeps so it can show history and roll back.

**Common wrong answer:** "The chart version is the application version." `version` changes when the chart changes;
`appVersion` describes what it deploys. They move independently.

**Follow-ups:** What does a rollback to revision 2 create? (A new revision, a copy of 2. History only grows.)

## 3. How does Helm decide which value wins?

**A good answer:** the chart's `values.yaml` gives defaults; each `-f` file overrides them in the order given; each
`--set` overrides the files. On `helm upgrade`, the values of the previous revision are **not** reused unless you pass
`--reuse-values` (or `--reset-then-reuse-values`), which surprises people: an upgrade with only `--set message=...`
silently resets everything else to the defaults.

**Common wrong answer:** "Helm remembers the values from the last install." Only with `--reuse-values`, and relying on
it in automation is risky.

**Follow-ups:** How do you avoid mistakes in CI? (Always pass the full set of values files from Git, use
`helm diff` or `helm template` in review, and validate values with a schema.)

## 4. You changed a value that only affects a ConfigMap, and the Pods did not restart. Why?

**A good answer:** a Deployment only rolls out when its Pod template changes. A ConfigMap change does not touch the
template, so the Pods keep running; files mounted from the ConfigMap update after a delay, but most applications read
their configuration only at start-up. The common fix is a `checksum/config` annotation in the Pod template, computed
from the rendered ConfigMap, so a new configuration means a new template. Kustomize's ConfigMap generator does the
same with a hash in the ConfigMap's name.

**Common wrong answer:** "Helm restarts Pods on every upgrade." It only applies the difference; unchanged templates
mean no rollout.

**Follow-ups:** What is the downside of a generated name? (Old ConfigMaps pile up unless something prunes them.)

## 5. An upgrade failed in production. What do you do?

**A good answer:** first, assess the impact: with a rolling update and readiness probes, the old Pods usually still
serve traffic. Then `helm history` to see the last `deployed` revision and `helm rollback` to it, which is quick and
recorded. After that, find the cause (image tag, a value, a template change) from the failed revision's events and
logs, fix it in Git, and deploy again. In pipelines, `--rollback-on-failure` with a sensible `--timeout` does the
rollback automatically, and the job still fails so someone looks.

**Common wrong answer:** "Delete the release and install it again." That causes downtime and loses the history, and
for stateful applications it can lose data.

**Follow-ups:** What if the failed upgrade included a database migration? (A rollback does not undo it; migrations
must be backward compatible, so the old version still works with the new schema.)

## 6. Where does Helm store its releases, and why does it matter?

**A good answer:** by default, as Secrets in the release's namespace, one per revision, with the chart, the values,
and the rendered manifest, compressed. That gives rollback and uninstall without any server component (Tiller is
gone since Helm 3). It matters because anyone who can read Secrets in that namespace can read the values, including
any passwords in them, and because a release belongs to its namespace.

**Common wrong answer:** "On the machine that ran `helm install`." Then nobody else could upgrade the release.

**Follow-ups:** What happens if someone edits a Helm-managed object with `kubectl`? (The change is drift: Helm 4 uses
server-side apply for new releases and reports conflicts or overwrites the field on the next upgrade, depending on the
options. Changes belong in the chart or its values.)

## 7. How does Kustomize work, and what is a base and an overlay?

**A good answer:** Kustomize builds manifests from plain YAML without templates. A base holds what every environment
shares; an overlay references the base and applies transformations: name prefixes, labels, image tags, replica
counts, generated ConfigMaps and Secrets, and patches (strategic merge or JSON patch). It is built into `kubectl`
(`kubectl kustomize`, `kubectl apply -k`), so every file stays valid YAML that tools can read.

**Common wrong answer:** "Kustomize is a simpler Helm." It does not template, does not package or version, and keeps
no release history; it is a different model, not a smaller one.

**Follow-ups:** Why does the generated ConfigMap name end with a hash? (So a content change renames it, which changes
the Pod template and triggers a rollout.)

## 8. How do you test a Helm chart?

**A good answer:** in layers, from fast to slow. A `values.schema.json` rejects invalid values. `helm lint --strict`
checks the chart. `helm template` piped to a schema validator such as kubeconform catches YAML that renders but is not
a valid object. A server-side dry run on a real API server catches admission problems. Finally, install on a
throwaway cluster (Kind in CI) with `--wait` and run `helm test`, a Pod that checks the application from inside the
cluster. Larger chart repositories use `ct` (chart-testing) to do this for changed charts only.

**Common wrong answer:** "`helm lint` is enough." It does not validate the rendered objects against Kubernetes, and
it cannot tell whether the application works.

**Follow-ups:** What does a Helm test not prove? (That every replica works, that the application is reachable from
outside, or that it keeps working: it is a smoke test, not monitoring.)

## 9. When would you choose Helm, and when Kustomize?

**A good answer:** Helm for third-party software (projects ship tested charts), for applications distributed to other
teams or customers (a chart is a versioned package with a documented interface), and when you want release history
and rollback. Kustomize for your own applications when you want plain, readable YAML and no extra tool. Both together
when you must change a chart you do not own. The most important part is consistency: one approach per organization,
documented in an ADR.

**Common wrong answer:** "Helm is always better because it is more powerful." Templates add complexity; for a small
team's own service, plain YAML with overlays is often easier to review.

**Follow-ups:** How do GitOps tools change the choice? (Argo CD and Flux render both; they also take over history and
drift detection, so Helm's release storage matters less.)

## 10. How do you handle secrets in Helm values?

**A good answer:** never commit real secrets in values files, and remember that values end up in release Secrets that
anyone with read access to Secrets can decode. Options: create the Secret outside the chart and reference it by name
(the chart takes `existingSecret`), use an external secret manager with an operator such as External Secrets, or
encrypt values in Git with SOPS (for example through `helm-secrets`). Passing secrets with `--set` in CI hides them
from Git but not from the release history.

**Common wrong answer:** "Helm encrypts values." It stores them base64-encoded and compressed, which is not
encryption.

**Follow-ups:** How do you rotate a password that a chart created? (Change it at the source, then roll out the Pods;
a `checksum` annotation or a secret-reloading operator makes the rollout automatic.)
