# DaemonSets: one Pod per node

A Deployment asks for **a number** of Pods and lets the scheduler place them. Some work is tied to **nodes** instead:
a log collector, a metrics agent, or a network plugin must run once on every node, including nodes added later. A
**DaemonSet** does exactly that.

## Learning objectives

- Run a DaemonSet and explain how its Pod count follows the number of nodes.
- Recognize the DaemonSets your cluster already runs.
- Explain why a DaemonSet skips the control-plane node, and what a taint is.

## Explanation

A DaemonSet has a selector and a Pod template, like a Deployment, but **no `replicas`**. Its controller creates one
Pod for each node that the Pod is allowed to run on:

| Situation | What the DaemonSet does |
| --- | --- |
| A node joins the cluster | Creates a Pod on it |
| A node is removed | Its Pod is garbage-collected |
| You change the template | Replaces the Pods node by node (`updateStrategy: RollingUpdate`, one node at a time by default) |
| A node has a **taint** the Pod does not tolerate | Skips that node |

A **taint** marks a node as "keep away", for example the control-plane node in most clusters. A Pod runs there only
if it has a matching **toleration**. You will add one in the exercise. Use `nodeSelector` to limit a DaemonSet to
some nodes on purpose, for example `kubernetes.io/os: linux`.

The example agent learns its node name through the **downward API**: an environment variable filled from the Pod's
own `spec.nodeName`.

## Example

### On the single-node cluster

Apply [`examples/daemonsets/node-agent.yaml`](examples/daemonsets/node-agent.yaml):

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/daemonsets/node-agent.yaml
kubectl rollout status daemonset/node-agent
kubectl get daemonset node-agent
```

```text
daemonset.apps/node-agent created
Waiting for daemon set "node-agent" rollout to finish: 0 of 1 updated pods are available...
daemon set "node-agent" successfully rolled out
NAME         DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   NODE SELECTOR   AGE
node-agent   1         1         1       1            1           <none>          2s
```

`DESIRED` is 1 because the cluster has one node. Where does the Pod run, and what does it log?

```bash
kubectl get pods -l app=node-agent -o wide
kubectl logs daemonset/node-agent
```

```text
NAME               READY   STATUS    RESTARTS   AGE   IP            NODE                 NOMINATED NODE   READINESS GATES
node-agent-tlthg   1/1     Running   0          2s    10.244.0.68   lele-control-plane   <none>           <none>
Collecting metrics on lele-control-plane
```

Kind's single node is a control-plane node without the usual taint, so the Pod runs there. Your cluster already uses
DaemonSets for its own networking:

```bash
kubectl get daemonsets -n kube-system
```

```text
NAME         DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   NODE SELECTOR            AGE
kindnet      1         1         1       1            1           kubernetes.io/os=linux   7m4s
kube-proxy   1         1         1       1            1           kubernetes.io/os=linux   7m5s
```

`kindnet` (the network plugin) and `kube-proxy` (Service routing) must run on every Linux node. Delete the agent:

```bash
kubectl delete -f 02-workloads/02-intermediate/examples/daemonsets/node-agent.yaml
```

```text
daemonset.apps "node-agent" deleted from default namespace
```

### On a three-node cluster

One node cannot show "one Pod per node". Create the three-node cluster from
[`kind/multi-node.yaml`](../../kind/multi-node.yaml). It needs more memory: close other heavy applications first.

```bash
kind create cluster --config kind/multi-node.yaml
kubectl wait --for=condition=Ready nodes --all --timeout=180s --context kind-lele-multi
kubectl get nodes --context kind-lele-multi
```

```text
Creating cluster "lele-multi" ...
 ✓ Ensuring node image (kindest/node:v1.37.0) 🖼️
 ✓ Preparing nodes 📦 📦 📦
 ✓ Writing configuration 📜
 ✓ Starting control-plane 🕹️
 ✓ Installing CNI 🔌
 ✓ Installing StorageClass 💾
 ✓ Joining worker nodes 🚜
Set kubectl context to "kind-lele-multi"
...
node/lele-multi-control-plane condition met
node/lele-multi-worker condition met
node/lele-multi-worker2 condition met
NAME                       STATUS   ROLES           AGE   VERSION
lele-multi-control-plane   Ready    control-plane   28s   v1.37.0
lele-multi-worker          Ready    <none>          13s   v1.37.0
lele-multi-worker2         Ready    <none>          13s   v1.37.0
```

Kind switched your current context to `kind-lele-multi`. The commands below still pass `--context` so that it is
always clear which cluster they talk to. Apply the same manifest:

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/daemonsets/node-agent.yaml --context kind-lele-multi
kubectl rollout status daemonset/node-agent --context kind-lele-multi
kubectl get pods -l app=node-agent -o wide --context kind-lele-multi
```

```text
daemonset.apps/node-agent created
Waiting for daemon set "node-agent" rollout to finish: 0 of 2 updated pods are available...
Waiting for daemon set "node-agent" rollout to finish: 1 of 2 updated pods are available...
daemon set "node-agent" successfully rolled out
NAME               READY   STATUS    RESTARTS   AGE   IP           NODE                 NOMINATED NODE   READINESS GATES
node-agent-4wcf2   1/1     Running   0          3s    10.244.1.2   lele-multi-worker2   <none>           <none>
node-agent-pvzwl   1/1     Running   0          3s    10.244.2.2   lele-multi-worker    <none>           <none>
```

Three nodes, but two Pods: one on each worker, none on the control plane. The reason is a taint:

```bash
kubectl get nodes -o custom-columns=NAME:.metadata.name,TAINTS:.spec.taints[*].key --context kind-lele-multi
```

```text
NAME                       TAINTS
lele-multi-control-plane   node-role.kubernetes.io/control-plane
lele-multi-worker          <none>
lele-multi-worker2         <none>
```

That is usually what you want for application agents. A node-level agent such as a log collector must also run on
the control plane, and you will make it do so in the exercise. Keep the `lele-multi` cluster for that exercise.

## Exercise

Do [exercise 5](exercises/README.md#exercise-5--daemonsets-one-pod-per-node).

## Further reading

- [DaemonSet](https://kubernetes.io/docs/concepts/workloads/controllers/daemonset/), from the official documentation.
- [Taints and tolerations](https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/).
- [Downward API](https://kubernetes.io/docs/concepts/workloads/pods/downward-api/).
