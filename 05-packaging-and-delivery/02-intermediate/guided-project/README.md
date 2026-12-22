# Guided project: the LeLe Shop catalog on Kind

Deploy the LeLe Shop catalog service, the same FastAPI service and PostgreSQL database you ran with Docker Compose in
[`lele-docker`](https://github.com/lele4all/lele-docker/tree/main/04-docker-compose/02-intermediate/guided-project),
to Kubernetes. You start from plain manifests, package them as a Helm chart, expose the catalog through the shop's
Gateway, operate it through upgrades and failures, and finish with a CI job that installs and tests the chart on a fresh
Kind cluster.

## Problem statement

The LeLe Shop team runs its catalog with Docker Compose on one machine. The shop is moving to Kubernetes, and the team
asks you to deliver the catalog so that:

- any engineer can install it on a cluster with one command, without editing YAML;
- it is reachable at `catalog.shop.local` through the shop's shared Gateway;
- a bad release can be rolled back in seconds, and the data survives Pod restarts;
- every change to the chart is installed and tested automatically before it is merged.

The application must not change: you use the image that `lele-docker` publishes, by version and digest.

## What you will build

- Plain manifests for the catalog and its PostgreSQL StatefulSet, as a baseline.
- The Helm chart [`lele-shop-catalog`](charts/lele-shop-catalog/), with a values schema, a generated database
  password, an optional `HTTPRoute`, and a Helm test.
- [`values-dev.yaml`](values-dev.yaml) for your Kind cluster and [`ci/ci-values.yaml`](charts/lele-shop-catalog/ci/ci-values.yaml)
  for CI.
- The `Guided project end to end` job in [`.github/workflows/kubernetes.yml`](../../../.github/workflows/kubernetes.yml).

## Steps

| # | Step | Time |
| --- | --- | --- |
| 1 | [Run the catalog with plain manifests](steps/01-plain-manifests.md) | 1 h 30 min |
| 2 | [A Helm chart](steps/02-a-helm-chart.md) | 2 h 30 min |
| 3 | [Expose it through the Gateway](steps/03-expose-through-the-gateway.md) | 1 h 30 min |
| 4 | [Upgrade, roll back, and recover](steps/04-upgrade-roll-back-and-recover.md) | 1 h 30 min |
| 5 | [Continuous integration](steps/05-continuous-integration.md) | 1 h |

Then try the challenge: [keep the catalog available when a node fails](../challenges/01-survive-a-node-failure.md)
(about 2 hours).

## How to run

You need the tools from [`01-cluster-basics/00-prerequisites`](../../../01-cluster-basics/00-prerequisites/README.md) and Helm 4.3.3 ([`05-packaging-and-delivery/00-prerequisites`](../../00-prerequisites/README.md)), and about 8 GB of
RAM for Docker. Run every command from the root of your clone.

```bash
kind create cluster --config kind/single-node.yaml
helm install shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog --wait --timeout 5m
helm test shop --logs
```

For the Gateway, follow [step 3](steps/03-expose-through-the-gateway.md) and install with
`-f 05-packaging-and-delivery/02-intermediate/guided-project/values-dev.yaml`.

## Expected results

- `helm install` ends with `STATUS: deployed`, and `helm test shop --logs` ends with `Phase: Succeeded` and
  `catalog OK`.
- `curl -H "Host: catalog.shop.local" http://localhost:8080/products` through the Envoy port-forward returns the three
  seed products: the LeLe mug, sticker pack, and hoodie.
- A data change survives `kubectl delete pod shop-catalog-db-0`.
- An upgrade to an image that does not exist is rolled back by `--rollback-on-failure`, and the catalog keeps
  answering.
- The `Guided project end to end` job is green on your pull request.

## Cleanup

```bash
helm uninstall shop
kubectl delete pvc -l app.kubernetes.io/instance=shop
kind delete cluster --name lele
```

The second command matters: Helm does not delete the claims a StatefulSet creates (see
[step 4](steps/04-upgrade-roll-back-and-recover.md#the-uninstall-trap)).

## Architecture

### Context

```mermaid
flowchart LR
    shopper["Shopper or engineer<br/>[Person]"]
    platform["Platform team<br/>[Person]<br/>owns the Gateway"]
    catalog["LeLe Shop catalog<br/>[Software system]<br/>lists and adds products"]
    ghcr["GitHub Container Registry<br/>[External system]<br/>lele-docker publishes the image"]
    ci["GitHub Actions<br/>[External system]<br/>installs and tests the chart"]

    shopper -- "HTTP, catalog.shop.local" --> catalog
    platform -- "runs the shared Gateway" --> catalog
    catalog -- "pulls the image by digest" --> ghcr
    ci -- "helm install and helm test on Kind" --> catalog
```

### Containers

```mermaid
flowchart LR
    client["Client<br/>[curl or browser]"]
    subgraph platform["Platform, namespace envoy-gateway-system"]
        envoy["Envoy proxy<br/>[Gateway shop, listener http]"]
    end
    subgraph release["Helm release shop, namespace default"]
        route["HTTPRoute shop-catalog<br/>[catalog.shop.local, PathPrefix /]"]
        svc["Service shop-catalog<br/>[ClusterIP, port 80]"]
        api["Catalog API<br/>[Deployment, FastAPI, port 8000]"]
        dbsvc["Service shop-catalog-db<br/>[headless, port 5432]"]
        db["PostgreSQL 18<br/>[StatefulSet, 1 replica]"]
        secret["Secret shop-catalog-db<br/>[generated password]"]
        test["Test Pod<br/>[Helm test hook]"]
    end

    client -- "HTTP" --> envoy
    envoy -- "routes by host name" --> route
    route --> svc
    svc --> api
    test -- "GET /health and /products" --> svc
    api -- "SQL" --> dbsvc
    dbsvc --> db
    secret -. "env" .-> api
    secret -. "env" .-> db
```

### Deployment

```mermaid
flowchart TB
    subgraph laptop["Your computer, Docker"]
        subgraph kind["Kind cluster lele, Kubernetes 1.37"]
            subgraph node["Node lele-control-plane"]
                envoypod["Envoy proxy Pod"]
                api1["shop-catalog Pod 1"]
                api2["shop-catalog Pod 2"]
                dbpod["shop-catalog-db-0 Pod"]
                pv[("PersistentVolume<br/>local-path, 1Gi")]
            end
        end
        pf["kubectl port-forward 8080"]
    end

    pf --> envoypod
    envoypod --> api1
    envoypod --> api2
    api1 --> dbpod
    api2 --> dbpod
    dbpod --> pv
```

## Engineering Decisions

| Decision | Why | Trade-off |
| --- | --- | --- |
| Reuse the `lele-docker` image, pinned by tag **and** digest ([ADR-0012](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0012-sharing-application-images-between-repositories.md)) | The digest makes every install pull exactly the bytes that were tested; the tag tells people which version it is. The schema rejects `latest` and a malformed digest. | A new image version needs a pull request here. That is the point: the CI job tests it first. |
| The chart brings an `HTTPRoute`, not a Gateway | The Gateway is shared infrastructure owned by the platform team ([ADR-0006](../../../docs/adr/0006-gateway-api-implementation-for-kind.md)). Application charts only attach to it, the role split the Gateway API was designed for. | `route.enabled` is `false` by default, so a fresh install has no external access until you turn it on. |
| A generated password, kept with `lookup`, or `database.existingSecret` | Nobody writes a password into a values file or a Git repository. `lookup` keeps the same password across upgrades. | `lookup` returns nothing in `helm template` and dry runs, and an uninstall deletes the Secret but not the data (step 4). Real environments should use `existingSecret` from a secret manager. |
| A hand-written, single-replica PostgreSQL StatefulSet ([ADR-0004](../../../docs/adr/0004-guided-project-deployment.md)) | It reuses topic `04` and shows every moving part: claim, probes, init script, security context. | No replication, failover, or backups. Production teams use a managed database or an operator such as CloudNativePG (planned for level `03`). |
| Readiness checks `/health`; liveness only checks the TCP port | A database outage takes the catalog out of the Service without restarting it in a loop. | A catalog Pod with a broken database connection pool stays alive until someone notices. |
| `init.sql` copied from `lele-docker` into the chart's `files/` | The chart is self-contained and installs offline from this repository. | Two copies of the schema can drift. A schema change in `lele-docker` must come here with the image update. |
| A values schema with `additionalProperties: false` | A typo such as `replicacount` fails at install time instead of being silently ignored. | Every new value needs a schema change too. |
| CI values in `ci/` inside the chart | The chart-testing convention: one place for the values CI uses, ignored when the chart is packaged. | The CI job installs a smaller footprint than `dev`, so it does not test the Gateway route. `kubectl apply --dry-run=server` checks the route instead. |
| The chart is not published to an OCI registry yet | Nobody outside this repository installs it, and publishing needs versioning and signing rules. | Learners install it from the folder. Charts in OCI registries are planned for level `03-advanced`. |

## Limitations and future improvements

- **The database is a single point of failure.** One PostgreSQL Pod, one claim on one node. The challenge makes the
  catalog survive a node failure, but not the database. Next: an operator with replicas, or a managed database.
- **No backups.** Run `pg_dump` on a schedule, with a `CronJob`, to storage outside the cluster (topic `04`,
  exercise 4 shows the manual version), or use an operator's backups.
- **No `NetworkPolicy`.** Anything in the cluster can reach PostgreSQL. Allow only the catalog Pods (topic `03`).
- **No TLS.** The listener is plain HTTP. A real shop adds an HTTPS listener, with certificates from cert-manager.
- **No autoscaling or observability.** A `HorizontalPodAutoscaler`, metrics, and dashboards are the next production
  steps.
- **Releases are manual.** Charts in OCI registries and a first look at GitOps are planned for level `03-advanced` of
  this topic.

## Interview Talking Points

- **"Why pin an image by digest if it already has a version tag?"** Tags can be moved, digests cannot. With
  `tag@digest`, the cluster runs the bytes CI tested, and people can still read the version. A schema rule enforces it.
- **"How do you keep secrets out of your Helm values?"** The chart generates the password once and keeps it with
  `lookup`, or references an existing Secret that a secret manager creates. I can explain the uninstall trap this
  causes and why production uses `existingSecret`.
- **"Why are readiness and liveness different here?"** Readiness answers "can this Pod serve now?", so it depends on
  the database. Liveness answers "is this process stuck?", and restarting the catalog never fixes a database outage.
- **"Who owns the Gateway?"** The platform team. Application teams own `HTTPRoute`s. This is the role model of the
  Gateway API, and it keeps one team from breaking another team's listeners.
- **"How do you make a Helm release safe to upgrade?"** `--wait` with readiness probes, `--rollback-on-failure`, a
  values schema, and a Helm test in CI on a real cluster. I showed a bad digest roll back by itself while the catalog
  kept serving.
- **"Would you run PostgreSQL like this in production?"** No. It is a single replica with no backups. I would use a
  managed database or an operator, and I can explain what a StatefulSet does and does not give you.
- **"What does your CI prove?"** That the chart lints, renders valid objects for every values file, passes a server-side
  dry run and a security scan, installs on a fresh cluster, and answers real HTTP requests.
