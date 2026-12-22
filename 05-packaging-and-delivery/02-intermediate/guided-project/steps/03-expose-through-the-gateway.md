# Step 3: Expose it through the Gateway

Give the catalog a host name on the shop's Gateway, as a real team would: the platform owns the Gateway, and the
catalog's chart only brings an `HTTPRoute` that attaches to it.

You apply: [the Gateway API](../../../../03-networking/02-intermediate/01-gateway-api.md) and Envoy Gateway
([ADR-0006](../../../../docs/adr/0006-gateway-api-implementation-for-kind.md)).

## Install the platform part

If Envoy Gateway and the `shop` Gateway from topic `03` are not on your cluster any more, install them again. The
first command prints a few hundred lines; they are left out here.

```bash
kubectl apply --server-side -f https://github.com/envoyproxy/gateway/releases/download/v1.10.1/install.yaml
kubectl wait --timeout=5m -n envoy-gateway-system deployment/envoy-gateway --for=condition=Available
kubectl apply -f 03-networking/02-intermediate/examples/gateway/gatewayclass.yaml -f 03-networking/02-intermediate/examples/gateway/shop-gateway.yaml
kubectl wait --timeout=2m gateway/shop --for=condition=Accepted
```

```text
deployment.apps/envoy-gateway condition met
gatewayclass.gateway.networking.k8s.io/eg created
gateway.gateway.networking.k8s.io/shop created
gateway.gateway.networking.k8s.io/shop condition met
```

## Upgrade the release with the dev values

[`values-dev.yaml`](../values-dev.yaml) turns the route on and keeps 2 catalog Pods. The route's defaults in
`values.yaml` attach it to the Gateway `shop` with the host name `catalog.shop.local`.

Before upgrading, take a fingerprint of the generated password, so you can check that the upgrade keeps it:

```bash
kubectl get secret shop-catalog-db -o jsonpath="{.data.POSTGRES_PASSWORD}" | sha256sum
helm upgrade shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog -f 05-packaging-and-delivery/02-intermediate/guided-project/values-dev.yaml --wait --timeout 5m
kubectl get secret shop-catalog-db -o jsonpath="{.data.POSTGRES_PASSWORD}" | sha256sum
```

```text
0f341ac7bb71db9bf3865e05de12879a48be6bdc9f8f81817e961bbbcaee83e0  -
Release "shop" has been upgraded. Happy Helming!
NAME: shop
LAST DEPLOYED: Tue Dec 22 10:18:12 2026
NAMESPACE: default
STATUS: deployed
REVISION: 2
DESCRIPTION: Upgrade complete
NOTES:
The LeLe Shop catalog 1.0.0 is installed as release shop, with 2 catalog Pod(s) and one PostgreSQL Pod.

Check it from inside the cluster:
  helm test shop --logs

Open it from your computer:
  kubectl port-forward service/shop-catalog 8080:80
  curl http://localhost:8080/products

Through the Gateway shop, with the Host header catalog.shop.local:
  curl -H "Host: catalog.shop.local" http://localhost:8888/products   (after a port-forward to the Gateway's proxy on 8888)
0f341ac7bb71db9bf3865e05de12879a48be6bdc9f8f81817e961bbbcaee83e0  -
```

Same fingerprint: `lookup` found the Secret and kept its password. Check that the Gateway accepted the route:

```bash
kubectl get httproute shop-catalog
kubectl get httproute shop-catalog -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
```

```text
NAME           HOSTNAMES                AGE
shop-catalog   ["catalog.shop.local"]   0s
Accepted=True
ResolvedRefs=True
```

`Accepted` means the Gateway took the route; `ResolvedRefs` means the Service `shop-catalog` exists.

## Call the catalog through the Gateway

Find the proxy's Service, as in topic `03`, and forward local port 8888 to it in a second terminal:

```bash
kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=shop -o name
```

```text
service/envoy-default-shop-5be479ca
```

```bash
kubectl port-forward -n envoy-gateway-system service/envoy-default-shop-5be479ca 8888:80
```

Your Service name may end differently. Then:

```bash
curl -s -H "Host: catalog.shop.local" http://localhost:8888/products; echo
curl -s -H 'Host: catalog.shop.local' -X POST http://localhost:8888/products -H 'Content-Type: application/json' -d '{"name": "Gateway hoodie", "price": "59.00"}'; echo
curl -s -H 'Host: catalog.shop.local' -X POST http://localhost:8888/products -H 'Content-Type: application/json' -d '{"name": "", "price": "-1"}'; echo
curl -s -o /dev/null -w "%{http_code}\n" -H "Host: shop.local" http://localhost:8888/products
```

```text
[{"id":1,"name":"LeLe mug","price":"12.90"},{"id":2,"name":"LeLe sticker pack","price":"4.50"},{"id":3,"name":"LeLe hoodie","price":"49.00"}]
{"id":4,"name":"Gateway hoodie","price":"59.00"}
{"detail":[{"type":"string_too_short","loc":["body","name"],"msg":"String should have at least 1 character","input":"","ctx":{"min_length":1}},{"type":"greater_than","loc":["body","price"],"msg":"Input should be greater than 0","input":"-1","ctx":{"gt":0}}]}
404
```

The invalid product is rejected by the application (`422`, with FastAPI's explanation), and a request for another
host name gets Envoy's `404`: the route only matches `catalog.shop.local`. Keep the release and the Gateway for
step 4.

Next: [step 4, upgrade, roll back, and recover](04-upgrade-roll-back-and-recover.md).
