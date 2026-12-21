# Check your setup and skills

Networking connects the workloads you already know how to run. This lesson checks your cluster and your skills in
about fifteen minutes.

## Learning objectives

- Confirm that your `kind-lele` cluster is running and selected.
- Run a Deployment, find its Pods and their IP addresses, and delete it.
- Find the earlier lesson to revisit for each gap.

## Explanation

Answer each question in the table without notes. If you cannot, do the lesson on the right first.

| Can you… | If not, revisit |
| --- | --- |
| Explain what a port, an IP address, and DNS are, and publish a container port with Docker? | `lele-docker`: [03 — Networking and storage](https://github.com/lele4all/lele-docker/blob/main/03-networking-and-storage/README.md) |
| Select Pods with a label such as `app=web`? | [Labels and selectors](../../01-cluster-basics/02-intermediate/01-labels-and-selectors.md) |
| Run a command inside a Pod with `kubectl exec`? | [Everyday kubectl](../../01-cluster-basics/01-beginner/03-everyday-kubectl.md) |
| Work with resources in another namespace? | [Namespaces](../../01-cluster-basics/01-beginner/04-namespaces.md) |
| Run, scale, and delete a Deployment? | [Deployments](../../02-workloads/01-beginner/02-deployments.md) |
| Explain what a readiness probe changes for a Pod? | [Probes](../../02-workloads/02-intermediate/02-probes.md) |

The last row matters most: a Service sends traffic only to Pods that are ready.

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
lele-control-plane   Ready    control-plane   22s   v1.37.0
```

Now run the `web` Deployment from `02-workloads`, and list its Pods with their IP addresses:

```bash
kubectl apply -f 02-workloads/01-beginner/examples/deployment-web.yaml
kubectl rollout status deployment/web
kubectl get pods -l app=web -o wide
```

```text
deployment.apps/web created
Waiting for deployment "web" rollout to finish: 0 of 3 updated replicas are available...
Waiting for deployment "web" rollout to finish: 1 of 3 updated replicas are available...
Waiting for deployment "web" rollout to finish: 2 of 3 updated replicas are available...
deployment "web" successfully rolled out
NAME                   READY   STATUS    RESTARTS   AGE   IP           NODE                 NOMINATED NODE   READINESS GATES
web-6675fd6f4d-brt8q   1/1     Running   0          3s    10.244.0.6   lele-control-plane   <none>           <none>
web-6675fd6f4d-jdn5s   1/1     Running   0          3s    10.244.0.5   lele-control-plane   <none>           <none>
web-6675fd6f4d-zcmmh   1/1     Running   0          3s    10.244.0.7   lele-control-plane   <none>           <none>
```

Every Pod has its own IP address. This topic starts from that fact. Delete the Deployment:

```bash
kubectl delete -f 02-workloads/01-beginner/examples/deployment-web.yaml
```

```text
deployment.apps "web" deleted from default namespace
```

If all of this worked and every row of the table was easy, go straight to [level 01](../01-beginner/README.md).

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--check-your-setup-and-skills).

## Further reading

- [Cluster networking](https://kubernetes.io/docs/concepts/cluster-administration/networking/), from the official
  documentation.
- [Services, load balancing, and networking](https://kubernetes.io/docs/concepts/services-networking/), an overview of
  this topic.
