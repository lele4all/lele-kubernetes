#!/usr/bin/env bash
# TEMPORARY: runs every command of 05-packaging-and-delivery levels 00-02 and prints a transcript. Removed before merge.
set -u
run() { echo; echo "\$ $*"; bash -c "$*" 2>&1; echo "[exit $?]"; }
section() { echo; echo "################ $* ################"; }
cd "$GITHUB_WORKSPACE" || exit 1
curl -sSfLo /tmp/kind "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64"
curl -sSfLo /tmp/kubectl "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl"
curl -sSfLO --output-dir /tmp "https://github.com/yannh/kubeconform/releases/download/v0.8.0/kubeconform-linux-amd64.tar.gz"
tar -xzf /tmp/kubeconform-linux-amd64.tar.gz -C /tmp kubeconform
sudo install -m 0755 /tmp/kind /usr/local/bin/kind; sudo install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
sudo install -m 0755 /tmp/kubeconform /usr/local/bin/kubeconform
sudo rm -f /usr/local/bin/helm
kind create cluster --config kind/single-node.yaml > /dev/null 2>&1
kubectl wait --for=condition=Ready nodes --all --timeout=120s > /dev/null
T=05-packaging-and-delivery
B=$T/01-beginner/examples
I=$T/02-intermediate/examples
C1=$B/charts/shop-web
C2=$I/charts/shop-web
K=$I/kustomize
pf() { kubectl port-forward "service/$1" 8080:80 > /dev/null 2>&1 & sleep 3; }
stoppf() { kill %1 2>/dev/null; wait 2>/dev/null; }

curl -fsSL https://get.helm.sh/helm-v4.3.3-linux-amd64.tar.gz | tar -xz -C /tmp; sudo install -m 0755 /tmp/linux-amd64/helm /usr/local/bin/helm

section "01 ex4 rerun"
run "helm install lele $C1 -f $B/values-prod.yaml --wait --timeout 2m > /dev/null; helm get values lele"
run "kubectl get deployment lele-shop-web"
run "helm upgrade lele $C1 --set message='Summer sale!' --wait --timeout 2m > /dev/null; helm get values lele"
run 'kubectl get deployment lele-shop-web'
run "helm upgrade lele $C1 --reuse-values --set message='Summer sale, all week!'"
run "helm rollback lele 1 --wait --timeout 2m"
run "helm upgrade lele $C1 --reuse-values --set message='Summer sale - all week!' --wait --timeout 2m > /dev/null; helm get values lele"
run 'kubectl get deployment lele-shop-web'
run 'helm history lele'
run 'helm uninstall lele'
run 'kind delete cluster --name lele'
