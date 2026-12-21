# Exercises — 02 Intermediate

One exercise per lesson. Try each one before you open the solution. The exercises use the Gateway `shop`, the `web`
Deployment and Service, the `client` Pod, and the port-forward to the Envoy proxy on local port 8888 from the lessons.

## Exercise 1 — The Gateway API

Lesson: [The Gateway API](../01-gateway-api.md)

The shop used to live at `/old-shop`. Old links must keep working.

1. Copy [`examples/gateway/web-route.yaml`](../examples/gateway/web-route.yaml) to `/tmp/web-route.yaml` and add a
   rule that answers every request under `/old-shop` with a permanent redirect (`301`) to `/`. Use a standard
   HTTPRoute filter, not an annotation.
2. Apply it and check the status code and the `location` header for `/old-shop` and `/old-shop/sale`.
3. Why does the `location` header not contain port 8888?

<details>
<summary>Solution</summary>

Add a rule before the existing one. The order does not decide the match: the Gateway API always prefers the most
specific path.

```yaml
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /old-shop
      filters:
        - type: RequestRedirect
          requestRedirect:
            path:
              type: ReplaceFullPath
              replaceFullPath: /
            statusCode: 301
    - matches:
        - path:
            type: PathPrefix
            value: /
      backendRefs:
        - name: web
          port: 80
```

```bash
kubectl apply -f /tmp/web-route.yaml
curl -si -H "Host: shop.local" http://localhost:8888/old-shop | grep -iE "^HTTP|^location"
curl -si -H "Host: shop.local" http://localhost:8888/old-shop/sale | grep -iE "^HTTP|^location"
```

```text
httproute.gateway.networking.k8s.io/web configured
HTTP/1.1 301 Moved Permanently
location: http://shop.local/
HTTP/1.1 301 Moved Permanently
location: http://shop.local/
```

Question 3: the redirect is built from the request's host name and the listener's port, 80. Envoy does not know about
your port-forward. With a real DNS name and a load balancer on port 80, the link is right.

Put the original route back:

```bash
kubectl apply -f 03-networking/02-intermediate/examples/gateway/web-route.yaml
```

</details>

## Exercise 2 — The Ingress resource

Lesson: [The Ingress resource](../02-ingress.md)

A team gives you this Ingress for a new host name:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: www
spec:
  ingressClassName: nginx
  rules:
    - host: www.shop.local
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: web
                port:
                  number: 80
```

1. Write the equivalent HTTPRoute, `/tmp/www-route.yaml`, attached to the Gateway `shop`. Keep it as short as
   possible.
2. Apply it, call `http://www.shop.local/` through the Gateway, and list the HTTPRoutes.
3. The team also used the annotation `nginx.ingress.kubernetes.io/rewrite-target`. Why can you not copy it?

<details>
<summary>Solution</summary>

A rule with no `matches` matches every path, like `path: /` with `pathType: Prefix`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: www
spec:
  parentRefs:
    - name: shop
  hostnames:
    - www.shop.local
  rules:
    - backendRefs:
        - name: web
          port: 80
```

```bash
kubectl apply -f /tmp/www-route.yaml
curl -s -H "Host: www.shop.local" http://localhost:8888/
kubectl get httproutes
```

```text
httproute.gateway.networking.k8s.io/www created
Served by web-56876695fb-8pnpn
NAME   HOSTNAMES            AGE
web    ["shop.local"]       27s
www    ["www.shop.local"]   3s
```

Two routes, owned separately, on one Gateway.

Question 3: annotations are instructions for one controller. Envoy Gateway ignores them. The Gateway API has a
standard `URLRewrite` filter instead; you will need it in the challenge.

```bash
kubectl delete -f /tmp/www-route.yaml
```

</details>

## Exercise 3 — NetworkPolicies

Lesson: [NetworkPolicies](../03-network-policies.md)

The two policies from the lesson are applied, and requests through the Gateway time out.

1. Which label does every namespace carry automatically? Show it for `envoy-gateway-system`.
2. Write `/tmp/allow-gateway.yaml`: a policy named `allow-web-from-gateway` that lets every Pod in
   `envoy-gateway-system` reach the `web` Pods on port 8080. Apply it and call the Gateway again.
3. Remove the `role` label from `client`. Can it still reach `web`? Then delete all three policies.

<details>
<summary>Solution</summary>

```bash
kubectl get namespace envoy-gateway-system --show-labels
```

```text
NAME                   STATUS   AGE     LABELS
envoy-gateway-system   Active   2m32s   kubernetes.io/metadata.name=envoy-gateway-system
```

Kubernetes sets `kubernetes.io/metadata.name` on every namespace, so you can select a namespace by name:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-web-from-gateway
spec:
  podSelector:
    matchLabels:
      app: web
  policyTypes:
    - Ingress
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              kubernetes.io/metadata.name: envoy-gateway-system
      ports:
        - protocol: TCP
          port: 8080
```

```bash
kubectl apply -f /tmp/allow-gateway.yaml
curl -s -m 3 -H "Host: shop.local" http://localhost:8888/
kubectl label pod client role-
kubectl exec client -- wget -qO- -T 2 http://web
```

```text
networkpolicy.networking.k8s.io/allow-web-from-gateway created
Served by web-56876695fb-tm7n2
pod/client unlabeled
wget: download timed out
command terminated with exit code 1
```

The Gateway works again, and `client` lost its access with its label: the policies add up, and none of them allows
`client` any more.

```bash
kubectl delete -f 03-networking/02-intermediate/examples/network-policies/ -f /tmp/allow-gateway.yaml
```

```text
networkpolicy.networking.k8s.io "allow-web-from-frontend" deleted from default namespace
networkpolicy.networking.k8s.io "default-deny-ingress" deleted from default namespace
networkpolicy.networking.k8s.io "allow-web-from-gateway" deleted from default namespace
```

</details>
