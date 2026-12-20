#!/usr/bin/env bash
# TEMPORARY (run 3): commands whose output was not yet captured exactly. Removed before merge.
set -u
run() { echo; echo "\$ $*"; bash -c "$*" 2>&1; echo "[exit $?]"; }
section() { echo; echo "################ $* ################"; }
B=01-cluster-basics
cd "$GITHUB_WORKSPACE" || exit 1
for f in kind kubectl; do :; done
curl -sSfLo /tmp/kind "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64"
curl -sSfLo /tmp/kubectl "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl"
sudo install -m 0755 /tmp/kind /usr/local/bin/kind; sudo install -m 0755 /tmp/kubectl /usr/local/bin/kubectl

section "00 exercise 3"
run 'kind get clusters'
run 'kind create cluster --config kind/single-node.yaml'
run 'kubectl wait --for=condition=Ready nodes --all --timeout=120s'
run 'kubectl version'
run 'docker ps --format "table {{.Names}}\t{{.Image}}"'
cat > /tmp/catalog-settings.yaml <<'YAML'
apiVersion: v1
kind: ConfigMap
metadata:
  name: catalog-settings
  labels:
    app: catalog
data:
  PAGE_SIZE: "50"
  greeting: >
    Hello
    and welcome
  banner.txt: |
    LeLe Shop
    Catalog
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: catalog-flags
data:
  NEW_SEARCH: "false"
YAML
run 'kubectl apply --dry-run=server -f /tmp/catalog-settings.yaml'
run 'kind delete cluster --name lele'
run 'kind get clusters'
run 'kind create cluster --config kind/single-node.yaml'
run 'kubectl wait --for=condition=Ready nodes --all --timeout=120s'

section "01-1"
run "kubectl get --raw '/readyz?verbose' | tail -n 5"

section "01-3 and 01 exercises"
run "kubectl apply -f $B/01-beginner/examples/pod-web.yaml"
run 'kubectl wait --for=condition=Ready pod/web --timeout=120s'
run 'kubectl explain pod.spec.containers.resources | head -n 9'
run 'kubectl get events --sort-by=.lastTimestamp | tail -n 4'
run "kubectl get pod web -o jsonpath='{.status.podIP}{\"\\n\"}'"
run 'sleep 3; kubectl logs web --tail=3'
run 'kubectl explain pod.spec.containers.ports.containerPort'
run 'kubectl delete pod web'
run 'kubectl run oops --image=nginx:1.30-alpine'
run 'kubectl wait --for=condition=Ready pod/oops --timeout=120s'
run 'kubectl exec oops -- id'
run 'kubectl delete pod oops'

section "02-1 annotate"
run "kubectl apply -f $B/02-intermediate/examples/labels/pods.yaml"
run 'kubectl wait --for=condition=Ready pod --all --timeout=120s'
run 'kubectl annotate pod web-dev lele4all.github.io/ticket="SHOP-42"'
run "kubectl get pod web-dev -o jsonpath='{.metadata.annotations.lele4all\\.github\\.io/ticket}{\"\\n\"}'"
run "kubectl delete -f $B/02-intermediate/examples/labels/pods.yaml"

section "02-2 v2"
F=$B/02-intermediate/examples/declarative/catalog-pod.yaml
cp "$F" /tmp/orig.yaml
run "kubectl apply -f $F"
run 'kubectl wait --for=condition=Ready pod/catalog --timeout=120s'
sed -i 's/version: "1"/version: "2"/' "$F"
run "kubectl apply -f $F"
run 'kubectl get pod catalog -L version'
cp /tmp/orig.yaml "$F"
run "kubectl delete -f $F"

section "02 exercise 2"
run "kubectl apply -f $F"
run 'kubectl wait --for=condition=Ready pod/catalog --timeout=120s'
sed -i 's#nginx-unprivileged:1.30-alpine#nginx-unprivileged:1.31-alpine#' "$F"
run "kubectl diff -f $F | grep -E '^[-+] '"
run "kubectl apply -f $F"
run 'sleep 5; kubectl wait --for=condition=Ready pod/catalog --timeout=120s'
run 'kubectl get pod catalog'
run 'kubectl exec catalog -- nginx -v'
run "kubectl delete -f $F"
cp /tmp/orig.yaml "$F"
run "git status --short"

section "02 exercise 3"
run 'kubectl config set-context lele-system --cluster=kind-lele --user=kind-lele --namespace=kube-system'
run 'kubectl get pods --context lele-system | head -n 3'
run 'kubectl config get-contexts -o name'
run 'kubectl config delete-context lele-system'
run 'kubectl get nodes'

section "02 exercise 4"
run 'kubectl run sleeper --image=alpine:3.25 --command -- sh -c "echo starting; sleep 3; exit 3"'
run "kubectl wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CrashLoopBackOff pod/sleeper --timeout=120s"
run 'kubectl get pod sleeper'
run "kubectl get pod sleeper -o jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}{\"\\n\"}'"
run 'kubectl logs sleeper --previous'
run 'kubectl delete pod sleeper'

section "02-5"
M=$B/02-intermediate/examples/multi-container
run "kubectl apply -f $M/sidecar.yaml"
run 'kubectl wait --for=condition=Ready pod/status-page --timeout=120s'
run 'kubectl logs status-page | head -n 1'
run 'kubectl exec status-page -c writer -- cat /html/index.html'
run 'kubectl exec status-page -c writer -- wget -qO- http://127.0.0.1:8080'
run 'sleep 6; kubectl exec status-page -c writer -- wget -qO- http://127.0.0.1:8080'
run "kubectl apply -f $M/init-container.yaml"
run 'kubectl wait --for=condition=Ready pod/welcome --timeout=120s'
run 'kubectl exec welcome -c nginx -- wget -qO- http://127.0.0.1:8080'
run "kubectl delete -f $M/"

section "02 exercise 5"
run "sed 's/kubernetes.default.svc.cluster.local/catalog-db/' $M/init-container.yaml > /tmp/init-broken.yaml"
run 'kubectl apply -f /tmp/init-broken.yaml'
run 'sleep 20; kubectl get pod welcome'
run 'kubectl logs welcome -c prepare --tail=3'
run 'kubectl delete -f /tmp/init-broken.yaml'

section "challenge broken"
C=$B/02-intermediate/challenges/broken-pods
run "kubectl apply -f $C/"
run 'sleep 45; kubectl get pods'
run 'kubectl logs catalog-import --previous'
run 'kubectl describe pod catalog-import | sed -n "/State:/,/Restart Count:/p"'
run "kubectl delete -f $C/"

section "challenge fixes (verification only, not published)"
mkdir -p /tmp/fixed
sed -e 's#nginx:1.30-alpine#nginxinc/nginx-unprivileged:1.30-alpine#' -e 's/containerPort: 80$/containerPort: 8080/' $C/shop-web.yaml > /tmp/fixed/shop-web.yaml
cat >> /tmp/fixed/shop-web.yaml <<'YAML'
      volumeMounts:
        - name: tmp
          mountPath: /tmp
  volumes:
    - name: tmp
      emptyDir: {}
YAML
sed 's/memory: 32Mi/memory: 128Mi/' $C/catalog-import.yaml > /tmp/fixed/catalog-import.yaml
sed -e '/nodeSelector:/d' -e '/disktype: ssd/d' $C/nightly-report.yaml > /tmp/fixed/nightly-report.yaml
run 'kubectl apply -f /tmp/fixed/'
run 'sleep 60; kubectl get pods'
run 'kubectl exec shop-web -- id'
run 'kubectl logs catalog-import'
run 'kubectl delete -f /tmp/fixed/'

section "minikube and kind contexts (00 exercise 4)"
run 'curl -sSfLo /tmp/minikube https://github.com/kubernetes/minikube/releases/download/v1.39.0/minikube-linux-amd64 && sudo install -m 0755 /tmp/minikube /usr/local/bin/minikube'
run 'minikube start --driver=docker --kubernetes-version=v1.37.0 > /dev/null 2>&1; echo started'
run 'kubectl config current-context'
run 'kubectl config use-context kind-lele'
run 'kubectl get nodes'
run 'minikube delete'
run 'kind delete cluster --name lele'
