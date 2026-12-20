# Cluster DNS: find a Service by its name

A Service address is stable, but nobody wants `10.96.135.12` in a configuration file. Every Service also gets a
**DNS name**, and every Pod is set up to use the cluster's DNS server. This is how the catalog service will find its
database later: by name.

## Learning objectives

- Read a Pod's DNS configuration and explain the search list.
- Reach a Service by its short name, by `<service>.<namespace>`, and by its full name.
- Use a headless Service to get the addresses of the Pods themselves.

## Explanation

CoreDNS runs in `kube-system` behind a Service named `kube-dns`. Each Service gets a name of the form:

```text
<service>.<namespace>.svc.cluster.local
```

| From a Pod in… | `web` resolves to | Write |
| --- | --- | --- |
| The same namespace | The `web` Service of that namespace | `web` |
| Another namespace | Nothing, or a different `web` Service | `web.default`, or the full name |

The short names work because of the **search list** in each Pod's `/etc/resolv.conf`: the resolver tries the name
with each suffix in turn. `ndots:5` means that a name with fewer than five dots goes through the search list first.

A **headless** Service (`clusterIP: None`) has no virtual IP: its DNS name returns the IP address of each ready Pod.
StatefulSets use it so that each database replica has its own name (`04-configuration-and-storage`).

## Example

The `web` Deployment, its Service, and the `client` Pod from lesson 1 are still running. Look at the client's DNS
configuration:

```bash
kubectl exec client -- cat /etc/resolv.conf
kubectl get service kube-dns -n kube-system
```

```text
search default.svc.cluster.local svc.cluster.local cluster.local us-west-2.compute.internal
nameserver 10.96.0.10
options ndots:5
NAME       TYPE        CLUSTER-IP   EXTERNAL-IP   PORT(S)                  AGE
kube-dns   ClusterIP   10.96.0.10   <none>        53/UDP,53/TCP,9153/TCP   2m50s
```

The name server is the `kube-dns` Service. The first search domain contains the Pod's namespace, `default`. The last
one comes from the computer that runs Kind, so yours will differ.

Look up the full name. Use the full name with BusyBox `nslookup`: it prints an error for every search domain that does
not match, and exits with code 1, even when the name resolves.

```bash
kubectl exec client -- nslookup web.default.svc.cluster.local
```

```text
Server:  10.96.0.10
Address: 10.96.0.10:53

Name: web.default.svc.cluster.local
Address: 10.96.135.12
```

The name returns the `CLUSTER-IP` of the Service. Applications use the short name:

```bash
kubectl exec client -- sh -c 'for i in 1 2 3; do wget -qO- http://web; done'
```

```text
Served by web-56876695fb-tm7n2
Served by web-56876695fb-hzdxf
Served by web-56876695fb-hzdxf
```

### Services in another namespace

Run a second copy of the application in a namespace named `shop`:

```bash
kubectl create namespace shop
kubectl apply -n shop -f 03-networking/01-beginner/examples/web-deployment.yaml -f 03-networking/01-beginner/examples/web-service.yaml
kubectl rollout status deployment/web -n shop
kubectl get services -A -l app=web
```

```text
namespace/shop created
deployment.apps/web created
service/web created
...
deployment "web" successfully rolled out
NAMESPACE   NAME   TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)   AGE
default     web    ClusterIP   10.96.135.12   <none>        80/TCP    2m21s
shop        web    ClusterIP   10.96.136.72   <none>        80/TCP    1s
```

Two Services named `web`, with different addresses. From `client`, in `default`:

```bash
kubectl exec client -- wget -qO- http://web.shop
kubectl exec client -- wget -qO- http://web.shop.svc.cluster.local
kubectl exec client -- wget -qO- http://web
```

```text
Served by web-56876695fb-kwjwg
Served by web-56876695fb-fkpx9
Served by web-56876695fb-2b6mx
```

`web.shop` and the full name reach the Pods in `shop`; the short name `web` still reaches the Pods in `default`. The
manifest is the same in both namespaces, which is why LeLe manifests never set `metadata.namespace`.

### A headless Service

Apply [`examples/web-headless.yaml`](examples/web-headless.yaml), the same selector with `clusterIP: None`:

```bash
kubectl apply -f 03-networking/01-beginner/examples/web-headless.yaml
kubectl get service web web-headless
kubectl exec client -- nslookup web-headless.default.svc.cluster.local
kubectl get pods -l app=web -o wide
```

```text
service/web-headless created
NAME           TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)   AGE
web            ClusterIP   10.96.135.12   <none>        80/TCP    2m22s
web-headless   ClusterIP   None           <none>        80/TCP    0s
Server:  10.96.0.10
Address: 10.96.0.10:53

Name: web-headless.default.svc.cluster.local
Address: 10.244.0.13
Name: web-headless.default.svc.cluster.local
Address: 10.244.0.10
Name: web-headless.default.svc.cluster.local
Address: 10.244.0.14
NAME                   READY   STATUS    RESTARTS   AGE     IP            NODE                 NOMINATED NODE   READINESS GATES
web-56876695fb-2b6mx   1/1     Running   0          5s      10.244.0.13   lele-control-plane   <none>           <none>
web-56876695fb-hzdxf   1/1     Running   0          5s      10.244.0.14   lele-control-plane   <none>           <none>
web-56876695fb-tm7n2   1/1     Running   0          2m31s   10.244.0.10   lele-control-plane   <none>           <none>
```

Three addresses, one per Pod: the client chooses, not `kube-proxy`. Clean up the namespace and the headless Service:

```bash
kubectl delete namespace shop
kubectl delete -f 03-networking/01-beginner/examples/web-headless.yaml
```

```text
namespace "shop" deleted
service "web-headless" deleted from default namespace
```

> **In production:** for calls between namespaces, write `<service>.<namespace>` or the full name in configuration.
> A short name only works from the same namespace, and silently breaks when the caller moves.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--cluster-dns).

## Further reading

- [DNS for Services and Pods](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/), from the
  official documentation.
- [Headless Services](https://kubernetes.io/docs/concepts/services-networking/service/#headless-services).
