# Exercises — 02 Intermediate

One exercise per lesson. Try each one before you open the solution. Run the commands from the root of your clone, on
the cluster from [`kind/single-node.yaml`](../../../kind/single-node.yaml).

## Exercise 1 — PersistentVolumeClaims and access modes

Lesson: [Volumes, PersistentVolumes, and PersistentVolumeClaims](../01-persistent-volumes.md)

`ReadWriteOnce` sounds like "one Pod at a time". Check what it really means.

1. Apply [`notes-pvc.yaml`](../examples/volumes/notes-pvc.yaml) and [`notes-pod.yaml`](../examples/volumes/notes-pod.yaml),
   and wait until the Pod `notes` is ready.
2. Make a copy of the Pod named `notes-2` that uses the **same** claim, and start it. Does it start? What does its
   log show?
3. Now make a new claim `notes-private` with the access mode `ReadWriteOncePod`, and two Pods, `private-1` and
   `private-2`, that both use it. What happens to the second Pod, and why?

<details>
<summary>Solution</summary>

Step 2: `sed` renames the Pod and keeps everything else.

```bash
kubectl apply -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pvc.yaml -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pod.yaml
kubectl wait --for=condition=Ready pod/notes --timeout=120s
sed 's/name: notes$/name: notes-2/' 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pod.yaml > /tmp/notes-2.yaml
kubectl apply -f /tmp/notes-2.yaml
kubectl wait --for=condition=Ready pod/notes-2 --timeout=120s
sleep 2; kubectl logs notes-2
kubectl get pods -l app=notes -o wide
```

```text
persistentvolumeclaim/notes-data created
pod/notes created
pod/notes condition met
pod/notes-2 created
pod/notes-2 condition met
Pod notes started at 21:24:05
Pod notes-2 started at 21:24:06
NAME      READY   STATUS    RESTARTS   AGE   IP           NODE                 NOMINATED NODE   READINESS GATES
notes     1/1     Running   0          7s    10.244.0.8   lele-control-plane   <none>           <none>
notes-2   1/1     Running   0          3s    10.244.0.9   lele-control-plane   <none>           <none>
```

Both Pods run and write to the same file. `ReadWriteOnce` means **one node**, not one Pod: every Pod on that node can
mount the volume. On a single-node Kind cluster, that is every Pod.

Step 3: change the claim name and the access mode with `sed`.

```bash
sed -e 's/name: notes-data$/name: notes-private/' -e 's/- ReadWriteOnce/- ReadWriteOncePod/' 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pvc.yaml > /tmp/notes-private-pvc.yaml
sed -e 's/claimName: notes-data/claimName: notes-private/' -e 's/name: notes$/name: private-1/' 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pod.yaml > /tmp/private-1.yaml
sed -e 's/claimName: notes-data/claimName: notes-private/' -e 's/name: notes$/name: private-2/' 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pod.yaml > /tmp/private-2.yaml
kubectl apply -f /tmp/notes-private-pvc.yaml -f /tmp/private-1.yaml
kubectl wait --for=condition=Ready pod/private-1 --timeout=120s
kubectl apply -f /tmp/private-2.yaml
sleep 10; kubectl get pods private-1 private-2
kubectl describe pod private-2 | tail -n 3
```

```text
persistentvolumeclaim/notes-private created
pod/private-1 created
pod/private-1 condition met
pod/private-2 created
NAME        READY   STATUS    RESTARTS   AGE
private-1   1/1     Running   0          15s
private-2   0/1     Pending   0          10s
  Type     Reason            Age   From               Message
  ----     ------            ----  ----               -------
  Warning  FailedScheduling  10s   default-scheduler  0/1 nodes are available: 1 node(s) unavailable due to PersistentVolumeClaim with ReadWriteOncePod access mode already in-use by another pod. preemption: 0/1 nodes are available: 1 No preemption victims found for incoming pod.
```

`ReadWriteOncePod` allows **one Pod** in the whole cluster. The scheduler keeps `private-2` Pending until `private-1`
is gone. Use it when two writers would corrupt the data, as with most databases.

Clean up:

```bash
kubectl delete -f /tmp/private-2.yaml -f /tmp/private-1.yaml -f /tmp/notes-private-pvc.yaml -f /tmp/notes-2.yaml -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pod.yaml -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pvc.yaml
```

</details>

## Exercise 2 — StorageClasses

Lesson: [StorageClasses and dynamic provisioning on Kind](../02-storage-classes.md)

A manifest copied from a cloud cluster asks for the StorageClass `fast-ssd`.

1. Write a claim `fast-data` of 100Mi with `storageClassName: fast-ssd`, and apply it.
2. What is its status after a few seconds? Find the reason in its events.
3. Name two ways to fix it, and say when you would choose each one.

<details>
<summary>Solution</summary>

```bash
cat > /tmp/fast-pvc.yaml <<'YAML'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: fast-data
spec:
  storageClassName: fast-ssd
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 100Mi
YAML
kubectl apply -f /tmp/fast-pvc.yaml
sleep 5; kubectl get pvc fast-data
kubectl describe pvc fast-data | tail -n 3
```

```text
persistentvolumeclaim/fast-data created
NAME        STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
fast-data   Pending                                      fast-ssd       <unset>                 5s
  Type     Reason              Age   From                         Message
  ----     ------              ----  ----                         -------
  Warning  ProvisioningFailed  5s    persistentvolume-controller  storageclass.storage.k8s.io "fast-ssd" not found
```

The claim stays `Pending` forever: no StorageClass `fast-ssd` exists, so no provisioner creates a volume. A Pod that
uses this claim would stay `Pending` too.

Two fixes:

- **Remove `storageClassName`** so the claim uses the cluster's default class (`standard` on Kind). Choose this when
  the application does not care about the kind of disk. It keeps the manifest portable across clusters.
- **Create a StorageClass named `fast-ssd`** in each cluster, pointing to the right provisioner. Choose this when the
  name means something (a faster or replicated disk) and every environment should offer it, even if on Kind it is
  just another `rancher.io/local-path` class.

You cannot fix it by editing the claim: `storageClassName` is immutable once set. Delete it and create it again.

```bash
kubectl delete -f /tmp/fast-pvc.yaml
```

</details>

## Exercise 3 — StatefulSets

Lesson: [StatefulSets: stable names and storage for each Pod](../03-statefulsets.md)

Start with the `web` StatefulSet from the lesson, running with 3 replicas.

1. Scale it to 5 replicas. In which order do the new Pods start?
2. Scale it down to 2. Which Pods are removed, and what happens to their claims?
3. Delete the StatefulSet. Are the claims still there? Delete them so that nothing is left.

<details>
<summary>Solution</summary>

```bash
kubectl scale statefulset web --replicas=5
kubectl rollout status statefulset/web --timeout=180s
kubectl get pods -l app=web
```

```text
statefulset.apps/web scaled
Waiting for 2 pods to be ready...
Waiting for 1 pods to be ready...
Waiting for 1 pods to be ready...
partitioned roll out complete: 5 new pods have been updated...
NAME    READY   STATUS    RESTARTS   AGE
web-0   1/1     Running   0          33s
web-1   1/1     Running   0          10s
web-2   1/1     Running   0          9s
web-3   1/1     Running   0          8s
web-4   1/1     Running   0          4s
```

`web-3` starts first, and `web-4` only after `web-3` is ready: with the default `podManagementPolicy: OrderedReady`, a
StatefulSet creates Pods one at a time, in order.

```bash
kubectl scale statefulset web --replicas=2
sleep 10; kubectl get pods -l app=web; kubectl get pvc -l app=web
```

```text
statefulset.apps/web scaled
NAME    READY   STATUS    RESTARTS   AGE
web-0   1/1     Running   0          43s
web-1   1/1     Running   0          20s
NAME         STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
html-web-0   Bound    pvc-0b2a15c2-ae9f-42cb-a766-7e541ebdd989   50Mi       RWO            standard       <unset>                 43s
html-web-1   Bound    pvc-54b9f707-d8e2-4595-a63d-cdff0aa1438f   50Mi       RWO            standard       <unset>                 36s
html-web-2   Bound    pvc-19d9567e-cb7e-4d6d-9f05-de9eb416eaf8   50Mi       RWO            standard       <unset>                 32s
html-web-3   Bound    pvc-7d922252-18fb-48e1-b440-20b83277fee1   50Mi       RWO            standard       <unset>                 18s
html-web-4   Bound    pvc-8de71892-ff10-46ad-b342-9a899900571c   50Mi       RWO            standard       <unset>                 14s
```

The **highest** ordinals go first (`web-4`, then `web-3`, then `web-2`). All five claims stay, so a later scale-up
gives each Pod its old data back.

```bash
kubectl delete -f 04-configuration-and-storage/02-intermediate/examples/statefulsets/web-statefulset.yaml
kubectl get pvc
kubectl delete pvc -l app=web
kubectl get pvc
```

```text
service "web" deleted from default namespace
statefulset.apps "web" deleted from default namespace
NAME         STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
html-web-0   Bound    pvc-0b2a15c2-ae9f-42cb-a766-7e541ebdd989   50Mi       RWO            standard       <unset>                 43s
html-web-1   Bound    pvc-54b9f707-d8e2-4595-a63d-cdff0aa1438f   50Mi       RWO            standard       <unset>                 36s
html-web-2   Bound    pvc-19d9567e-cb7e-4d6d-9f05-de9eb416eaf8   50Mi       RWO            standard       <unset>                 32s
html-web-3   Bound    pvc-7d922252-18fb-48e1-b440-20b83277fee1   50Mi       RWO            standard       <unset>                 18s
html-web-4   Bound    pvc-8de71892-ff10-46ad-b342-9a899900571c   50Mi       RWO            standard       <unset>                 14s
persistentvolumeclaim "html-web-0" deleted from default namespace
persistentvolumeclaim "html-web-1" deleted from default namespace
persistentvolumeclaim "html-web-2" deleted from default namespace
persistentvolumeclaim "html-web-3" deleted from default namespace
persistentvolumeclaim "html-web-4" deleted from default namespace
No resources found in default namespace.
```

Deleting a StatefulSet never deletes its claims: Kubernetes protects your data by default. Deleting the claims is a
separate, deliberate step, and with the reclaim policy `Delete` it also deletes the volumes and the data. The
`persistentVolumeClaimRetentionPolicy` field can change this behavior, but keep the default for databases.

</details>

## Exercise 4 — PostgreSQL in the cluster

Lesson: [PostgreSQL in the cluster](../04-postgresql.md)

Start with the `postgres` StatefulSet from the lesson, with the two rows in the `products` table.

1. Back up the `shop` database with `pg_dump` to a file **on your computer**, and check that the file holds both rows.
2. Drop the `products` table, then restore it from your file.
3. Delete the StatefulSet (not the claim), apply it again, and check that the rows are still there.
4. Clean up so that nothing is left, and say which of your commands deleted the data.

<details>
<summary>Solution</summary>

`kubectl exec` sends the output of `pg_dump` to your terminal, so a shell redirect saves it on your computer. The
command runs inside the Pod as the `postgres` user, over the local socket, so it needs no password.

```bash
kubectl exec postgres-0 -- pg_dump -U shop -d shop > /tmp/shop.sql; ls -l /tmp/shop.sql | cut -d" " -f5; grep -A3 "^COPY" /tmp/shop.sql
```

```text
2019
COPY public.products (id, name) FROM stdin;
1    Kubernetes mug
2    Gateway hoodie
\.
```

The file has 2019 bytes. In the real file, the columns of each row are separated by a tab.

For the restore, `-i` connects your terminal's input to `psql` in the Pod.

```bash
kubectl exec postgres-0 -- psql -U shop -d shop -c 'DROP TABLE products;'
kubectl exec -i postgres-0 -- psql -q -U shop -d shop < /tmp/shop.sql
kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT * FROM products;'
```

```text
DROP TABLE
 set_config
------------

(1 row)

 setval
--------
      2
(1 row)

 id |      name
----+----------------
  1 | Kubernetes mug
  2 | Gateway hoodie
(2 rows)
```

`setval` restores the sequence too, so the next product gets id 3.

```bash
kubectl delete -f 04-configuration-and-storage/02-intermediate/examples/postgres/postgres.yaml
kubectl get pvc
kubectl apply -f 04-configuration-and-storage/02-intermediate/examples/postgres/postgres.yaml
kubectl rollout status statefulset/postgres --timeout=180s
kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT count(*) FROM products;'
```

```text
service "postgres" deleted from default namespace
statefulset.apps "postgres" deleted from default namespace
NAME              STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
data-postgres-0   Bound    pvc-c9255d9b-7669-4b60-8086-91a1c9891015   1Gi        RWO            standard       <unset>                 21s
service/postgres created
statefulset.apps/postgres created
Waiting for 1 pods to be ready...
Waiting for 1 pods to be ready...
partitioned roll out complete: 1 new pods have been updated...
 count
-------
     2
(1 row)
```

The new `postgres-0` finds the claim `data-postgres-0` by name and gets the same data.

```bash
kubectl delete -f 04-configuration-and-storage/02-intermediate/examples/postgres/postgres.yaml
kubectl delete pvc data-postgres-0
```

```text
service "postgres" deleted from default namespace
statefulset.apps "postgres" deleted from default namespace
persistentvolumeclaim "data-postgres-0" deleted from default namespace
```

Only `kubectl delete pvc data-postgres-0` deleted the data: the reclaim policy of the `standard` class is `Delete`, so
the volume and its folder on the node went with the claim. Your backup in `/tmp/shop.sql` is now the only copy. Keep
the `postgres` Secret if you want to try the [challenge](../challenges/01-keep-the-data.md).

</details>
