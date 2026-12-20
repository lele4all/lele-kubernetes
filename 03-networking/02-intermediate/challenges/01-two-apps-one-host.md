# Challenge: two applications on one host name

The LeLe Shop now has two applications: the `web` front end and a `catalog` service. Users must reach both through
the same host name, `shop.local`, without the catalog team changing their application.

[`two-apps-one-host/apps.yaml`](two-apps-one-host/apps.yaml) runs both, each with a Service. The `catalog`
application only knows the path `/`: it answers `LeLe catalog, served by <Pod>` there, and `404` everywhere else.

Start from the end of [lesson 1](../01-gateway-api.md): Envoy Gateway is installed, the Gateway `shop` exists, and
`kubectl port-forward` sends local port 8888 to its proxy. Remove the lesson's route and `web` Deployment and
Service, then apply the challenge's applications:

```bash
kubectl delete -f 03-networking/02-intermediate/examples/gateway/web-route.yaml
kubectl delete -f 03-networking/01-beginner/examples/web-deployment.yaml -f 03-networking/01-beginner/examples/web-service.yaml
kubectl apply -f 03-networking/02-intermediate/challenges/two-apps-one-host/apps.yaml
kubectl rollout status deployment/web
kubectl rollout status deployment/catalog
```

Right now nothing is routed: `curl -si -H "Host: shop.local" http://localhost:8888/catalog` returns `404 Not Found`.

## Requirements

1. Write **one** HTTPRoute named `shop`, attached to the Gateway `shop`, for the host `shop.local`.
2. `/catalog`, `/catalog/`, and every path below `/catalog/` go to the `catalog` Service. The catalog application must
   receive the path **without** the `/catalog` prefix.
3. Every other path goes to the `web` Service.
4. Use only standard Gateway API fields: no annotations, no Envoy Gateway resources.

## Acceptance criteria

With `-H "Host: shop.local"` and the port-forward on 8888:

| Request path | Expected answer |
| --- | --- |
| `/` | `200`, `Served by web-…` |
| `/catalog` | `200`, `LeLe catalog, served by catalog-…` |
| `/catalog/` | `200`, `LeLe catalog, served by catalog-…` |
| `/catalog/index.html` | `200`, `LeLe catalog, served by catalog-…` |
| `/catalogue` | `404` from **nginx** in a `web` Pod (not a catalog page, and not Envoy) |

- A request for another host name, such as `Host: www.example.com`, still gets `404` from Envoy.
- `kubectl get httproute shop` shows the route, and its `Accepted` and `ResolvedRefs` conditions are `True`.
- You can explain why `/catalogue` does not match your catalog rule.

Hint: read about the `URLRewrite` filter and how `PathPrefix` matches path segments.

No solution is provided. Share your solution and your explanation in
[Discussions](https://github.com/lele4all/lele-playground/discussions) if you want feedback.
