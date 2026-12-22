#!/usr/bin/env bash
# TEMPORARY: runs every command of the 05-packaging-and-delivery guided project and prints a transcript. Removed before merge.
set -u
run() { echo; echo "\$ $*"; bash -c "$*" 2>&1; echo "[exit $?]"; }
section() { echo; echo "################ $* ################"; }
cd "$GITHUB_WORKSPACE" || exit 1
curl -sSfLo /tmp/kind "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64"
curl -sSfLo /tmp/kubectl "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl"
curl -fsSL https://get.helm.sh/helm-v4.3.3-linux-amd64.tar.gz | tar -xz -C /tmp
sudo install -m 0755 /tmp/kind /usr/local/bin/kind; sudo install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
sudo install -m 0755 /tmp/linux-amd64/helm /usr/local/bin/helm
kind create cluster --config kind/single-node.yaml > /dev/null 2>&1
kubectl wait --for=condition=Ready nodes --all --timeout=120s > /dev/null
G=05-packaging-and-delivery/02-intermediate/guided-project
C=$G/charts/lele-shop-catalog
N=03-networking/02-intermediate/examples/gateway
pf() { kubectl port-forward "$@" > /dev/null 2>&1 & sleep 3; }
stoppf() { kill %1 2>/dev/null; wait 2>/dev/null; }

section "step 1 plain manifests"
run "ls $G/manifests"
run "kubectl apply -f $G/manifests/"
run 'kubectl rollout status statefulset/catalog-db --timeout=180s'
run 'kubectl rollout status deployment/catalog --timeout=180s'
run 'kubectl get pods,services,pvc -l app.kubernetes.io/part-of=lele-shop'
run 'kubectl get pods -l app.kubernetes.io/name=catalog -o jsonpath="{.items[0].status.containerStatuses[0].imageID}"; echo'
pf service/catalog 8080:80
run 'curl -s http://localhost:8080/health; echo'
run 'curl -s http://localhost:8080/products; echo'
run "curl -s -X POST http://localhost:8080/products -H 'Content-Type: application/json' -d '{\"name\": \"Kubernetes mug\", \"price\": \"14.90\"}'; echo"
stoppf
run 'kubectl delete pod catalog-db-0'
run 'sleep 3; kubectl get pods -l app.kubernetes.io/part-of=lele-shop'
run 'kubectl wait --for=condition=Ready pod/catalog-db-0 --timeout=180s'
run 'kubectl wait --for=condition=Ready pods -l app.kubernetes.io/name=catalog --timeout=120s'
pf service/catalog 8080:80
run 'curl -s http://localhost:8080/products; echo'
stoppf
run "kubectl delete -f $G/manifests/"
run 'kubectl delete pvc data-catalog-db-0'

section "step 2 chart"
run "find $C -type f | sort"
run "helm lint --strict $C"
run "helm template shop $C --show-only templates/catalog-deployment.yaml | grep -E 'image:|DB_HOST' -A1"
run "helm template shop $C --set database.password=x --set database.existingSecret=y"
run "helm template shop $C --set catalog.image.digest=1.0.0"
run "helm install shop $C --wait --timeout 5m"
run 'kubectl get pods,services,pvc -l app.kubernetes.io/instance=shop'
run 'helm test shop --logs'
run 'kubectl get secret shop-catalog-db -o jsonpath="{.data.POSTGRES_PASSWORD}" | base64 -d | wc -c'

section "step 3 gateway"
run 'kubectl apply --server-side -f https://github.com/envoyproxy/gateway/releases/download/v1.10.1/install.yaml > /dev/null; echo applied'
run 'kubectl wait --timeout=5m -n envoy-gateway-system deployment/envoy-gateway --for=condition=Available'
run "kubectl apply -f $N/gatewayclass.yaml -f $N/shop-gateway.yaml"
run 'kubectl wait --timeout=2m gateway/shop --for=condition=Accepted'
run 'kubectl get secret shop-catalog-db -o jsonpath="{.data.POSTGRES_PASSWORD}" | sha256sum'
run "helm upgrade shop $C -f $G/values-dev.yaml --wait --timeout 5m"
run 'kubectl get secret shop-catalog-db -o jsonpath="{.data.POSTGRES_PASSWORD}" | sha256sum'
run 'kubectl get httproute shop-catalog'
run 'kubectl get httproute shop-catalog -o jsonpath="{range .status.parents[0].conditions[*]}{.type}={.status}{\"\\n\"}{end}"'
run 'kubectl wait --timeout=3m -n envoy-gateway-system pods -l gateway.envoyproxy.io/owning-gateway-name=shop --for=condition=Ready'
SVC=$(kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=shop -o name)
run 'kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=shop -o name'
pf -n envoy-gateway-system "$SVC" 8888:80
run 'curl -s -H "Host: catalog.shop.local" http://localhost:8888/products; echo'
run "curl -s -H 'Host: catalog.shop.local' -X POST http://localhost:8888/products -H 'Content-Type: application/json' -d '{\"name\": \"Gateway hoodie\", \"price\": \"59.00\"}'; echo"
run "curl -s -H 'Host: catalog.shop.local' -X POST http://localhost:8888/products -H 'Content-Type: application/json' -d '{\"name\": \"\", \"price\": \"-1\"}'; echo"
run 'curl -s -o /dev/null -w "%{http_code}\n" -H "Host: shop.local" http://localhost:8888/products'
stoppf

section "step 4 upgrade rollback"
run "helm upgrade shop $C -f $G/values-dev.yaml --set catalog.replicaCount=3 --wait --timeout 5m > /dev/null; kubectl get deployment shop-catalog"
run "helm upgrade shop $C -f $G/values-dev.yaml --set catalog.image.digest=sha256:0000000000000000000000000000000000000000000000000000000000000000 --rollback-on-failure --timeout 90s"
run 'helm history shop'
run 'kubectl get pods -l app.kubernetes.io/instance=shop'
run 'helm test shop --logs'
run 'kubectl delete pod shop-catalog-db-0'
run 'kubectl wait --for=condition=Ready pod/shop-catalog-db-0 --timeout=180s'
run 'kubectl wait --for=condition=Ready pods -l app.kubernetes.io/name=catalog --timeout=120s'
pf service/shop-catalog 8080:80
run 'curl -s http://localhost:8080/products; echo'
stoppf

section "step 4 uninstall pitfall"
run 'helm uninstall shop'
run 'kubectl get pvc'
run "helm install shop $C -f $G/values-dev.yaml --wait --timeout 90s"
run 'kubectl get pods -l app.kubernetes.io/instance=shop'
run 'kubectl logs statefulset/shop-catalog-db | grep -iE "FATAL|skipping" | tail -n 3'
run 'helm uninstall shop'
run 'kubectl delete pvc data-shop-catalog-db-0'

section "step 5 ci"
run "helm install shop $C -f $C/ci/ci-values.yaml --wait --timeout 5m"
run 'helm test shop --logs'
run 'helm uninstall shop'
run 'kubectl delete pvc -l app.kubernetes.io/instance=shop'
run 'kind delete cluster --name lele'

section "challenge baseline multi-node"
kind create cluster --config kind/multi-node.yaml > /dev/null 2>&1
kubectl wait --for=condition=Ready nodes --all --timeout=180s > /dev/null
run 'kubectl get nodes'
run "helm install shop $C --wait --timeout 5m > /dev/null; kubectl get pods -l app.kubernetes.io/instance=shop -o wide"
run 'kubectl apply -f 05-packaging-and-delivery/02-intermediate/challenges/survive-a-node-failure/traffic.yaml'
run 'kubectl wait --for=condition=Ready pod/traffic --timeout=120s; sleep 5; kubectl logs traffic --tail=2'
DB_NODE=$(kubectl get pod shop-catalog-db-0 -o jsonpath='{.spec.nodeName}')
TARGET=$(kubectl get pods -l app.kubernetes.io/name=catalog -o jsonpath='{range .items[*]}{.spec.nodeName}{"\n"}{end}' | grep -vx "$DB_NODE" | grep -v control-plane | head -1)
[ -z "$TARGET" ] && TARGET=$(kubectl get nodes -o name | grep worker | sed 's#node/##' | grep -vx "$DB_NODE" | head -1)
echo "DB node: $DB_NODE, drained node: $TARGET"
run "kubectl drain $TARGET --ignore-daemonsets --delete-emptydir-data --timeout=120s"
run 'sleep 20; kubectl get pods -l app.kubernetes.io/instance=shop -o wide'
run 'kubectl logs traffic | grep -c FAIL'
run 'kubectl logs traffic --tail=1'
run "kubectl uncordon $TARGET"
run 'kind delete cluster --name lele-multi'
