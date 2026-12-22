# Step 5: Continuous integration

Make the chart prove itself on every pull request: lint it, validate what it renders, and install it on a fresh Kind
cluster where the Helm test must pass. A broken template or a broken image never reaches `main`.

You apply: [linting and testing charts](../../02-linting-and-testing-charts.md), and the CI habits of `lele-docker`'s
guided project.

## Values for CI

CI needs a smaller footprint than your laptop and no Gateway. [`ci/ci-values.yaml`](../charts/lele-shop-catalog/ci/ci-values.yaml)
holds those values inside the chart, following the [chart-testing](https://github.com/helm/chart-testing) convention
(`ci/*-values.yaml`). [`.helmignore`](../charts/lele-shop-catalog/.helmignore) keeps the folder out of a packaged
chart.

```yaml
catalog:
  replicaCount: 1
database:
  storage:
    size: 256Mi
route:
  enabled: false
```

## What the `kubernetes` workflow does with the chart

| Job | For this chart |
| --- | --- |
| Lint charts and build overlays | `helm lint --strict` and `helm template \| kubeconform`, once per `ci/*-values.yaml` file |
| Dry-run lesson examples on Kind | `helm template` piped to `kubectl apply --dry-run=server`, so the API server checks every object |
| Scan (Trivy) | Renders the chart and fails on CRITICAL or HIGH misconfigurations |
| Guided project end to end | Creates the lesson cluster, installs the chart with `--wait`, runs `helm test`, prints Pods, events, and logs if anything fails, and deletes the cluster |

The end-to-end job is in [`.github/workflows/kubernetes.yml`](../../../../.github/workflows/kubernetes.yml).
Its two important steps are the commands you can run yourself:

```bash
helm install shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog -f 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog/ci/ci-values.yaml --wait --timeout 5m
helm test shop --logs
```

```text
NAME: shop
LAST DEPLOYED: Tue Dec 22 10:21:54 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
NOTES:
The LeLe Shop catalog 1.0.0 is installed as release shop, with 1 catalog Pod(s) and one PostgreSQL Pod.

Check it from inside the cluster:
  helm test shop --logs

Open it from your computer:
  kubectl port-forward service/shop-catalog 8080:80
  curl http://localhost:8080/products
NAME: shop
LAST DEPLOYED: Tue Dec 22 10:21:54 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
TEST SUITE:     shop-catalog-test
Last Started:   Tue Dec 22 10:22:05 2026
Last Completed: Tue Dec 22 10:22:08 2026
Phase:          Succeeded

POD LOGS: shop-catalog-test (smoke)
GET /health: {"status":"ok","version":"1.0.0"}
GET /products: [{"id":1,"name":"LeLe mug","price":"12.90"},{"id":2,"name":"LeLe sticker pack","price":"4.50"},{"id":3,"name":"LeLe hoodie","price":"49.00"}]
catalog OK
```

Any non-zero exit code fails the job: a Pod that never gets ready makes `--wait` time out, and a wrong answer makes the
test Pod fail.

## When the image changes

`lele-docker` publishes a new catalog version as a new tag and digest. Updating it here is one reviewed pull request:
change `catalog.image.tag`, `catalog.image.digest`, and `appVersion` together, bump the chart `version`, and let
the end-to-end job prove the new image works with this chart. The schema rejects a tag without a valid digest.

Clean up your own cluster when you are done:

```bash
helm uninstall shop
kubectl delete pvc -l app.kubernetes.io/instance=shop
```

```text
release "shop" uninstalled
persistentvolumeclaim "data-shop-catalog-db-0" deleted from default namespace
```

Back to the [guided project overview](../README.md), or on to the
[challenge](../../challenges/01-survive-a-node-failure.md).
