# Step 4: Upgrade, roll back, and recover

Run the catalog the way an on-call engineer would: scale it, survive a bad release, and learn the one mistake that
locks the catalog out of its own data.

You apply: [install, upgrade, and roll back](../../../01-beginner/04-install-upgrade-rollback.md), and
[StatefulSets and claims](../../../../04-configuration-and-storage/02-intermediate/03-statefulsets.md).

## Scale with an upgrade

```bash
helm upgrade shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog -f 05-packaging-and-delivery/02-intermediate/guided-project/values-dev.yaml --set catalog.replicaCount=3 --wait --timeout 5m > /dev/null
kubectl get deployment shop-catalog
```

```text
NAME           READY   UP-TO-DATE   AVAILABLE   AGE
shop-catalog   3/3     3            3           46s
```

Revision 3 runs 3 catalog Pods.

## A bad release

Someone publishes a values change with a digest that does not exist. With `--rollback-on-failure`, Helm gives the
release 90 seconds, then restores the last good revision by itself:

```bash
helm upgrade shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog -f 05-packaging-and-delivery/02-intermediate/guided-project/values-dev.yaml --set catalog.image.digest=sha256:0000000000000000000000000000000000000000000000000000000000000000 --rollback-on-failure --timeout 90s
helm history shop
```

```text
level=WARN msg="upgrade failed" name=shop error="resource Deployment/default/shop-catalog not ready. status: InProgress, message: Updated: 1/2\ncontext deadline exceeded"
Error: UPGRADE FAILED: release shop failed, and has been rolled back due to rollback-on-failure being set: resource Deployment/default/shop-catalog not ready. status: InProgress, message: Updated: 1/2
context deadline exceeded
REVISION  UPDATED                   STATUS      CHART                    APP VERSION  DESCRIPTION
1         Tue Dec 22 10:17:47 2026  superseded  lele-shop-catalog-0.1.0  1.0.0        Install complete
2         Tue Dec 22 10:18:12 2026  superseded  lele-shop-catalog-0.1.0  1.0.0        Upgrade complete
3         Tue Dec 22 10:18:26 2026  superseded  lele-shop-catalog-0.1.0  1.0.0        Upgrade complete
4         Tue Dec 22 10:18:33 2026  failed      lele-shop-catalog-0.1.0  1.0.0        Upgrade "shop" failed: resource Deployment/default/shop-catalog not ready. status: InProgress, message: Updated: ...
5         Tue Dec 22 10:20:04 2026  deployed    lele-shop-catalog-0.1.0  1.0.0        Rollback to 3
```

Two lessons in one output. The failed upgrade wanted `Updated: 1/2`, not 3: it did not repeat
`--set catalog.replicaCount=3`, so the replica count went back to the value in `values-dev.yaml` (level 01,
exercise 4). And revision 5 is a copy of revision 3, with 3 Pods again:

```bash
kubectl get pods -l app.kubernetes.io/instance=shop
helm test shop --logs
```

```text
NAME                            READY   STATUS        RESTARTS   AGE
shop-catalog-5bbd4665b7-c8c89   0/1     Terminating   0          98s
shop-catalog-5d8f5d99c5-hzw52   1/1     Running       0          8s
shop-catalog-5d8f5d99c5-jthdg   1/1     Running       0          2m25s
shop-catalog-5d8f5d99c5-z6zjn   1/1     Running       0          2m25s
shop-catalog-db-0               1/1     Running       0          2m25s
shop-catalog-test               0/1     Completed     0          2m13s
NAME: shop
LAST DEPLOYED: Tue Dec 22 10:20:04 2026
NAMESPACE: default
STATUS: deployed
REVISION: 5
DESCRIPTION: Rollback to 3
TEST SUITE:     shop-catalog-test
Last Started:   Tue Dec 22 10:20:12 2026
Last Completed: Tue Dec 22 10:20:14 2026
Phase:          Succeeded

POD LOGS: shop-catalog-test (smoke)
GET /health: {"status":"ok","version":"1.0.0"}
GET /products: [{"id":1,"name":"LeLe mug","price":"12.90"},{"id":2,"name":"LeLe sticker pack","price":"4.50"},{"id":3,"name":"LeLe hoodie","price":"49.00"},{"id":4,"name":"Gateway hoodie","price":"59.00"}]
catalog OK
```

The Pod with the bad image (`5bbd4665b7`) is terminating. During the whole incident the rolling update kept ready
Pods behind the Service, so the catalog kept answering. The `Gateway hoodie` from step 3 is still in the catalog.

## The database Pod goes away

```bash
kubectl delete pod shop-catalog-db-0
kubectl wait --for=condition=Ready pod/shop-catalog-db-0 --timeout=180s
kubectl wait --for=condition=Ready pods -l app.kubernetes.io/name=catalog --timeout=120s
```

```text
pod "shop-catalog-db-0" deleted from default namespace
pod/shop-catalog-db-0 condition met
pod/shop-catalog-5d8f5d99c5-hzw52 condition met
pod/shop-catalog-5d8f5d99c5-jthdg condition met
pod/shop-catalog-5d8f5d99c5-z6zjn condition met
```

With `kubectl port-forward service/shop-catalog 8080:80` in a second terminal:

```bash
curl -s http://localhost:8080/products; echo
```

```text
[{"id":1,"name":"LeLe mug","price":"12.90"},{"id":2,"name":"LeLe sticker pack","price":"4.50"},{"id":3,"name":"LeLe hoodie","price":"49.00"},{"id":4,"name":"Gateway hoodie","price":"59.00"}]
```

While the database restarts, `/health` returns `503`, so the catalog Pods can fail their readiness probe for a few
seconds and leave the Service. Nobody restarts them: their liveness probe only checks the port.

## The uninstall trap

Uninstall the release, and look at what stays:

```bash
helm uninstall shop
kubectl get pvc
```

```text
release "shop" uninstalled
NAME                     STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
data-shop-catalog-db-0   Bound    pvc-0e226991-539d-4e42-801e-cb553fe22ba1   1Gi        RWO            standard       <unset>                 2m35s
```

Helm deleted the Secret with the generated password, but **not** the claim: Helm did not create it, the StatefulSet did
(topic `04`). Now install the release again:

```bash
helm install shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog -f 05-packaging-and-delivery/02-intermediate/guided-project/values-dev.yaml --wait --timeout 90s
kubectl get pods -l app.kubernetes.io/instance=shop
kubectl logs statefulset/shop-catalog-db | grep -iE "FATAL|skipping" | tail -n 3
```

```text
Error: INSTALLATION FAILED: resource Deployment/default/shop-catalog not ready. status: InProgress, message: Available: 0/2
context deadline exceeded
NAME                            READY   STATUS      RESTARTS   AGE
shop-catalog-5d8f5d99c5-f895f   0/1     Running     0          90s
shop-catalog-5d8f5d99c5-v4mdn   0/1     Running     0          90s
shop-catalog-db-0               1/1     Running     0          90s
shop-catalog-test               0/1     Completed   0          101s
2026-12-22 10:21:45.247 UTC [240] FATAL:  password authentication failed for user "catalog"
2026-12-22 10:21:49.247 UTC [248] FATAL:  password authentication failed for user "catalog"
2026-12-22 10:21:50.246 UTC [249] FATAL:  password authentication failed for user "catalog"
```

The new release generated a **new** password, but PostgreSQL found an existing database on the old claim, skipped its
initialization, and kept the old password. The catalog Pods run but never become ready. (The old test Pod is still
there too: `helm uninstall` does not delete hook Pods kept by `before-hook-creation`.)

Two ways out, and the lesson:

- To keep the data, recreate the old password: impossible here, it was only in the deleted Secret. With
  `database.existingSecret`, the password lives outside the release and survives an uninstall.
- To start fresh, delete the release **and** the claim.

```bash
helm uninstall shop
kubectl delete pvc data-shop-catalog-db-0
```

```text
release "shop" uninstalled
persistentvolumeclaim "data-shop-catalog-db-0" deleted from default namespace
```

Generated passwords are convenient for a lab. For anything you care about, the password must live outside the
release, in a Secret created by your secret manager, and the data must have a backup outside the cluster (topic `04`,
exercise 4).

Next: [step 5, continuous integration](05-continuous-integration.md).
