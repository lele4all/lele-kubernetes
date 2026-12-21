# PostgreSQL in the cluster

The LeLe Shop catalog service stores its products in PostgreSQL. In `lele-docker` the database ran with Docker
Compose and a named volume. Here you run the same official image as a one-replica StatefulSet, with its credentials
in a Secret and its data on a claim, and prove that the data survives.

## Learning objectives

- Run PostgreSQL with the official `postgres:18-alpine` image as a non-root StatefulSet.
- Connect to it with `psql`, by Pod name and through its DNS name.
- Show that the data survives a deleted Pod and a deleted StatefulSet, and say what would destroy it.

## Explanation

[`examples/postgres/postgres-secret.yaml`](examples/postgres/postgres-secret.yaml) holds the user, a fake password,
and the database name. The image reads them as `POSTGRES_USER`, `POSTGRES_PASSWORD`, and `POSTGRES_DB` on the first
start, to create the database. [`examples/postgres/postgres.yaml`](examples/postgres/postgres.yaml) contains:

| Part | Why |
| --- | --- |
| Headless Service `postgres` | A stable DNS name for the Pod: `postgres-0.postgres` |
| `replicas: 1` | One PostgreSQL server. Replication needs more than more Pods (level 03) |
| `runAsUser: 70`, `fsGroup: 70` | The image's `postgres` user, so nothing runs as root, and the volume is writable by it |
| `readOnlyRootFilesystem: true` with `emptyDir` for `/var/run/postgresql` and `/tmp` | Only the data directory and two scratch folders are writable |
| Claim `data` mounted at `/var/lib/postgresql` | PostgreSQL 18 images keep their data in `/var/lib/postgresql/18/docker`, below it |
| `startupProbe`, `readinessProbe`, `livenessProbe` with `pg_isready -h 127.0.0.1` | Traffic only when the server accepts connections. TCP, because during initialization the server listens only on its socket |
| Requests and limits | PostgreSQL uses memory for caches: a limit protects the node |

## Example

```bash
kubectl apply -f 04-configuration-and-storage/02-intermediate/examples/postgres/postgres-secret.yaml -f 04-configuration-and-storage/02-intermediate/examples/postgres/postgres.yaml
kubectl rollout status statefulset/postgres --timeout=180s
kubectl get pods,pvc -l app=postgres
```

```text
secret/postgres created
service/postgres created
statefulset.apps/postgres created
Waiting for 1 pods to be ready...
partitioned roll out complete: 1 new pods have been updated...
NAME             READY   STATUS    RESTARTS   AGE
pod/postgres-0   1/1     Running   0          15s

NAME                                    STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
persistentvolumeclaim/data-postgres-0   Bound    pvc-c9255d9b-7669-4b60-8086-91a1c9891015   1Gi        RWO            standard       <unset>                 15s
```

The claim template `data` became `data-postgres-0`. Check the logs and the user:

```bash
kubectl logs postgres-0 | tail -n 3
kubectl exec postgres-0 -- id
```

```text
2026-12-21 21:20:51.884 UTC [1] LOG:  listening on Unix socket "/run/postgresql/.s.PGSQL.5432"
2026-12-21 21:20:51.888 UTC [71] LOG:  database system was shut down at 2026-12-21 21:20:51 UTC
2026-12-21 21:20:51.893 UTC [1] LOG:  database system is ready to accept connections
uid=70(postgres) gid=70(postgres) groups=70(postgres)
```

### Store some data

Inside the Pod, `psql` connects over the local socket without a password:

```bash
kubectl exec postgres-0 -- psql -U shop -d shop -c 'CREATE TABLE products (id serial PRIMARY KEY, name text NOT NULL);'
kubectl exec postgres-0 -- psql -U shop -d shop -c "INSERT INTO products (name) VALUES ('Kubernetes mug'), ('Gateway hoodie');"
kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT * FROM products;'
```

```text
CREATE TABLE
INSERT 0 2
 id |      name
----+----------------
  1 | Kubernetes mug
  2 | Gateway hoodie
(2 rows)

```

An application connects over the network, by DNS name and with the password, like this:

```bash
kubectl exec postgres-0 -- sh -c 'PGPASSWORD="$POSTGRES_PASSWORD" psql -h postgres-0.postgres -U shop -d shop -c "SELECT count(*) FROM products;"'
```

```text
 count
-------
     2
(1 row)

```

### Replace the Pod

```bash
kubectl delete pod postgres-0
kubectl wait --for=condition=Ready pod/postgres-0 --timeout=180s
kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT * FROM products;'
kubectl logs postgres-0 | grep -iE "skipping initialization|ready to accept" | tail -n 2
```

```text
pod "postgres-0" deleted from default namespace
pod/postgres-0 condition met
 id |      name
----+----------------
  1 | Kubernetes mug
  2 | Gateway hoodie
(2 rows)

PostgreSQL Database directory appears to contain a database; Skipping initialization
2026-12-21 21:20:55.989 UTC [1] LOG:  database system is ready to accept connections
```

The new Pod found an existing database on `data-postgres-0` and skipped initialization. The data directory is there:

```bash
kubectl exec postgres-0 -- ls /var/lib/postgresql/18/docker | head -n 5
```

```text
PG_VERSION
base
global
pg_commit_ts
pg_dynshmem
```

`POSTGRES_PASSWORD` is only used on the **first** start. Changing the Secret later does not change the password of
an existing database: you change it with SQL, then update the Secret. Keep the database running for exercise 4.

> **In production:** a database in the cluster needs backups that leave the cluster, monitoring, tested restores, and
> a plan for upgrades and failover. Many teams use a managed database (such as Amazon RDS, in `lele-aws`) or an
> operator instead of a hand-written StatefulSet. Writing one by hand, as here, is how you learn what those tools do.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--postgresql-in-the-cluster).

## Further reading

- [The `postgres` image](https://hub.docker.com/_/postgres), its environment variables and initialization scripts.
- [Run a replicated stateful application](https://kubernetes.io/docs/tasks/run-application/run-replicated-stateful-application/),
  from the official documentation (with MySQL).
- [CloudNativePG](https://cloudnative-pg.io/), a PostgreSQL operator.
