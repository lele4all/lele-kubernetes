# Challenge: keep the data

A teammate wrote a PostgreSQL StatefulSet for the LeLe Shop orders. It starts, it passes its probes, and it answers
queries. Then the node restarts the Pod, and every order is gone.

[`keep-the-data/postgres.yaml`](keep-the-data/postgres.yaml) is that StatefulSet. Apply it with the `postgres` Secret
from [lesson 4](../04-postgresql.md), on a cluster where no `data-postgres-0` claim is left from the lesson. If you
deleted the Secret, apply
[`postgres-secret.yaml`](../examples/postgres/postgres-secret.yaml) again first.

```bash
kubectl apply -f 04-configuration-and-storage/02-intermediate/challenges/keep-the-data/postgres.yaml
kubectl rollout status statefulset/postgres --timeout=180s
kubectl exec postgres-0 -- psql -U shop -d shop -c 'CREATE TABLE orders (id serial PRIMARY KEY); INSERT INTO orders DEFAULT VALUES;'
kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT count(*) FROM orders;'
kubectl delete pod postgres-0
kubectl wait --for=condition=Ready pod/postgres-0 --timeout=180s
kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT count(*) FROM orders;'
```

```text
service/postgres created
statefulset.apps/postgres created
Waiting for 1 pods to be ready...
partitioned roll out complete: 1 new pods have been updated...
CREATE TABLE
INSERT 0 1
 count
-------
     1
(1 row)

pod "postgres-0" deleted from default namespace
pod/postgres-0 condition met
ERROR:  relation "orders" does not exist
LINE 1: SELECT count(*) FROM orders;
                             ^
command terminated with exit code 1
```

The table was there before the Pod was replaced, and gone after it.

## Requirements

1. Find out why the data is lost. Do not compare the file with the lesson's manifest until you have a theory.
2. Fix `keep-the-data/postgres.yaml` so that the database keeps its data. Change only the storage: keep the image, the
   security context, the probes, and the resources as they are.
3. Each replica must get its own volume of 1Gi from the cluster's default StorageClass. Do not create a PersistentVolume
   by hand, and do not use `hostPath`.
4. Write down, in one or two sentences, which command would still destroy the data after your fix, and why.

## Acceptance criteria

- After `kubectl delete pod postgres-0`, the `orders` table still has its row.
- After `kubectl delete -f` of your manifest and `kubectl apply -f` of it again, the row is still there, and
  `kubectl get pvc` showed the claim while the StatefulSet was gone.
- `kubectl get pvc` lists one claim for `postgres-0`, `Bound`, with a capacity of `1Gi` and the class `standard`.
- `kubectl logs postgres-0` of the second Pod says that initialization was skipped, because the database already
  exists.
- Your sentence names the command and the reason (think about the reclaim policy of the StorageClass).

No solution is provided. Share your solution and your explanation in
[Discussions](https://github.com/lele4all/lele-playground/discussions) if you want feedback.

Clean up when you are done: delete your StatefulSet, its claim, and the `postgres` Secret.
