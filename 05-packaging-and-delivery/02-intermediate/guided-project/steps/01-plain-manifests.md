# Step 1: Run the catalog with plain manifests

Before packaging anything, run the catalog service and its database with the plain manifests you learned to write in
topics `02` to `04`. This step is the baseline that the chart replaces in step 2.

You apply: Deployments and probes ([`02-workloads`](../../../../02-workloads/README.md)), Services
([`03-networking`](../../../../03-networking/README.md)), Secrets, ConfigMaps, and a PostgreSQL StatefulSet
([`04-configuration-and-storage`](../../../../04-configuration-and-storage/README.md)).

## What the manifests contain

| File | Objects |
| --- | --- |
| [`catalog-db-secret.yaml`](../manifests/catalog-db-secret.yaml) | The Secret `catalog-db` with `POSTGRES_USER`, `POSTGRES_PASSWORD` (an obviously fake value), and `POSTGRES_DB` |
| [`catalog-db.yaml`](../manifests/catalog-db.yaml) | A ConfigMap with `init.sql` (the schema and three products, copied from `lele-docker`), a headless Service, and the PostgreSQL 18 StatefulSet from topic `04` |
| [`catalog.yaml`](../manifests/catalog.yaml) | The catalog Service (port 80 to 8000) and a Deployment with 2 replicas of the published image |

The catalog image is `ghcr.io/lele4all/lele-shop-catalog:1.0.0@sha256:2fed9224…`: a version tag **and** a digest, as
[ADR-0012](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0012-sharing-application-images-between-repositories.md)
in `lele-playground` requires. The digest is what Kubernetes pulls; the tag is for people.

The two probes do different jobs:

- **Readiness** calls `/health`, which returns `503` when the database does not answer. A Pod that cannot reach the
  database leaves the Service until it can.
- **Liveness** only opens a TCP connection. If it called `/health`, a database outage would make Kubernetes restart
  every catalog Pod, which would not fix anything.

## Run it

From the root of your clone, on the cluster from [`kind/single-node.yaml`](../../../../kind/single-node.yaml):

```bash
kubectl apply -f 05-packaging-and-delivery/02-intermediate/guided-project/manifests/
kubectl rollout status statefulset/catalog-db --timeout=180s
kubectl rollout status deployment/catalog --timeout=180s
kubectl get pods,services,pvc -l app.kubernetes.io/part-of=lele-shop
```

```text
secret/catalog-db created
configmap/catalog-db-init created
service/catalog-db created
statefulset.apps/catalog-db created
service/catalog created
deployment.apps/catalog created
Waiting for 1 pods to be ready...
partitioned roll out complete: 1 new pods have been updated...
Waiting for deployment "catalog" rollout to finish: 0 of 2 updated replicas are available...
Waiting for deployment "catalog" rollout to finish: 1 of 2 updated replicas are available...
deployment "catalog" successfully rolled out
NAME                          READY   STATUS    RESTARTS   AGE
pod/catalog-97486dc44-ldfdm   1/1     Running   0          16s
pod/catalog-97486dc44-zn27s   1/1     Running   0          16s
pod/catalog-db-0              1/1     Running   0          16s

NAME                 TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)    AGE
service/catalog      ClusterIP   10.96.247.197   <none>        80/TCP     16s
service/catalog-db   ClusterIP   None            <none>        5432/TCP   16s
```

The claim `data-catalog-db-0` exists too: it has no `part-of` label because the StatefulSet creates it from its
template. Check that the node pulled exactly the published image:

```bash
kubectl get pods -l app.kubernetes.io/name=catalog -o jsonpath="{.items[0].status.containerStatuses[0].imageID}"; echo
```

```text
ghcr.io/lele4all/lele-shop-catalog@sha256:2fed9224c195067c9057263052406f568bb0c44e702201d9d5b4722e93e0baa1
```

## Use it

Start `kubectl port-forward service/catalog 8080:80` in a second terminal, then:

```bash
curl -s http://localhost:8080/health; echo
curl -s http://localhost:8080/products; echo
curl -s -X POST http://localhost:8080/products -H 'Content-Type: application/json' -d '{"name": "Kubernetes mug", "price": "14.90"}'; echo
```

```text
{"status":"ok","version":"1.0.0"}
[{"id":1,"name":"LeLe mug","price":"12.90"},{"id":2,"name":"LeLe sticker pack","price":"4.50"},{"id":3,"name":"LeLe hoodie","price":"49.00"}]
{"id":4,"name":"Kubernetes mug","price":"14.90"}
```

The three products come from `init.sql`, which PostgreSQL ran on the empty volume. Now replace the database Pod and
check that the new product survived:

```bash
kubectl delete pod catalog-db-0
kubectl wait --for=condition=Ready pod/catalog-db-0 --timeout=180s
kubectl wait --for=condition=Ready pods -l app.kubernetes.io/name=catalog --timeout=120s
curl -s http://localhost:8080/products; echo
```

```text
pod "catalog-db-0" deleted from default namespace
pod/catalog-db-0 condition met
pod/catalog-97486dc44-ldfdm condition met
pod/catalog-97486dc44-zn27s condition met
[{"id":1,"name":"LeLe mug","price":"12.90"},{"id":2,"name":"LeLe sticker pack","price":"4.50"},{"id":3,"name":"LeLe hoodie","price":"49.00"},{"id":4,"name":"Kubernetes mug","price":"14.90"}]
```

If the port-forward stopped while the Pods changed, start it again. The `Kubernetes mug` is still there: the data lives
on the claim, not in the Pod.

## What is wrong with this

It works, but look at what a second environment would need: a copy of all three files, a different password, a
different replica count, and nothing to roll back with. The password sits in Git, and every name (`catalog`,
`catalog-db`) is fixed, so a second copy cannot run in the same namespace. Step 2 fixes all of this with a chart.

Clean up, including the claim, which `kubectl delete -f` leaves behind:

```bash
kubectl delete -f 05-packaging-and-delivery/02-intermediate/guided-project/manifests/
kubectl delete pvc data-catalog-db-0
```

```text
secret "catalog-db" deleted from default namespace
configmap "catalog-db-init" deleted from default namespace
service "catalog-db" deleted from default namespace
statefulset.apps "catalog-db" deleted from default namespace
service "catalog" deleted from default namespace
deployment.apps "catalog" deleted from default namespace
persistentvolumeclaim "data-catalog-db-0" deleted from default namespace
```

Next: [step 2, a Helm chart](02-a-helm-chart.md).
