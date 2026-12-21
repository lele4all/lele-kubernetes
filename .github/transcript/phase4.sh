#!/usr/bin/env bash
# TEMPORARY: runs every command of 04-configuration-and-storage levels 00-02 and prints a transcript. Removed before merge.
set -u
run() { echo; echo "\$ $*"; bash -c "$*" 2>&1; echo "[exit $?]"; }
section() { echo; echo "################ $* ################"; }
cd "$GITHUB_WORKSPACE" || exit 1
curl -sSfLo /tmp/kind "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64"
curl -sSfLo /tmp/kubectl "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl"
sudo install -m 0755 /tmp/kind /usr/local/bin/kind; sudo install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
kind create cluster --config kind/single-node.yaml > /dev/null 2>&1
kubectl wait --for=condition=Ready nodes --all --timeout=120s > /dev/null
T=04-configuration-and-storage
B=$T/01-beginner/examples
I=$T/02-intermediate/examples


section "02-1 emptydir rerun"
run "kubectl apply -f $I/volumes/notes-emptydir.yaml"
run 'kubectl wait --for=condition=Ready pod/notes-temp --timeout=120s'
run 'sleep 2; kubectl logs notes-temp'
run "kubectl delete -f $I/volumes/notes-emptydir.yaml"
run "kubectl apply -f $I/volumes/notes-emptydir.yaml"
run 'kubectl wait --for=condition=Ready pod/notes-temp --timeout=120s'
run 'sleep 2; kubectl logs notes-temp'
run "kubectl delete -f $I/volumes/notes-emptydir.yaml"

section "02 ex1 rerun"
run "kubectl apply -f $I/volumes/notes-pvc.yaml -f $I/volumes/notes-pod.yaml"
run 'kubectl wait --for=condition=Ready pod/notes --timeout=120s'
sed 's/name: notes$/name: notes-2/' $I/volumes/notes-pod.yaml > /tmp/notes-2.yaml
run 'kubectl apply -f /tmp/notes-2.yaml'
run 'kubectl wait --for=condition=Ready pod/notes-2 --timeout=120s'
run 'sleep 2; kubectl logs notes-2'
run 'kubectl get pods -l app=notes -o wide'
run 'kind delete cluster --name lele'
