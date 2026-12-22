# Check your setup and skills

This topic packages what you deployed by hand in topics `01` to `04`. This lesson checks your cluster, your tools, and
your skills in about fifteen minutes.

## Learning objectives

- Confirm that `kubectl` and `helm` both talk to your `kind-lele` cluster.
- Find the earlier lesson to revisit for each gap.

## Explanation

Answer each question in the table without notes. If you cannot, do the lesson on the right first.

| Can you… | If not, revisit |
| --- | --- |
| Write a Deployment and a Service by hand, and explain how the Service finds the Pods? | [Services](../../03-networking/01-beginner/01-services.md) |
| Explain what a rolling update does, and roll back a Deployment with `kubectl rollout undo`? | [Rolling updates and rollbacks](../../02-workloads/02-intermediate/01-rolling-updates-and-rollbacks.md) |
| Explain why a readiness probe matters during a rollout? | [Probes](../../02-workloads/02-intermediate/02-probes.md) |
| Mount a ConfigMap as files, and explain when a running Pod sees a change? | [ConfigMaps](../../04-configuration-and-storage/01-beginner/01-configmaps.md) |
| Read YAML and spot an indentation mistake? | [YAML for Kubernetes](../../01-cluster-basics/00-prerequisites/02-yaml-for-kubernetes.md) |

Indentation matters most: Helm templates produce YAML, and most chart bugs are YAML that is indented wrongly.

## Example

Run these commands from the root of your clone. If the cluster does not exist yet, create it first with
`kind create cluster --config kind/single-node.yaml`.

```bash
kubectl config current-context
kubectl get nodes
helm list --all-namespaces
```

```text
kind-lele
NAME                 STATUS   ROLES           AGE   VERSION
lele-control-plane   Ready    control-plane   21s   v1.37.0
NAME    NAMESPACE    REVISION    UPDATED    STATUS    CHART    APP VERSION
```

`helm list` reached the cluster and found no releases yet. If it prints `Kubernetes cluster unreachable`, check your
current context with `kubectl config current-context`: Helm uses the same one.

If all of this worked and every row of the table was easy, go straight to [level 01](../01-beginner/README.md).

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--check-your-setup-and-skills).

## Further reading

- [Helm quickstart guide](https://helm.sh/docs/intro/quickstart/).
- [Managing Kubernetes objects](https://kubernetes.io/docs/concepts/overview/working-with-objects/object-management/),
  the three ways to manage objects with `kubectl`.
