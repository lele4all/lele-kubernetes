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
run 'kubectl config current-context'
run 'kubectl get nodes'
run "kubectl apply -f $W"
run 'kubectl rollout status deployment/web'
run 'kubectl get pods -l app=web -o wide'
run "kubectl delete -f $W"

section "01-1 services"
run "kubectl apply -f $B/web-deployment.yaml"
run 'kubectl rollout status deployment/web'
run 'kubectl get pods -l app=web -o wide'
run "kubectl apply -f $B/client.yaml"
run 'kubectl wait --for=condition=Ready pod/client --timeout=120s'
IP=$(kubectl get pods -l app=web -o jsonpath='{.items[0].status.podIP}')
run "kubectl exec client -- wget -qO- http://$IP:8080"
P=$(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
run "kubectl delete pod $P"
run 'kubectl rollout status deployment/web'
run 'kubectl get pods -l app=web -o wide'
run "kubectl exec client -- wget -qO- -T 2 http://$IP:8080"
run "kubectl apply -f $B/web-service.yaml"
run 'kubectl get service web'
run 'kubectl describe service web'
run 'kubectl get endpointslices -l kubernetes.io/service-name=web'
CIP=$(kubectl get service web -o jsonpath='{.spec.clusterIP}')
run "kubectl exec client -- sh -c 'for i in 1 2 3 4 5 6; do wget -qO- http://$CIP; done'"
run 'kubectl scale deployment web --replicas=1'
run 'kubectl rollout status deployment/web'
run 'kubectl get endpointslices -l kubernetes.io/service-name=web'
run "kubectl exec client -- sh -c 'for i in 1 2 3; do wget -qO- http://$CIP; done'"
run 'kubectl scale deployment web --replicas=3'
run 'kubectl rollout status deployment/web'
run 'kubectl get endpointslices -l kubernetes.io/service-name=web'
run "kubectl get service web -o jsonpath='{.spec.ports[0].targetPort}{\"\\n\"}'"

section "01-2 dns"
run 'kubectl exec client -- cat /etc/resolv.conf'
run 'kubectl get service kube-dns -n kube-system'
run 'kubectl exec client -- nslookup web'
run 'kubectl exec client -- nslookup web.default.svc.cluster.local'
run "kubectl exec client -- sh -c 'for i in 1 2 3; do wget -qO- http://web; done'"
run 'kubectl create namespace shop'
run "kubectl apply -n shop -f $B/web-deployment.yaml -f $B/web-service.yaml"
run 'kubectl rollout status deployment/web -n shop'
run 'kubectl get services -A -l app=web'
run 'kubectl exec client -- wget -qO- http://web.shop'
run 'kubectl exec client -- wget -qO- http://web.shop.svc.cluster.local'
run 'kubectl exec client -- wget -qO- http://web'
run "kubectl apply -f $B/web-headless.yaml"
run 'kubectl get service web web-headless'
run 'kubectl exec client -- nslookup web-headless.default.svc.cluster.local'
run 'kubectl get pods -l app=web -o wide'
run 'kubectl delete namespace shop'
run "kubectl delete -f $B/web-headless.yaml"

section "01-3 port-forward and nodeport"
pf_start service/web 8080:80
run 'for i in 1 2 3; do curl -s http://localhost:8080; done'
pf_stop
run "kubectl apply -f $B/web-nodeport.yaml"
run 'kubectl get service web-nodeport'
run 'kubectl get nodes -o wide'
NIP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[0].address}')
run "kubectl exec client -- sh -c 'for i in 1 2 3; do wget -qO- http://$NIP:30080; done'"
run "curl -s -m 3 http://$NIP:30080"
run 'docker ps --format "{{.Names}}\t{{.Ports}}"'
run "kubectl delete -f $B/web-nodeport.yaml"

section "01 exercises"
run 'kubectl expose deployment web --name=web-typo --port=80 --target-port=http --selector=app=wbe'
run 'kubectl get endpointslices -l kubernetes.io/service-name=web-typo'
run 'kubectl exec client -- wget -qO- -T 3 http://web-typo'
run 'kubectl describe service web-typo | grep -E "Selector|Endpoints"'
run "kubectl patch service web-typo -p '{\"spec\":{\"selector\":{\"app\":\"web\"}}}'"
run 'kubectl get endpointslices -l kubernetes.io/service-name=web-typo'
run 'kubectl exec client -- wget -qO- -T 3 http://web-typo'
run 'kubectl delete service web-typo'
run 'kubectl create namespace shop'
run "kubectl apply -n shop -f $B/client.yaml"
run 'kubectl wait -n shop --for=condition=Ready pod/client --timeout=120s'
run 'kubectl exec -n shop client -- cat /etc/resolv.conf'
run 'kubectl exec -n shop client -- wget -qO- -T 3 http://web'
run 'kubectl exec -n shop client -- wget -qO- http://web.default'
run 'kubectl exec client -- nslookup kubernetes.default'
run 'kubectl get service kubernetes'
run 'kubectl delete namespace shop'
run 'kubectl expose deployment web --name=web-np --type=NodePort --port=80 --target-port=http'
run 'kubectl get service web-np'
NP=$(kubectl get service web-np -o jsonpath='{.spec.ports[0].nodePort}')
run "curl -s -m 3 http://$NIP:$NP"
run 'kubectl delete service web-np'
P=$(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
pf_start pod/$P 9090:8080
run 'for i in 1 2; do curl -s http://localhost:9090; done'
pf_stop

section "02-1 gateway"
run 'kubectl apply --server-side -f https://github.com/envoyproxy/gateway/releases/download/v1.10.1/install.yaml > /tmp/eg.txt; tail -n 3 /tmp/eg.txt; wc -l < /tmp/eg.txt'
run 'kubectl wait --timeout=5m -n envoy-gateway-system deployment/envoy-gateway --for=condition=Available'
run 'kubectl get pods -n envoy-gateway-system'
run 'kubectl get crds | grep gateway.networking.k8s.io'
run "kubectl apply -f $I/gateway/gatewayclass.yaml"
run 'kubectl wait --for=condition=Accepted gatewayclass/eg --timeout=60s'
run 'kubectl get gatewayclass'
run "kubectl apply -f $I/gateway/shop-gateway.yaml"
run 'kubectl wait --for=condition=Programmed gateway/shop --timeout=120s'
run 'kubectl get gateway shop'
run 'kubectl get pods,services -n envoy-gateway-system'
run "kubectl get gateway shop -o jsonpath='{range .status.conditions[*]}{.type}={.status} ({.reason}){\"\\n\"}{end}'"
run "kubectl apply -f $I/gateway/web-route.yaml"
run 'sleep 3; kubectl get httproute web'
run "kubectl get httproute web -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status} ({.reason}){\"\\n\"}{end}'"
run "kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=shop -o name"
ES=$(kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=shop -o jsonpath='{.items[0].metadata.name}')
pf_start -n envoy-gateway-system service/$ES 8888:80
run 'for i in 1 2 3; do curl -s -H "Host: shop.local" http://localhost:8888/; done'
run 'curl -s --resolve shop.local:8888:127.0.0.1 http://shop.local:8888/'
run 'curl -si -H "Host: other.local" http://localhost:8888/'
run 'curl -si -H "Host: shop.local" http://localhost:8888/missing | head -n 1'

section "02-2 ingress"
run "kubectl apply -f $I/ingress/web-ingress.yaml"
run 'sleep 5; kubectl get ingress web'
run 'kubectl get ingressclass'
run 'kubectl describe ingress web'
run "kubectl delete -f $I/ingress/web-ingress.yaml"

section "02-3 networkpolicy"
run 'kubectl get pods -n kube-system -l app=kindnet -o name'
run 'kubectl exec client -- wget -qO- -T 2 http://web'
run "kubectl apply -f $I/network-policies/default-deny-ingress.yaml"
run 'sleep 2; kubectl exec client -- wget -qO- -T 2 http://web'
run 'kubectl exec client -- nslookup web.default.svc.cluster.local'
run 'curl -s -m 3 -H "Host: shop.local" http://localhost:8888/; echo "curl exit $?"'
run "kubectl apply -f $I/network-policies/allow-web-from-frontend.yaml"
run 'kubectl get networkpolicies'
run 'sleep 2; kubectl exec client -- wget -qO- -T 2 http://web'
run 'kubectl label pod client role=frontend'
run 'sleep 2; kubectl exec client -- wget -qO- -T 2 http://web'
run 'kubectl describe networkpolicy allow-web-from-frontend'

section "02 exercises"
cat > /tmp/allow-gateway.yaml <<'YAML'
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
YAML
run 'kubectl get namespace envoy-gateway-system --show-labels'
run 'kubectl apply -f /tmp/allow-gateway.yaml'
run 'sleep 2; curl -s -m 3 -H "Host: shop.local" http://localhost:8888/'
run 'kubectl label pod client role-'
run 'sleep 2; kubectl exec client -- wget -qO- -T 2 http://web'
run "kubectl delete -f $I/network-policies/ -f /tmp/allow-gateway.yaml"
cp $I/gateway/web-route.yaml /tmp/web-route.yaml
python3 - <<'PY'
p='/tmp/web-route.yaml'; s=open(p).read()
s=s.replace("""  rules:
""","""  rules:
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
""")
open(p,'w').write(s)
PY
run 'cat /tmp/web-route.yaml | sed -n "/rules:/,\$p"'
run 'kubectl apply -f /tmp/web-route.yaml'
run 'sleep 3; curl -si -H "Host: shop.local" http://localhost:8888/old-shop | grep -iE "^HTTP|^location"'
run 'curl -sL -H "Host: shop.local" http://localhost:8888/old-shop/sale'
run 'curl -si -H "Host: shop.local" http://localhost:8888/old-shop/sale | grep -iE "^HTTP|^location"'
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
run 'sleep 3; curl -s -H "Host: www.shop.local" http://localhost:8888/any/path; kubectl get httproutes'
run 'kubectl delete -f /tmp/www-route.yaml'
run "kubectl apply -f $I/gateway/web-route.yaml"

section "challenge broken start"
C=03-networking/02-intermediate/challenges/two-apps-one-host
run "kubectl delete -f $I/gateway/web-route.yaml"
run "kubectl delete deployment web; kubectl delete service web"
run "kubectl apply -f $C/apps.yaml"
run 'kubectl rollout status deployment/web; kubectl rollout status deployment/catalog'
run 'kubectl get deployments,services'
run 'curl -si -H "Host: shop.local" http://localhost:8888/catalog | head -n 1'

section "challenge solution (verification only)"
cat > /tmp/shop-route.yaml <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: shop
spec:
  parentRefs:
    - name: shop
  hostnames:
    - shop.local
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /catalog
      filters:
        - type: URLRewrite
          urlRewrite:
            path:
              type: ReplacePrefixMatch
              replacePrefixMatch: /
      backendRefs:
        - name: catalog
          port: 80
    - backendRefs:
        - name: web
          port: 80
YAML
run 'kubectl apply -f /tmp/shop-route.yaml'
run 'sleep 3; for p in / /catalog /catalog/ /catalog/index.html /catalogue /about; do printf "%-20s " "$p"; curl -s -o /tmp/o -w "%{http_code} " -H "Host: shop.local" "http://localhost:8888$p"; head -c 60 /tmp/o; echo; done'
run 'curl -s -o /dev/null -w "%{http_code}\n" -H "Host: www.example.com" http://localhost:8888/catalog'
pf_stop
run 'kind delete cluster --name lele'
