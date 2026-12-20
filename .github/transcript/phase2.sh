#!/usr/bin/env bash
# TEMPORARY: runs every command of 02-workloads levels 00-02 and prints a transcript. Removed before merge.
set -u
run() { echo; echo "\$ $*"; bash -c "$*" 2>&1; echo "[exit $?]"; }
section() { echo; echo "################ $* ################"; }
cd "$GITHUB_WORKSPACE" || exit 1
curl -sSfLo /tmp/kind "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64"
curl -sSfLo /tmp/kubectl "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl"
sudo install -m 0755 /tmp/kind /usr/local/bin/kind; sudo install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
B=02-workloads
P1=01-cluster-basics/01-beginner/examples/pod-web.yaml
kind create cluster --config kind/single-node.yaml > /dev/null 2>&1
kubectl wait --for=condition=Ready nodes --all --timeout=120s > /dev/null
podname() { kubectl get pods -l "$1" -o jsonpath='{.items[0].metadata.name}'; }

I=$B/02-intermediate/examples
S=$I/rollouts/shop-web.yaml; C=$I/probes/catalog-web.yaml; J=$I/jobs; DS=$I/daemonsets/node-agent.yaml
M=$I/resources/memory-hog.yaml


section "02 ex3 resources"
sed 's/memory: 32Mi/memory: 64Mi/' $M > /tmp/memory-ok.yaml
run 'kubectl apply -f /tmp/memory-ok.yaml'
run 'kubectl wait --for=condition=Ready pod/memory-hog --timeout=120s'
run 'time (until kubectl logs memory-hog | grep -q Loaded; do sleep 2; done)'
run 'kubectl logs memory-hog'
run "kubectl get pod memory-hog -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass,RESTARTS:.status.containerStatuses[0].restartCount"
run 'kubectl delete -f /tmp/memory-ok.yaml'
sed -e 's/memory: 32Mi/memory: 64Mi/' -e 's/cpu: 50m/cpu: 500m/' $M > /tmp/memory-fast.yaml
run 'kubectl apply -f /tmp/memory-fast.yaml'
run 'kubectl wait --for=condition=Ready pod/memory-hog --timeout=120s'
run 'time (until kubectl logs memory-hog | grep -q Loaded; do sleep 1; done)'
run 'kubectl delete -f /tmp/memory-fast.yaml'
run 'kind delete cluster --name lele'
