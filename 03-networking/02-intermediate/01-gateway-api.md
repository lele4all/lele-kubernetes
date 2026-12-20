# The Gateway API: Gateways and HTTPRoutes

A Service gives Pods one address inside the cluster. Real users arrive over HTTP, with host names and paths, and one
entry point usually serves many applications. The **Gateway API** is the Kubernetes standard for this: it describes
entry points and routing rules, and an **implementation** runs the proxy that applies them.

## Learning objectives

- Install Envoy Gateway and explain what its controller and proxy do.
- Explain the three Gateway API resources and which team owns each one.
- Route requests by host name to a Service, and read the status of a Gateway and an HTTPRoute.

## Explanation

| Resource | Says | Usually owned by |
| --- | --- | --- |
| `GatewayClass` | Which implementation handles Gateways of this class (cluster-scoped) | Platform team, once per cluster |
| `Gateway` | An entry point: listeners with protocol, port, and which routes may attach | Platform or operations team |
| `HTTPRoute` | Rules for one application: host names, path and header matches, backend Services | Application team |

The split is the main improvement over Ingress: an application team can change its own routes without touching the
shared entry point, and the Gateway decides which namespaces may attach routes (`allowedRoutes`).

LeLe uses **Envoy Gateway** on Kind ([ADR-0006](../../docs/adr/0006-gateway-api-implementation-for-kind.md)). Its
controller watches Gateway API resources and, for each Gateway, starts an Envoy proxy Deployment and a `LoadBalancer`
Service. Kind has no cloud load balancer, so that Service never gets an address: you reach the proxy with
`kubectl port-forward` instead. On a managed cluster the same manifests get a public address.

## Example

The `web` Deployment and Service from level 01 are running. If not, apply
[`web-deployment.yaml`](../01-beginner/examples/web-deployment.yaml) and
[`web-service.yaml`](../01-beginner/examples/web-service.yaml).

### Install Envoy Gateway

The release manifest installs the Gateway API CRDs (v1.6.1), Envoy Gateway's own CRDs, and the controller in the
`envoy-gateway-system` namespace. `--server-side` is needed because some CRDs are too large for a client-side apply.

```bash
kubectl apply --server-side -f https://github.com/envoyproxy/gateway/releases/download/v1.10.1/install.yaml
kubectl wait --timeout=5m -n envoy-gateway-system deployment/envoy-gateway --for=condition=Available
kubectl get pods -n envoy-gateway-system
```

```text
...
rolebinding.rbac.authorization.k8s.io/eg-gateway-helm-certgen serverside-applied
job.batch/eg-gateway-helm-certgen serverside-applied
mutatingwebhookconfiguration.admissionregistration.k8s.io/envoy-gateway-topology-injector.envoy-gateway-system serverside-applied
deployment.apps/envoy-gateway condition met
NAME                             READY   STATUS      RESTARTS   AGE
eg-gateway-helm-certgen-hszh9    0/1     Completed   0          6s
envoy-gateway-684746c48f-hdbvf   1/1     Running     0          6s
```

The apply prints 41 lines, one per object. The Gateway API is now part of your cluster's API:

```bash
kubectl get crds | grep gateway.networking.k8s.io
```

```text
backendtlspolicies.gateway.networking.k8s.io          Namespaced   v1(storage),v1alpha3            2026-12-20T23:47:34Z
gatewayclasses.gateway.networking.k8s.io              Cluster      v1(storage),v1beta1             2026-12-20T23:47:34Z
gateways.gateway.networking.k8s.io                    Namespaced   v1(storage),v1beta1             2026-12-20T23:47:34Z
grpcroutes.gateway.networking.k8s.io                  Namespaced   v1(storage)                     2026-12-20T23:47:34Z
httproutes.gateway.networking.k8s.io                  Namespaced   v1(storage),v1beta1             2026-12-20T23:47:34Z
listenersets.gateway.networking.k8s.io                Namespaced   v1(storage)                     2026-12-20T23:47:34Z
referencegrants.gateway.networking.k8s.io             Namespaced   v1,v1beta1(storage)             2026-12-20T23:47:34Z
tcproutes.gateway.networking.k8s.io                   Namespaced   v1(storage),v1alpha2            2026-12-20T23:47:34Z
tlsroutes.gateway.networking.k8s.io                   Namespaced   v1(storage),v1alpha2,v1alpha3   2026-12-20T23:47:34Z
udproutes.gateway.networking.k8s.io                   Namespaced   v1(storage),v1alpha2            2026-12-20T23:47:34Z
```

### The GatewayClass and the Gateway

[`examples/gateway/gatewayclass.yaml`](examples/gateway/gatewayclass.yaml) names Envoy Gateway's controller.
[`examples/gateway/shop-gateway.yaml`](examples/gateway/shop-gateway.yaml) asks for one HTTP listener on port 80 that
accepts routes from its own namespace:

```bash
kubectl apply -f 03-networking/02-intermediate/examples/gateway/gatewayclass.yaml
kubectl wait --for=condition=Accepted gatewayclass/eg --timeout=60s
kubectl get gatewayclass
kubectl apply -f 03-networking/02-intermediate/examples/gateway/shop-gateway.yaml
```

```text
gatewayclass.gateway.networking.k8s.io/eg created
gatewayclass.gateway.networking.k8s.io/eg condition met
NAME   CONTROLLER                                      ACCEPTED   AGE
eg     gateway.envoyproxy.io/gatewayclass-controller   True       0s
gateway.gateway.networking.k8s.io/shop created
```

Wait a minute for the proxy to start, then look at what the controller created:

```bash
kubectl get gateway shop
kubectl get pods,services -n envoy-gateway-system
```

```text
NAME   CLASS   ADDRESS   PROGRAMMED   AGE
shop   eg                False        2m
NAME                                               READY   STATUS    RESTARTS   AGE
pod/envoy-default-shop-5be479ca-6d6b996fd7-vhx8d   2/2     Running   0          119s
pod/envoy-gateway-684746c48f-hdbvf                 1/1     Running   0          2m6s

NAME                                  TYPE           CLUSTER-IP      EXTERNAL-IP   PORT(S)                                            AGE
service/envoy-default-shop-5be479ca   LoadBalancer   10.96.84.177    <pending>     80:32076/TCP                                       119s
service/envoy-gateway                 ClusterIP      10.96.156.232   <none>        18000/TCP,18001/TCP,18002/TCP,19001/TCP,9443/TCP   2m6s
```

The `envoy-default-shop-…` Pod is the proxy for the Gateway `shop` in namespace `default`. Its `LoadBalancer` Service
is `<pending>`, so the Gateway has no address. The conditions say exactly that:

```bash
kubectl get gateway shop -o jsonpath='{range .status.conditions[*]}{.type}={.status} ({.reason}){"\n"}{end}'
```

```text
Accepted=True (Accepted)
Programmed=False (AddressNotAssigned)
```

`Accepted` means the configuration is valid. `Programmed=False` here only means "no external address", which is
expected on Kind. The proxy works.

### An HTTPRoute

[`examples/gateway/web-route.yaml`](examples/gateway/web-route.yaml) attaches to the Gateway (`parentRefs`) and sends
every path of `shop.local` to the `web` Service on port 80:

```bash
kubectl apply -f 03-networking/02-intermediate/examples/gateway/web-route.yaml
kubectl get httproute web
kubectl get httproute web -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status} ({.reason}){"\n"}{end}'
```

```text
httproute.gateway.networking.k8s.io/web created
NAME   HOSTNAMES        AGE
web    ["shop.local"]   3s
Accepted=True (Accepted)
ResolvedRefs=True (ResolvedRefs)
```

`Accepted`: the Gateway took the route. `ResolvedRefs`: the backend Service exists. Check these two conditions first
whenever a route does not work.

### Send requests through the Gateway

Find the proxy's Service and forward local port 8888 to it. Keep this command running in its own terminal for the
rest of the level:

```bash
kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=shop -o name
kubectl port-forward -n envoy-gateway-system service/envoy-default-shop-5be479ca 8888:80
```

```text
service/envoy-default-shop-5be479ca
Forwarding from 127.0.0.1:8888 -> 10080
Forwarding from [::1]:8888 -> 10080
```

`shop.local` is not a real DNS name, so set the `Host` header yourself, or tell `curl` to resolve it to `127.0.0.1`:

```bash
for i in 1 2 3; do curl -s -H "Host: shop.local" http://localhost:8888/; done
curl -s --resolve shop.local:8888:127.0.0.1 http://shop.local:8888/
```

```text
Served by web-56876695fb-tm7n2
Served by web-56876695fb-2b6mx
Served by web-56876695fb-hzdxf
Served by web-56876695fb-2b6mx
```

Envoy load-balances across the Pods on its own: it reads the endpoints, not the Service's virtual IP. Now two
requests that return `404`, for different reasons:

```bash
curl -si -H "Host: other.local" http://localhost:8888/ | grep -iE "^HTTP|^server"
curl -si -H "Host: shop.local" http://localhost:8888/missing | grep -iE "^HTTP|^server"
```

```text
HTTP/1.1 404 Not Found
HTTP/1.1 404 Not Found
server: nginx/1.30.6
```

The first `404` comes from Envoy: no route matches `other.local`. The second comes from nginx: the route matched and
`web` has no page `/missing`. The `server` header tells them apart.

> **In production:** the platform team owns the GatewayClass and the Gateway, including TLS certificates and which
> namespaces may attach routes. Application teams only write HTTPRoutes. Give each Gateway a real DNS name that points
> to its load balancer address.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--the-gateway-api).

## Further reading

- [Gateway API](https://gateway-api.sigs.k8s.io/), the project site, including the
  [API overview](https://gateway-api.sigs.k8s.io/docs/concepts/api-overview/).
- [Envoy Gateway quickstart](https://gateway.envoyproxy.io/docs/tasks/quickstart/).
- [Gateway API on Kubernetes](https://kubernetes.io/docs/concepts/services-networking/gateway/), from the official
  documentation.
