# NetworkPolicies: deny by default, then allow

By default, every Pod can open a connection to every other Pod in the cluster, in every namespace. If an attacker
takes over one container, the whole cluster network is open to them. A **NetworkPolicy** limits which Pods may talk
to which, like a firewall that follows labels instead of IP addresses.

## Learning objectives

- Explain the default "allow all" behavior and how NetworkPolicies change it.
- Deny all incoming traffic in a namespace, then allow one client by label.
- Explain why a deny-all policy also blocks the Gateway, and how to allow it.

## Explanation

| Rule | Meaning |
| --- | --- |
| A Pod selected by **no** policy | Everything is allowed, as before |
| A Pod selected by **any** policy of type `Ingress` | Only the incoming traffic that some policy allows is accepted |
| Several policies select the same Pod | Their rules add up (a union): policies only allow, they never deny |
| `podSelector: {}` | Selects every Pod in the policy's namespace |
| `from.podSelector` | Pods with these labels **in the same namespace** |
| `from.namespaceSelector` | All Pods in namespaces with these labels |

`policyTypes: [Ingress]` controls incoming connections only; replies to allowed connections always pass. `Egress`
works the same way for outgoing connections, and then you must allow DNS too.

NetworkPolicies are enforced by the network plugin (CNI), not by Kubernetes itself. Kind's plugin, `kindnet`, enforces
them. Some plugins do not: the API accepts the policy, and nothing happens. Check before you rely on it.

The examples are [`default-deny-ingress.yaml`](examples/network-policies/default-deny-ingress.yaml) and
[`allow-web-from-frontend.yaml`](examples/network-policies/allow-web-from-frontend.yaml).

## Example

The `web` Pods, the `client` Pod, the Gateway, and the port-forward to it on port 8888 from lesson 1 are running.
Without any policy, `client` reaches `web`:

```bash
kubectl exec client -- wget -qO- -T 2 http://web
```

```text
Served by web-56876695fb-2b6mx
```

### Deny all incoming traffic

```bash
kubectl apply -f 03-networking/02-intermediate/examples/network-policies/default-deny-ingress.yaml
kubectl exec client -- wget -qO- -T 2 http://web
kubectl exec client -- nslookup web.default.svc.cluster.local
```

```text
networkpolicy.networking.k8s.io/default-deny-ingress created
wget: download timed out
command terminated with exit code 1
Server:  10.96.0.10
Address: 10.96.0.10:53

Name: web.default.svc.cluster.local
Address: 10.96.135.12
```

The request now times out: the packets are dropped, not refused. DNS still works, because the policy only covers
incoming traffic in `default`, and CoreDNS runs in `kube-system`. What about the Gateway?

```bash
curl -s -m 3 -H "Host: shop.local" http://localhost:8888/; echo "curl exit $?"
```

```text
curl exit 28
```

Exit code 28 is a `curl` timeout. The Envoy proxy is a Pod too, in `envoy-gateway-system`, and the deny-all policy
blocks it like any other client. You will fix that in the exercise.

### Allow one client by label

The second policy lets Pods labeled `role: frontend` reach the `web` Pods on port 8080:

```bash
kubectl apply -f 03-networking/02-intermediate/examples/network-policies/allow-web-from-frontend.yaml
kubectl get networkpolicies
kubectl exec client -- wget -qO- -T 2 http://web
```

```text
networkpolicy.networking.k8s.io/allow-web-from-frontend created
NAME                      POD-SELECTOR   AGE
allow-web-from-frontend   app=web        0s
default-deny-ingress      <none>         8s
wget: download timed out
command terminated with exit code 1
```

Still blocked: `client` does not have the label yet. Add it:

```bash
kubectl label pod client role=frontend
kubectl exec client -- wget -qO- -T 2 http://web
```

```text
pod/client labeled
Served by web-56876695fb-2b6mx
```

Policies follow labels, so a new Pod with `role: frontend` would get access with no change to the policy. Read the
policy back in plain words:

```bash
kubectl describe networkpolicy allow-web-from-frontend
```

```text
Name:         allow-web-from-frontend
Namespace:    default
Created on:   2026-12-20 23:50:01 +0000 UTC
Labels:       <none>
Annotations:  <none>
Spec:
  PodSelector:     app=web
  Allowing ingress traffic:
    To Port: 8080/TCP
    From:
      PodSelector: role=frontend
  Not affecting egress traffic
  Policy Types: Ingress
```

The port is the **container** port, 8080, not the Service port 80: policies apply to Pods, after the Service has
chosen one. Keep both policies for the exercise.

> **In production:** start every namespace with a default-deny policy, then add one allow policy per real connection,
> stored next to the application's manifests. Labels become a security boundary, so control who can set them.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--networkpolicies).

## Further reading

- [Network Policies](https://kubernetes.io/docs/concepts/services-networking/network-policies/), from the official
  documentation.
- [kindnet network policies](https://kindnet.sigs.k8s.io/docs/user/network-policies/).
