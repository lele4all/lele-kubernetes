# StorageClasses and dynamic provisioning on Kind

Nobody created the PersistentVolume in lesson 1: it appeared when the claim needed it. A **StorageClass** describes a
kind of storage and the **provisioner** that creates volumes of that kind on demand. On a cloud that means fast or
cheap disks; on Kind it means a folder on the node.

## Learning objectives

- Read a StorageClass: provisioner, reclaim policy, binding mode, and expansion.
- Follow a volume from the claim to the folder that stores it on the Kind node.
- Explain what happens to the data when a claim is deleted.

## Explanation

| Field | Kind's `standard` class | Meaning |
| --- | --- | --- |
| `provisioner` | `rancher.io/local-path` | Who creates the volumes: here, the Local Path Provisioner, a folder per volume on the node |
| `reclaimPolicy` | `Delete` | When the claim is deleted, the volume **and its data** are deleted. `Retain` keeps them for an administrator |
| `volumeBindingMode` | `WaitForFirstConsumer` | Create the volume only when a Pod uses the claim, on that Pod's node |
| `allowVolumeExpansion` | not set | Claims of this class cannot grow |
| Default class annotation | `true` | Claims without `storageClassName` use this class |

A local folder is fast and free, but it lives on one node: if the node dies, the data dies, and a Pod using the
volume can only run on that node. Cloud classes use network disks that can move between nodes in a zone.

## Example

`notes` and `notes-data` from lesson 1 are still running.

```bash
kubectl get storageclass
kubectl describe storageclass standard
kubectl get pods -n local-path-storage
```

```text
NAME                 PROVISIONER             RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
standard (default)   rancher.io/local-path   Delete          WaitForFirstConsumer   false                  4m58s
Name:            standard
IsDefaultClass:  Yes
Annotations:     kubectl.kubernetes.io/last-applied-configuration={"apiVersion":"storage.k8s.io/v1","kind":"StorageClass","metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"true"},"name":"standard"},"provisioner":"rancher.io/local-path","reclaimPolicy":"Delete","volumeBindingMode":"WaitForFirstConsumer"}
,storageclass.kubernetes.io/is-default-class=true
Provisioner:           rancher.io/local-path
Parameters:            <none>
AllowVolumeExpansion:  <unset>
MountOptions:          <none>
ReclaimPolicy:         Delete
VolumeBindingMode:     WaitForFirstConsumer
Events:                <none>
NAME                                      READY   STATUS    RESTARTS   AGE
local-path-provisioner-75f7fc7dc5-6czzg   1/1     Running   0          4m51s
```

The provisioner is itself a Pod, a controller that watches claims of its class.

### Follow the volume to the node

Describe the volume bound to `notes-data`. Use the volume name from your own `kubectl get pvc notes-data`:

```bash
kubectl describe pv pvc-672e6b07-e120-4698-8754-a4a8333d83c5
```

```text
Name:              pvc-672e6b07-e120-4698-8754-a4a8333d83c5
Labels:            <none>
Annotations:       local.path.provisioner/selected-node: lele-control-plane
                   pv.kubernetes.io/provisioned-by: rancher.io/local-path
Finalizers:        [kubernetes.io/pv-protection]
StorageClass:      standard
Status:            Bound
Claim:             default/notes-data
Reclaim Policy:    Delete
Access Modes:      RWO
VolumeMode:        Filesystem
Capacity:          100Mi
Node Affinity:     
  Required Terms:  
    Term 0:        kubernetes.io/hostname in [lele-control-plane]
Message:           
Source:
    Type:          HostPath (bare host directory volume)
    Path:          /var/local-path-provisioner/pvc-672e6b07-e120-4698-8754-a4a8333d83c5_default_notes-data
    HostPathType:  DirectoryOrCreate
Events:            <none>
```

`Node Affinity` pins the volume, and every Pod that uses it, to `lele-control-plane`. `Source` is a folder on that
node. The Kind node is a Docker container, so you can look inside it:

```bash
docker exec lele-control-plane ls /var/local-path-provisioner/
docker exec lele-control-plane sh -c 'cat /var/local-path-provisioner/*/notes.txt'
```

```text
pvc-672e6b07-e120-4698-8754-a4a8333d83c5_default_notes-data
Pod notes started at 21:17:46
Pod notes started at 21:18:19
```

The notes from lesson 1. The `100Mi` capacity is not enforced on a plain folder, and the class does not allow
expansion:

```bash
kubectl patch pvc notes-data -p '{"spec":{"resources":{"requests":{"storage":"200Mi"}}}}'
```

```text
Error from server (Forbidden): persistentvolumeclaims "notes-data" is forbidden: only dynamically provisioned pvc can be resized and the storageclass that provisions the pvc must support resize
```

### Delete the claim, lose the data

With `reclaimPolicy: Delete`, the claim owns the data's life:

```bash
kubectl delete -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pod.yaml
kubectl delete -f 04-configuration-and-storage/02-intermediate/examples/volumes/notes-pvc.yaml
sleep 5; kubectl get pv
docker exec lele-control-plane ls /var/local-path-provisioner/
```

```text
pod "notes" deleted from default namespace
persistentvolumeclaim "notes-data" deleted from default namespace
No resources found
```

The volume object and the folder are both gone, and so are the notes. Deleting a Pod never deletes data on a claim;
deleting the **claim** does.

> **In production:** use a StorageClass with `reclaimPolicy: Retain` for data you cannot rebuild, protect claims from
> accidental deletion (RBAC, or Argo CD and Helm settings that never prune them), and back up anyway: a retained volume
> is not a backup.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--storageclasses).

## Further reading

- [Storage Classes](https://kubernetes.io/docs/concepts/storage/storage-classes/), from the official documentation.
- [Dynamic Volume Provisioning](https://kubernetes.io/docs/concepts/storage/dynamic-provisioning/).
- [Local Path Provisioner](https://github.com/rancher/local-path-provisioner).
