# Check your setup and skills

This topic builds on `01-cluster-basics`: every workload you meet here creates Pods for you, so you need to be
comfortable with Pods first. This lesson checks your cluster and your skills in about fifteen minutes.

## Learning objectives

- Confirm that your `kind-lele` cluster is running and selected.
- Run, inspect, and delete a Pod from a manifest without looking anything up.
- Find the `01-cluster-basics` lesson to revisit for each gap.

## Explanation

Answer each question in the table without notes. If you cannot, do the lesson on the right first.

| Can you… | If not, revisit |
| --- | --- |
| Create the `lele` cluster from [`kind/single-node.yaml`](../../kind/single-node.yaml) and tell whether it is running? | [Install kubectl and Kind](../../01-cluster-basics/00-prerequisites/03-install-kubectl-and-kind.md) |
| Read a Pod manifest and explain `metadata`, `spec`, `containers`, and `securityContext`? | [Your first Pod](../../01-cluster-basics/01-beginner/02-your-first-pod.md) |
| List, describe, and read the logs of a Pod, and run a command inside it? | [Everyday kubectl](../../01-cluster-basics/01-beginner/03-everyday-kubectl.md) |
| Select Pods with `-l app=web` and explain why labels matter? | [Labels and selectors](../../01-cluster-basics/02-intermediate/01-labels-and-selectors.md) |
| Explain the difference between `kubectl create` and `kubectl apply`? | [Declarative configuration](../../01-cluster-basics/02-intermediate/02-declarative-configuration.md) |
| Switch between two clusters with contexts? | [Contexts and kubeconfig](../../01-cluster-basics/02-intermediate/03-contexts-and-kubeconfig.md) |
| Find out why a Pod is `Pending`, `ImagePullBackOff`, or `CrashLoopBackOff`? | [Debugging Pods](../../01-cluster-basics/02-intermediate/04-debugging-pods.md) |

The last two rows matter most in this topic. Level 02 creates a second, three-node cluster for DaemonSets, and you
will debug failed rollouts, probes, and Jobs.

## Example

Run these commands from the root of your clone. If the cluster does not exist yet, create it first with
`kind create cluster --config kind/single-node.yaml`.

```bash
kubectl config current-context
kubectl get nodes
```

```text
kind-lele
NAME                 STATUS   ROLES           AGE   VERSION
lele-control-plane   Ready    control-plane   21s   v1.37.0
```

The current context is `kind-lele` and the node is `Ready`. Now run the `web` Pod from `01-cluster-basics`, wait for
it, and delete it:

```bash
kubectl apply -f 01-cluster-basics/01-beginner/examples/pod-web.yaml
kubectl wait --for=condition=Ready pod/web --timeout=120s
kubectl delete -f 01-cluster-basics/01-beginner/examples/pod-web.yaml
```

```text
pod/web created
pod/web condition met
pod "web" deleted from default namespace
```

If all of this worked and every row of the table was easy, go straight to [level 01](../01-beginner/README.md).

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--check-your-setup-and-skills).

## Further reading

- [Pods](https://kubernetes.io/docs/concepts/workloads/pods/), from the official documentation.
- [Workload management](https://kubernetes.io/docs/concepts/workloads/controllers/), an overview of the
  controllers you will learn in this topic.
