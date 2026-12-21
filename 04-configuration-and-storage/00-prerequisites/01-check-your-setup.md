# Check your setup and skills

This topic moves settings and data out of your containers. This lesson checks your cluster and your skills in about
fifteen minutes.

## Learning objectives

- Confirm that your `kind-lele` cluster is running and has a default StorageClass.
- Find the earlier lesson to revisit for each gap.

## Explanation

Answer each question in the table without notes. If you cannot, do the lesson on the right first.

| Can you… | If not, revisit |
| --- | --- |
| Pass settings to a container with environment variables, and explain why images should not contain them? | `lele-docker`: [02 — Images](https://github.com/lele4all/lele-docker/blob/main/02-images/README.md) |
| Explain the difference between a Docker volume and a bind mount, and why data in a container's writable layer is lost? | `lele-docker`: [Volumes](https://github.com/lele4all/lele-docker/blob/main/03-networking-and-storage/01-beginner/02-volumes.md) |
| Back up and restore a PostgreSQL database that runs in a container? | `lele-docker`: [Backup and restore](https://github.com/lele4all/lele-docker/blob/main/03-networking-and-storage/02-intermediate/03-backup-and-restore.md) |
| Run, scale, and delete a Deployment, and explain why a deleted Pod comes back with a new name? | [Deployments](../../02-workloads/01-beginner/02-deployments.md) |
| Explain what a readiness probe does? | [Probes](../../02-workloads/02-intermediate/02-probes.md) |
| Explain what a headless Service returns from DNS? | [Cluster DNS](../../03-networking/01-beginner/02-cluster-dns.md) |

The headless Service matters most: StatefulSets in level 02 depend on it.

## Example

Run these commands from the root of your clone. If the cluster does not exist yet, create it first with
`kind create cluster --config kind/single-node.yaml`.

```bash
kubectl config current-context
kubectl get nodes
kubectl get storageclass
```

```text
kind-lele
NAME                 STATUS   ROLES           AGE   VERSION
lele-control-plane   Ready    control-plane   22s   v1.37.0
NAME                 PROVISIONER             RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
standard (default)   rancher.io/local-path   Delete          WaitForFirstConsumer   false                  18s
```

Kind installs one StorageClass, `standard`, and marks it as the default. Level 02 explains every column.

If all of this worked and every row of the table was easy, go straight to [level 01](../01-beginner/README.md).

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--check-your-setup-and-skills).

## Further reading

- [Configuration](https://kubernetes.io/docs/concepts/configuration/), from the official documentation.
- [Storage](https://kubernetes.io/docs/concepts/storage/).
