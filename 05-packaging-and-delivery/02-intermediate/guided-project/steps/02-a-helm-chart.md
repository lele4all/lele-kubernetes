# Step 2: A Helm chart

Turn the three manifests of step 1 into one chart, [`charts/lele-shop-catalog`](../charts/lele-shop-catalog/), that
installs the whole catalog as one release, with names that follow the release, a password nobody has to write down, and
values that are checked before anything reaches the cluster.

You apply: [your first chart](../../../01-beginner/02-your-first-helm-chart.md),
[values and templates](../../../01-beginner/03-values-and-templates.md), and
[linting and testing charts](../../02-linting-and-testing-charts.md).

## The chart

| File | What it does |
| --- | --- |
| [`Chart.yaml`](../charts/lele-shop-catalog/Chart.yaml) | Chart `0.1.0`, `appVersion` `1.0.0`: the catalog image version |
| [`values.yaml`](../charts/lele-shop-catalog/values.yaml) | Defaults: 2 catalog Pods, the image by tag and digest, PostgreSQL settings, the route (off) |
| [`values.schema.json`](../charts/lele-shop-catalog/values.schema.json) | Rejects a missing or malformed digest, `latest`, 0 replicas, invalid database names, and unknown keys |
| [`templates/_helpers.tpl`](../charts/lele-shop-catalog/templates/_helpers.tpl) | Names (`<release>-catalog`, `<release>-catalog-db`), labels, and the shared container security context |
| [`templates/db-secret.yaml`](../charts/lele-shop-catalog/templates/db-secret.yaml) | The database Secret, with a generated password (see below) |
| [`templates/db-*.yaml`](../charts/lele-shop-catalog/templates/) | The `init.sql` ConfigMap (from [`files/init.sql`](../charts/lele-shop-catalog/files/init.sql)), the headless Service, and the StatefulSet |
| [`templates/catalog-*.yaml`](../charts/lele-shop-catalog/templates/) | The catalog Deployment and Service, as in step 1 |
| [`templates/httproute.yaml`](../charts/lele-shop-catalog/templates/httproute.yaml) | Only with `route.enabled`: step 3 |
| [`templates/tests/test-catalog.yaml`](../charts/lele-shop-catalog/templates/tests/test-catalog.yaml) | The Helm test: `/health` must say `ok` and `/products` must contain the seed data |
| [`ci/ci-values.yaml`](../charts/lele-shop-catalog/ci/ci-values.yaml) | Values for CI: step 5 |

### The password

The step 1 Secret had a password in Git. The chart has none. When neither `database.password` nor
`database.existingSecret` is set, [`db-secret.yaml`](../charts/lele-shop-catalog/templates/db-secret.yaml) does this:

1. `lookup` reads the release's Secret from the cluster, if it exists.
2. If it exists, the template keeps its password. Otherwise it generates 24 random characters with `randAlphaNum`.

Without step 1, every `helm upgrade` would generate a new password, but PostgreSQL only reads `POSTGRES_PASSWORD`
when it creates the database, so the catalog would be locked out after the first upgrade. In a real environment, set
`database.existingSecret` to a Secret created by your secret manager instead. Step 4 shows what happens when the
Secret is gone but the data is not.

## Check before you install

```bash
helm lint --strict 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog
helm template shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog --show-only templates/catalog-deployment.yaml | grep -E 'image:|DB_HOST' -A1
```

```text
==> Linting 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog
[INFO] Chart.yaml: icon is recommended

1 chart(s) linted, 0 chart(s) failed
          image: "ghcr.io/lele4all/lele-shop-catalog:1.0.0@sha256:2fed9224c195067c9057263052406f568bb0c44e702201d9d5b4722e93e0baa1"
          imagePullPolicy: IfNotPresent
--
            - name: DB_HOST
              value: shop-catalog-db
```

The chart refuses contradictory or malformed values before rendering anything:

```bash
helm template shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog --set database.password=x --set database.existingSecret=y
helm template shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog --set catalog.image.digest=1.0.0
```

```text
Error: execution error at (lele-shop-catalog/templates/db-secret.yaml:2:4): set database.password or database.existingSecret, not both

Use --debug flag to render out invalid YAML
Error: values don't meet the specifications of the schema(s) in the following chart(s):
lele-shop-catalog:
- at '/catalog/image/digest': '1.0.0' does not match pattern '^sha256:[a-f0-9]{64}$'
```

The first error comes from the template's `fail` function, the second from the schema.

## Install and test

```bash
helm install shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog --wait --timeout 5m
kubectl get pods,services,pvc -l app.kubernetes.io/instance=shop
```

```text
NAME: shop
LAST DEPLOYED: Tue Dec 22 10:17:47 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
NOTES:
The LeLe Shop catalog 1.0.0 is installed as release shop, with 2 catalog Pod(s) and one PostgreSQL Pod.

Check it from inside the cluster:
  helm test shop --logs

Open it from your computer:
  kubectl port-forward service/shop-catalog 8080:80
  curl http://localhost:8080/products
NAME                                READY   STATUS    RESTARTS   AGE
pod/shop-catalog-5d8f5d99c5-jthdg   1/1     Running   0          12s
pod/shop-catalog-5d8f5d99c5-z6zjn   1/1     Running   0          12s
pod/shop-catalog-db-0               1/1     Running   0          12s

NAME                      TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)    AGE
service/shop-catalog      ClusterIP   10.96.118.158   <none>        80/TCP     12s
service/shop-catalog-db   ClusterIP   None            <none>        5432/TCP   12s

NAME                                           STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
persistentvolumeclaim/data-shop-catalog-db-0   Bound    pvc-0e226991-539d-4e42-801e-cb553fe22ba1   1Gi        RWO            standard       <unset>                 12s
```

`--wait` returned only when the database and both catalog Pods were ready. This time the claim has the release's
labels too: the chart puts them on the claim template.

```bash
helm test shop --logs
```

```text
NAME: shop
LAST DEPLOYED: Tue Dec 22 10:17:47 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
TEST SUITE:     shop-catalog-test
Last Started:   Tue Dec 22 10:17:59 2026
Last Completed: Tue Dec 22 10:18:03 2026
Phase:          Succeeded

POD LOGS: shop-catalog-test (smoke)
GET /health: {"status":"ok","version":"1.0.0"}
GET /products: [{"id":1,"name":"LeLe mug","price":"12.90"},{"id":2,"name":"LeLe sticker pack","price":"4.50"},{"id":3,"name":"LeLe hoodie","price":"49.00"}]
catalog OK
```

The test Pod called the catalog through its Service, which reached PostgreSQL with the generated password:

```bash
kubectl get secret shop-catalog-db -o jsonpath="{.data.POSTGRES_PASSWORD}" | base64 -d | wc -c
```

```text
24
```

Keep the release: step 3 upgrades it.

Next: [step 3, expose it through the Gateway](03-expose-through-the-gateway.md).
