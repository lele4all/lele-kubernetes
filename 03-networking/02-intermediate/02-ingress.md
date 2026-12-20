# The Ingress resource, and why the ecosystem is moving on

Before the Gateway API, HTTP traffic entered a cluster through an **Ingress**. Many clusters, Helm charts, and
tutorials still use it, so you must be able to read one. You will also see why an Ingress object on its own does
nothing, and how it maps to the Gateway API.

## Learning objectives

- Read an Ingress and explain each field.
- Explain why an Ingress needs a controller, and what happened to Ingress NGINX.
- Translate an Ingress into a Gateway and an HTTPRoute.

## Explanation

An Ingress puts the entry point and the routing rules in **one** object, with a class that names the controller:

| Ingress ([`examples/ingress/web-ingress.yaml`](examples/ingress/web-ingress.yaml)) | Gateway API equivalent |
| --- | --- |
| `ingressClassName: nginx` | `gatewayClassName` in the Gateway |
| The controller's own listener on ports 80 and 443 | `listeners` in the Gateway |
| `rules[].host: shop.local` | `hostnames` in the HTTPRoute |
| `paths[].path: /` with `pathType: Prefix` | `matches[].path` with `type: PathPrefix` |
| `backend.service` name and port | `backendRefs` |
| Annotations for rewrites, redirects, headers, timeouts (different for every controller) | Standard filters and fields, the same for every implementation |

The Ingress API is stable but **frozen**: it will not get new features. Anything beyond host and path routing lives
in controller-specific annotations, so an Ingress written for one controller rarely works with another. The most used
controller, **Ingress NGINX**, was retired in March 2026 and gets no more fixes, security fixes included. LeLe does
not install it.

## Example

The `web` Service from level 01 is running. Apply the Ingress and look at it:

```bash
kubectl apply -f 03-networking/02-intermediate/examples/ingress/web-ingress.yaml
kubectl get ingress web
kubectl get ingressclass
```

```text
ingress.networking.k8s.io/web created
NAME   CLASS   HOSTS        ADDRESS   PORTS   AGE
web    nginx   shop.local             80      5s
No resources found
```

The API server stored the object, but no `ADDRESS` appears and no IngressClass exists: no controller is watching
Ingress objects, so nothing serves this one. `describe` shows that the rule itself is valid:

```bash
kubectl describe ingress web
```

```text
Name:             web
Labels:           <none>
Namespace:        default
Address:          
Ingress Class:    nginx
Default backend:  <default>
Rules:
  Host        Path  Backends
  ----        ----  --------
  shop.local  
              /   web:80 (10.244.0.10:8080,10.244.0.13:8080,10.244.0.14:8080)
Annotations:  <none>
Events:       <none>
```

Compare it with [`examples/gateway/web-route.yaml`](examples/gateway/web-route.yaml) from lesson 1: same host, same
path, same backend, in an HTTPRoute that the Gateway `shop` actually serves. Delete the Ingress:

```bash
kubectl delete -f 03-networking/02-intermediate/examples/ingress/web-ingress.yaml
```

```text
ingress.networking.k8s.io "web" deleted from default namespace
```

> **In production:** when you inherit a cluster that still uses Ingress NGINX, plan its migration. The Kubernetes
> project's [`ingress2gateway`](https://github.com/kubernetes-sigs/ingress2gateway) tool converts Ingress objects,
> including common annotations, into Gateway API resources; review its output like any generated code.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--the-ingress-resource).

## Further reading

- [Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/), from the official documentation.
- [Migrating from Ingress](https://gateway-api.sigs.k8s.io/guides/getting-started/migrating-from-ingress/), from the Gateway API
  project.
