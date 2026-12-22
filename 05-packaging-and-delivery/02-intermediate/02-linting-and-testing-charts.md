# Linting and testing charts

A chart is code: it has inputs (values), logic (templates), and output (YAML). Like any code, it needs checks before
it reaches a cluster. In this lesson you add a values schema and a Helm test to the `shop-web` chart, and run the
checks that CI runs on every chart in this repository.

## Learning objectives

- Reject invalid values with a JSON schema.
- Lint a chart and validate its rendered output against the Kubernetes API schemas.
- Write and run a Helm test, and explain what it proves.

## Explanation

[`examples/charts/shop-web`](examples/charts/shop-web/) is the level 01 chart, version `0.2.0`, with two new files:

| File | What it adds |
| --- | --- |
| [`values.schema.json`](examples/charts/shop-web/values.schema.json) | Rules for the values: `replicaCount` between 1 and 10, `image.tag` never `latest`, a non-empty `message`, an integer `service.port`, and no unknown keys |
| [`templates/tests/test-page.yaml`](examples/charts/shop-web/templates/tests/test-page.yaml) | A Pod with the annotation `helm.sh/hook: test`, which fetches the page through the Service and checks the message |

Each check catches a different kind of mistake, from the fastest to the slowest:

| Check | Needs a cluster? | Catches |
| --- | --- | --- |
| `values.schema.json` | No | Wrong values, typos in value names. Runs on every `install`, `upgrade`, `template`, and `lint` |
| `helm lint --strict` | No | A broken chart structure or template, and warnings treated as errors |
| `helm template \| kubeconform` | No | YAML that renders but is not a valid Kubernetes object (the `nindent` bug of level 01) |
| `helm install --wait` | Yes | Objects the API server rejects, Pods that never become ready |
| `helm test` | Yes | An application that runs but does not work, seen from inside the cluster |

Test Pods are **hooks**: Helm does not create them on install, only on `helm test`. The
`hook-delete-policy: before-hook-creation` annotation deletes the previous test Pod before each new run, and keeps the
last one so you can read its logs.

## Example

### Lint and validate

```bash
helm lint --strict 05-packaging-and-delivery/02-intermediate/examples/charts/shop-web
```

```text
==> Linting 05-packaging-and-delivery/02-intermediate/examples/charts/shop-web
[INFO] Chart.yaml: icon is recommended

1 chart(s) linted, 0 chart(s) failed
```

`[INFO]` messages do not fail even with `--strict`; warnings would. Now give the chart bad values:

```bash
helm lint --strict 05-packaging-and-delivery/02-intermediate/examples/charts/shop-web --set replicaCount=0 --set image.tag=latest
```

```text
==> Linting 05-packaging-and-delivery/02-intermediate/examples/charts/shop-web
[INFO] Chart.yaml: icon is recommended
[ERROR] values.yaml: - at '/replicaCount': minimum: got 0, want 1
- at '/image/tag': 'not' failed

[ERROR] templates/: values don't meet the specifications of the schema(s) in the following chart(s):
shop-web:
- at '/replicaCount': minimum: got 0, want 1
- at '/image/tag': 'not' failed


Error: 1 chart(s) linted, 1 chart(s) failed
```

In level 01 the same `replicaCount=0` rendered a Deployment with no Pods. A typo in a value name is caught too,
thanks to `"additionalProperties": false`:

```bash
helm template lele 05-packaging-and-delivery/02-intermediate/examples/charts/shop-web --set replicas=3
```

```text
Error: values don't meet the specifications of the schema(s) in the following chart(s):
shop-web:
- at '': additional properties 'replicas' not allowed
```

Without the schema, Helm would silently ignore `replicas` and deploy one Pod. Then check the rendered YAML against
the Kubernetes 1.37 schemas with kubeconform, the tool used in CI since topic `01`:

```bash
helm template lele 05-packaging-and-delivery/02-intermediate/examples/charts/shop-web | kubeconform -strict -summary -kubernetes-version 1.37.0
```

```text
Summary: 4 resources found parsing stdin - Valid: 4, Invalid: 0, Errors: 0, Skipped: 0
```

Four resources: the ConfigMap, Service, Deployment, and the test Pod, which `helm template` renders too.

### Install and test

```bash
helm install lele 05-packaging-and-delivery/02-intermediate/examples/charts/shop-web --wait --timeout 2m
helm test lele --logs
```

```text
NAME: lele
LAST DEPLOYED: Tue Dec 22 09:11:03 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
NOTES:
shop-web is installed as release lele with 1 replica(s).

Open the page:
  kubectl port-forward service/lele-shop-web 8080:80
  curl http://localhost:8080
NAME: lele
LAST DEPLOYED: Tue Dec 22 09:11:03 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
TEST SUITE:     lele-shop-web-test-page
Last Started:   Tue Dec 22 09:11:05 2026
Last Completed: Tue Dec 22 09:11:09 2026
Phase:          Succeeded

POD LOGS: lele-shop-web-test-page (wget)
<h1>Welcome to the LeLe Shop!</h1>
```

The test Pod fetched the page through the Service and found the message. It stays, `Completed`, until the next test
run:

```bash
kubectl get pods -l app.kubernetes.io/instance=lele
```

```text
NAME                             READY   STATUS      RESTARTS   AGE
lele-shop-web-64c57c59b4-mctgw   1/1     Running     0          6s
lele-shop-web-test-page          0/1     Completed   0          4s
```

### Make the test fail

Scale the Deployment to zero, so the Service has no endpoints, and test again:

```bash
kubectl scale deployment lele-shop-web --replicas=0
helm test lele --logs
```

```text
deployment.apps/lele-shop-web scaled
NAME: lele
LAST DEPLOYED: Tue Dec 22 09:11:03 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
TEST SUITE:     lele-shop-web-test-page
Last Started:   Tue Dec 22 09:11:09 2026
Last Completed: Tue Dec 22 09:11:13 2026
Phase:          Failed

POD LOGS: lele-shop-web-test-page (wget)
wget: can't connect to remote host (10.96.195.255): Connection refused

Error: resource Pod/default/lele-shop-web-test-page not ready. status: Failed, message: pod lele-shop-web-test-page failed
```

`helm status` still says `deployed`: Helm knows what it installed, not whether it works. That is exactly what the
test adds. Note that `kubectl scale` changed the Deployment behind Helm's back; the next `helm upgrade` would set
the replicas back to the chart's value. Restore it and test once more:

```bash
kubectl scale deployment lele-shop-web --replicas=1
kubectl rollout status deployment/lele-shop-web --timeout=120s
helm test lele
```

```text
deployment.apps/lele-shop-web scaled
deployment "lele-shop-web" successfully rolled out
NAME: lele
LAST DEPLOYED: Tue Dec 22 09:11:03 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
TEST SUITE:     lele-shop-web-test-page
Last Started:   Tue Dec 22 09:11:24 2026
Last Completed: Tue Dec 22 09:11:26 2026
Phase:          Succeeded
```

Keep the release for lesson 3.

### In CI

The `kubernetes` workflow of this repository runs, for every chart: `helm lint --strict`, then `helm template`
piped to kubeconform, then `helm template` piped to `kubectl apply --dry-run=server` on a Kind cluster. Every
Kustomize overlay goes through `kubectl kustomize` and the same two validations. A broken template fails the pull
request before anyone installs it.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--linting-and-testing-charts).

## Further reading

- [Schema files](https://helm.sh/docs/topics/charts/#schema-files), from the official documentation.
- [Chart tests](https://helm.sh/docs/topics/chart_tests/).
- [Chart Testing (`ct`)](https://github.com/helm/chart-testing), the tool that lints and installs changed charts in
  larger chart repositories.
