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
G=05-packaging-and-delivery/02-intermediate/guided-project
C=$G/charts/lele-shop-catalog
N=03-networking/02-intermediate/examples/gateway
pf() { kubectl port-forward "$@" > /dev/null 2>&1 & sleep 3; }
stoppf() { kill %1 2>/dev/null; wait 2>/dev/null; }

section "challenge baseline multi-node"
kind create cluster --config kind/multi-node.yaml > /dev/null 2>&1
kubectl wait --for=condition=Ready nodes --all --timeout=180s > /dev/null
run 'kubectl get nodes'
run "helm install shop $C --wait --timeout 5m > /dev/null; kubectl get pods -l app.kubernetes.io/instance=shop -o wide"
run 'kubectl apply -f 05-packaging-and-delivery/02-intermediate/challenges/survive-a-node-failure/traffic.yaml'
run 'kubectl wait --for=condition=Ready pod/traffic --timeout=120s; sleep 5; kubectl get pod traffic -o wide; kubectl logs traffic --tail=2'
DB_NODE=$(kubectl get pod shop-catalog-db-0 -o jsonpath='{.spec.nodeName}')
TARGET=$(kubectl get pods -l app.kubernetes.io/name=catalog -o jsonpath='{range .items[*]}{.spec.nodeName}{"\n"}{end}' | grep -vx "$DB_NODE" | grep -v control-plane | head -1)
[ -z "$TARGET" ] && TARGET=$(kubectl get nodes -o name | grep worker | sed 's#node/##' | grep -vx "$DB_NODE" | head -1)
echo "DB node: $DB_NODE, drained node: $TARGET"
run "kubectl drain $TARGET --ignore-daemonsets --delete-emptydir-data --timeout=120s"
run 'sleep 20; kubectl get nodes; kubectl get pods -l app.kubernetes.io/instance=shop -o wide'
run 'kubectl logs traffic | grep -c FAIL'
run 'kubectl logs traffic --tail=1'
run "kubectl uncordon $TARGET"
run 'kind delete cluster --name lele-multi'
