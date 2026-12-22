# Exercises — 02 Intermediate

One exercise per lesson. Try each one before you open the solution. Run the commands from the root of your clone, on
the cluster from [`kind/single-node.yaml`](../../../kind/single-node.yaml).

## Exercise 1 — Kustomize overlays

Lesson: [Kustomize overlays for environments](../01-kustomize-overlays.md)

The team adds a `staging` environment: the base page, 2 replicas, the prefix `staging-`, and the label
`environment: staging`, also in the selectors.

1. Copy the base to `/tmp/kz2/base` and write `/tmp/kz2/overlays/staging/kustomization.yaml`.
2. Check the names, the replicas, and the labels in the output of `kubectl kustomize`.
3. Check the overlay against the API server without creating anything.
4. Why is the ConfigMap's hash suffix the same as prod's in the lesson (`7kh92ft528`), but not dev's?

<details>
<summary>Solution</summary>

```bash
mkdir -p /tmp/kz2/overlays/staging
cp -r 05-packaging-and-delivery/02-intermediate/examples/kustomize/base /tmp/kz2/base
cat > /tmp/kz2/overlays/staging/kustomization.yaml <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base
namePrefix: staging-
labels:
  - pairs:
      environment: staging
    includeSelectors: true
    includeTemplates: true
replicas:
  - name: shop-web
    count: 2
YAML
kubectl kustomize /tmp/kz2/overlays/staging | grep -E '^  name:|replicas:|environment:'
```

```text
    environment: staging
  name: staging-shop-web-7kh92ft528
    environment: staging
  name: staging-shop-web
    environment: staging
    environment: staging
  name: staging-shop-web
  replicas: 2
      environment: staging
        environment: staging
```

The label appears on every object, in the Service selector, and in the Deployment's selector and Pod template.

```bash
kubectl apply -k /tmp/kz2/overlays/staging --dry-run=server
```

```text
configmap/staging-shop-web-7kh92ft528 created (server dry run)
service/staging-shop-web created (server dry run)
deployment.apps/staging-shop-web created (server dry run)
```

Question 4: the hash is computed from the ConfigMap's **content**, before the name prefix is added. Staging and prod use
the base page, so they get the same hash; dev replaces the page, so its hash differs.

</details>

## Exercise 2 — Linting and testing charts

Lesson: [Linting and testing charts](../02-linting-and-testing-charts.md)

1. Predict, then check, what `helm template` says for `--set message=` and for `--set service.port=http`.
2. Which line of [`values.schema.json`](../examples/charts/shop-web/values.schema.json) rejects each one?
3. The test Pod only checks the page through the Service. Name one problem it would **not** detect.

<details>
<summary>Solution</summary>

```bash
helm template lele 05-packaging-and-delivery/02-intermediate/examples/charts/shop-web --set message=
helm template lele 05-packaging-and-delivery/02-intermediate/examples/charts/shop-web --set service.port=http
```

```text
Error: values don't meet the specifications of the schema(s) in the following chart(s):
shop-web:
- at '/message': minLength: got 0, want 1

Error: values don't meet the specifications of the schema(s) in the following chart(s):
shop-web:
- at '/service/port': got string, want integer
```

1. Both fail before anything is rendered. Without the schema, the first would serve an empty heading, and the second
   would render `port: http`, which the API server rejects only at install time.
2. `"minLength": 1` under `message`, and `"type": "integer"` under `service.port`.
3. For example: only one of three replicas works (the test reaches one Pod through the Service), the page is not
   reachable from outside the cluster (no Gateway route yet), or the Pods restart every few minutes. A Helm test is a
   smoke test, not a replacement for monitoring.

</details>

## Exercise 3 — Helm or Kustomize

Lesson: [Helm or Kustomize: how to choose](../03-helm-or-kustomize.md)

Recommend a tool, in two or three sentences each, for these situations:

1. A platform team installs cert-manager in 12 clusters.
2. A team of three runs one internal API in `dev`, `staging`, and `prod`. Nobody on the team knows Go templates.
3. Your company publishes an application that customers install in their own clusters.
4. You use a vendor's chart, but need to add a `NetworkPolicy` and a label that the chart does not support.

<details>
<summary>Solution</summary>

There is more than one good answer; what matters is the reason.

1. **Helm**, with the official chart pinned to a version, and one values file per cluster or cluster group. The
   project tests its chart; rewriting its manifests as overlays would mean maintaining them at every release.
2. **Kustomize**: plain YAML everyone can read, a base and three small overlays, and no new tool to install. Rollback
   comes from Git and `kubectl rollout undo`. Helm would also work, but its template language is a cost with little
   benefit here.
3. **Helm**: customers expect a versioned chart with documented values and a schema, published to an OCI registry.
4. **Both**: render the vendor chart and patch it with Kustomize (`helmCharts` plus a patch and a new resource), or
   a GitOps tool that supports the combination. Forking the chart is the last resort: you would own every upstream
   change.

</details>
