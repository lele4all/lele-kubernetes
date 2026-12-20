#!/usr/bin/env bash
# TEMPORARY: runs every command of 03-networking levels 00-02 and prints a transcript. Removed before merge.
set -u
run() { echo; echo "\$ $*"; bash -c "$*" 2>&1; echo "[exit $?]"; }
section() { echo; echo "################ $* ################"; }
cd "$GITHUB_WORKSPACE" || exit 1
curl -sSfLo /tmp/kind "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64"
curl -sSfLo /tmp/kubectl "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl"
sudo install -m 0755 /tmp/kind /usr/local/bin/kind; sudo install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
kind create cluster --config kind/single-node.yaml > /dev/null 2>&1
kubectl wait --for=condition=Ready nodes --all --timeout=120s > /dev/null
B=03-networking/01-beginner/examples
I=03-networking/02-intermediate/examples
W=02-workloads/01-beginner/examples/deployment-web.yaml
pf_start() { kubectl port-forward "$@" > /tmp/pf.log 2>&1 & PF=$!; sleep 3; echo "(port-forward log:)"; cat /tmp/pf.log; }
pf_stop() { kill $PF; wait $PF 2>/dev/null; }

section "00 check"

section "01-1 scale (rerun)"
kubectl apply -f $B/web-deployment.yaml -f $B/web-service.yaml -f $B/client.yaml > /dev/null
kubectl rollout status deployment/web > /dev/null; kubectl wait --for=condition=Ready pod/client --timeout=120s > /dev/null
CIP=$(kubectl get service web -o jsonpath='{.spec.clusterIP}')
run 'kubectl scale deployment web --replicas=1'
run 'kubectl wait --for=delete pod -l app=web --field-selector=status.phase!=Pending --timeout=5s 2>&1 | tail -n 1; sleep 5; kubectl get pods -l app=web'
run 'kubectl get endpointslices -l kubernetes.io/service-name=web'
run "kubectl exec client -- sh -c 'for i in 1 2 3; do wget -qO- http://web; done'"
run 'kubectl scale deployment web --replicas=3'
run 'kubectl rollout status deployment/web'
run 'sleep 2; kubectl get endpointslices -l kubernetes.io/service-name=web'

section "01 exercises (rerun)"
run 'kubectl exec client -- nslookup kubernetes.default.svc.cluster.local'
NIP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[0].address}')
run 'kubectl expose deployment web --name=web-np --type=NodePort --port=80 --target-port=http'
run 'kubectl get service web-np'
NP=$(kubectl get service web-np -o jsonpath='{.spec.ports[0].nodePort}')
run "sleep 3; curl -s -m 3 http://$NIP:$NP"
run 'kubectl delete service web-np'

section "02 exercise www (rerun)"
kubectl apply --server-side -f https://github.com/envoyproxy/gateway/releases/download/v1.10.1/install.yaml > /dev/null
kubectl wait --timeout=5m -n envoy-gateway-system deployment/envoy-gateway --for=condition=Available > /dev/null
kubectl apply -f $I/gateway/ > /dev/null
sleep 20
ES=$(kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=shop -o jsonpath='{.items[0].metadata.name}')
kubectl wait -n envoy-gateway-system --for=condition=Available deployment -l gateway.envoyproxy.io/owning-gateway-name=shop --timeout=120s > /dev/null
pf_start -n envoy-gateway-system service/$ES 8888:80
cat > /tmp/www-route.yaml <<'YAML'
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
YAML
run 'kubectl apply -f /tmp/www-route.yaml'
run 'sleep 3; curl -s -H "Host: www.shop.local" http://localhost:8888/'
run 'kubectl get httproutes'
run 'curl -si -H "Host: shop.local" http://localhost:8888/missing | grep -iE "^HTTP|^server"'
run 'curl -si -H "Host: other.local" http://localhost:8888/ | grep -iE "^HTTP|^server"'
pf_stop
run 'kind delete cluster --name lele'
