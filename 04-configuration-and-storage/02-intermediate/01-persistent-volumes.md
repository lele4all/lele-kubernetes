# Volumes, PersistentVolumes, and PersistentVolumeClaims

A container's filesystem disappears with the container, and a Pod's `emptyDir` volume disappears with the Pod. That
is fine for caches and temporary files, but not for orders or customer data. Kubernetes separates **asking** for
storage from **providing** it: a PersistentVolumeClaim asks, a PersistentVolume provides.

## Learning objectives

- Show that an `emptyDir` volume is lost when its Pod is replaced.
- Request storage with a PersistentVolumeClaim, and use it in a Pod.
- Explain the relation between a claim, a volume, and a Pod, and the access modes.

## Explanation

| Object | Who writes it | Says |
| --- | --- | --- |
| `PersistentVolumeClaim` (PVC) | Application team, in a namespace | "I need 100 MiB, mounted read-write by one node" |
| `PersistentVolume` (PV) | Usually a provisioner, automatically (lesson 2) | "Here is 100 MiB of storage, at this place" (cluster-scoped) |
| Pod | Application team | "Mount the claim `notes-data` at `/data`" |

A claim **binds** to one volume, and the Pod only knows the claim. The Pod does not care whether the storage is a
folder on the node, a cloud disk, or a network share.

| Access mode | Meaning |
| --- | --- |
| `ReadWriteOnce` (RWO) | Read-write by Pods on **one node** at a time |
| `ReadWriteOncePod` (RWOP) | Read-write by **one Pod** at a time |
| `ReadOnlyMany` (ROX), `ReadWriteMany` (RWX) | Shared by many nodes; only some storage types support it |

The examples are a Pod that appends one line to `/data/notes.txt` every time it starts and prints the file, once with
an `emptyDir` ([`notes-emptydir.yaml`](examples/volumes/notes-emptydir.yaml)) and once with a claim
([`notes-pvc.yaml`](examples/volumes/notes-pvc.yaml) and [`notes-pod.yaml`](examples/volumes/notes-pod.yaml)).

## Example

### An emptyDir is lost with its Pod

```bash
kubectl apply -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-emptydir.yaml
kubectl wait --for=condition=Ready pod/notes-temp --timeout=120s
sleep 2; kubectl logs notes-temp
```

```text
pod/notes-temp created
pod/notes-temp condition met
Pod notes-temp started at 21:22:54
```

Replace the Pod and look again:

```bash
kubectl delete -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-emptydir.yaml
kubectl apply -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-emptydir.yaml
kubectl wait --for=condition=Ready pod/notes-temp --timeout=120s
sleep 2; kubectl logs notes-temp
kubectl delete -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-emptydir.yaml
```

```text
pod "notes-temp" deleted from default namespace
pod/notes-temp created
pod/notes-temp condition met
Pod notes-temp started at 21:23:28
pod "notes-temp" deleted from default namespace
```

One line: the first start's note is gone with the first Pod's `emptyDir`.

### A claim outlives its Pod

Create the claim first:

```bash
kubectl apply -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pvc.yaml
kubectl get pvc notes-data
kubectl describe pvc notes-data | tail -n 3
```

```text
persistentvolumeclaim/notes-data created
NAME         STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
notes-data   Pending                                      standard       <unset>                 0s
  Type    Reason                Age   From                         Message
  ----    ------                ----  ----                         -------
  Normal  WaitForFirstConsumer  0s    persistentvolume-controller  waiting for first consumer to be created before binding
```

`Pending` is expected here: Kind's StorageClass waits until a Pod uses the claim, so that the volume is created on
the node where that Pod runs. Lesson 2 explains it. Start the Pod:

```bash
kubectl apply -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pod.yaml
kubectl wait --for=condition=Ready pod/notes --timeout=120s
kubectl get pvc notes-data
kubectl get pv
kubectl logs notes
```

```text
pod/notes created
pod/notes condition met
NAME         STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
notes-data   Bound    pvc-672e6b07-e120-4698-8754-a4a8333d83c5   100Mi      RWO            standard       <unset>                 5s
NAME                                       CAPACITY   ACCESS MODES   RECLAIM POLICY   STATUS   CLAIM                STORAGECLASS   VOLUMEATTRIBUTESCLASS   REASON   AGE
pvc-672e6b07-e120-4698-8754-a4a8333d83c5   100Mi      RWO            Delete           Bound    default/notes-data   standard       <unset>                          2s
Pod notes started at 21:17:46
```

The claim is `Bound` to a volume that was created for it. Now replace the Pod:

```bash
kubectl delete -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pod.yaml
kubectl apply -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pod.yaml
kubectl wait --for=condition=Ready pod/notes --timeout=120s
kubectl logs notes
```

```text
pod "notes" deleted from default namespace
pod/notes created
pod/notes condition met
Pod notes started at 21:17:46
Pod notes started at 21:18:19
```

Two lines: the second Pod found the first Pod's note. Keep `notes` and `notes-data` running for lesson 2.

> **In production:** any data that must survive a Pod (uploads, queues, databases) goes on a claim, or better, in a
> managed service outside the cluster. Use `emptyDir` only for data you can lose: caches, temporary files, and
> `/tmp` for read-only root filesystems.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--persistentvolumeclaims-and-access-modes).

## Further reading

- [Volumes](https://kubernetes.io/docs/concepts/storage/volumes/), from the official documentation.
- [Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/).
