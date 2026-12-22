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

section "00 install helm"
pushd /tmp > /dev/null
run 'which helm'
run 'curl -fsSLO https://get.helm.sh/helm-v4.3.3-linux-amd64.tar.gz'
run 'curl -fsSLO https://get.helm.sh/helm-v4.3.3-linux-amd64.tar.gz.sha256sum'
run 'cat helm-v4.3.3-linux-amd64.tar.gz.sha256sum'
run 'sha256sum --check helm-v4.3.3-linux-amd64.tar.gz.sha256sum'
run 'tar -xzf helm-v4.3.3-linux-amd64.tar.gz'
run 'sudo install -m 0755 linux-amd64/helm /usr/local/bin/helm'
run 'rm -rf linux-amd64 helm-v4.3.3-linux-amd64.tar.gz helm-v4.3.3-linux-amd64.tar.gz.sha256sum'
popd > /dev/null
run 'helm version'
run 'helm version --short'

section "00 check"
run 'kubectl config current-context'
run 'kubectl get nodes'
run 'helm list --all-namespaces'
run 'helm env | grep -E "HELM_(CACHE|CONFIG|DATA)_HOME|HELM_DRIVER"'

section "01-1 plain yaml"
run "diff $B/plain/shop-web-dev.yaml $B/plain/shop-web-prod.yaml"
run "kubectl apply -f $B/plain/shop-web-dev.yaml"
run 'kubectl rollout status deployment/shop-web --timeout=120s'
run 'kubectl get deployments,services,configmaps -l app.kubernetes.io/name=shop-web'
run "kubectl apply -f $B/plain/shop-web-prod.yaml"
run 'kubectl rollout status deployment/shop-web --timeout=120s'
run 'kubectl get deployment shop-web'
run "kubectl delete -f $B/plain/shop-web-prod.yaml"

section "01-2 first chart"
pushd /tmp > /dev/null
run 'helm create demo'
run 'find demo -type f | sort'
run 'rm -rf demo'
popd > /dev/null
run "find $C1 -type f | sort"
run "cat $C1/Chart.yaml"
run "helm lint $C1"
run "helm template lele $C1 --show-only templates/service.yaml"
run "helm install lele $C1"
run 'kubectl rollout status deployment/lele-shop-web --timeout=120s'
run 'helm list'
run 'kubectl get deployments,services,configmaps -l app.kubernetes.io/instance=lele'
pf lele-shop-web
run 'curl -s http://localhost:8080'
stoppf
run 'helm status lele'

section "01-3 values"
run "helm show values $C1"
run "helm template lele $C1 --set message='Hello from --set' --show-only templates/configmap.yaml"
run "helm template lele $C1 -f $B/values-prod.yaml --show-only templates/deployment.yaml | grep -E 'replicas:|cpu:|memory:'"
run "helm template lele $C1 -f $B/values-prod.yaml --set replicaCount=5 --show-only templates/deployment.yaml | grep 'replicas:'"
run 'helm get values lele'
run 'helm get values lele --all'
run "helm template lele $C1 --set replicaCount=0 --show-only templates/deployment.yaml | grep 'replicas:'"

section "01-4 upgrade rollback"
run "helm upgrade lele $C1 -f $B/values-prod.yaml --wait --timeout 2m"
run 'kubectl get pods -l app.kubernetes.io/instance=lele'
pf lele-shop-web
run 'curl -s http://localhost:8080'
stoppf
run 'helm history lele'
run 'helm get values lele'
run "helm upgrade lele $C1 -f $B/values-prod.yaml --set image.tag=1.30-does-not-exist --wait --timeout 60s"
run 'kubectl get pods -l app.kubernetes.io/instance=lele'
run 'helm history lele'
run 'helm rollback lele 2 --wait --timeout 2m'
run 'helm history lele'
run 'kubectl get pods -l app.kubernetes.io/instance=lele'
run "helm upgrade lele $C1 -f $B/values-prod.yaml --set image.tag=1.30-does-not-exist --rollback-on-failure --timeout 60s"
run 'helm history lele'
run 'kubectl get pods -l app.kubernetes.io/instance=lele'

section "01 ex4 set resets values"
run "helm upgrade lele $C1 --set message='Summer sale!' --wait --timeout 2m"
run 'helm get values lele'
run 'kubectl get deployment lele-shop-web'
run "helm upgrade lele $C1 --reuse-values --set message='Summer sale, all week!' --wait --timeout 2m"
run 'helm get values lele'
run "helm upgrade lele $C1 -f $B/values-prod.yaml --set message='Summer sale!' --wait --timeout 2m"
run 'helm get values lele'
run 'kubectl get deployment lele-shop-web'
run 'helm uninstall lele'
run 'kubectl get all,configmaps -l app.kubernetes.io/instance=lele'

section "01 ex2 two releases"
run "helm install blue $C1"
run "helm install green $C1 --set message='Green is here'"
run 'helm list'
run 'kubectl get deployments,services -l app.kubernetes.io/name=shop-web'
run "helm install blue $C1"
run 'helm uninstall blue green'

section "02-1 kustomize"
run "find $K -type f | sort"
run "kubectl kustomize $K/overlays/dev"
run "kubectl kustomize $K/overlays/prod | grep -E '^  name:|replicas:|cpu:|memory:'"
run "kubectl apply -k $K/overlays/dev"
run "kubectl apply -k $K/overlays/prod"
run 'kubectl rollout status deployment/dev-shop-web --timeout=120s'
run 'kubectl rollout status deployment/prod-shop-web --timeout=120s'
run 'kubectl get deployments,services,configmaps -l app.kubernetes.io/name=shop-web'
pf prod-shop-web
run 'curl -s http://localhost:8080'
stoppf
pf dev-shop-web
run 'curl -s http://localhost:8080'
stoppf
cp -r $K /tmp/kz
run "sed -i 's/Served by Kustomize./Now with gift cards./' /tmp/kz/base/index.html"
run 'kubectl diff -k /tmp/kz/overlays/prod'
run 'kubectl apply -k /tmp/kz/overlays/prod'
run 'kubectl rollout status deployment/prod-shop-web --timeout=120s'
run 'kubectl get configmaps -l environment=prod'
run "kubectl delete -k $K/overlays/dev"
run 'kubectl delete -k /tmp/kz/overlays/prod'
run 'kubectl get configmaps -l app.kubernetes.io/name=shop-web'
run 'kubectl delete configmaps -l app.kubernetes.io/name=shop-web'

section "02 ex1 staging overlay"
mkdir -p /tmp/kz2/overlays/staging; cp -r $K/base /tmp/kz2/base
cat > /tmp/kz2/overlays/staging/kustomization.yaml <<'EOF'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base
namePrefix: staging-
labels:
  - pairs:
      environment: staging
    includeSelectors: true
    includeTemplates: true
replicas:
  - name: shop-web
    count: 2
EOF
run 'cat /tmp/kz2/overlays/staging/kustomization.yaml'
run "kubectl kustomize /tmp/kz2/overlays/staging | grep -E '^  name:|replicas:|environment:'"
run 'kubectl apply -k /tmp/kz2/overlays/staging --dry-run=server'

section "02-2 lint and test"
run "find $C2 -type f | sort"
run "helm lint --strict $C2"
run "helm lint --strict $C2 --set replicaCount=0 --set image.tag=latest"
run "helm template lele $C2 --set replicas=3"
run "helm template lele $C2 | kubeconform -strict -summary -kubernetes-version 1.37.0"
run "helm install lele $C2 --wait --timeout 2m"
run 'helm test lele --logs'
run 'kubectl get pods -l app.kubernetes.io/instance=lele'
run 'kubectl scale deployment lele-shop-web --replicas=0'
run 'helm test lele --logs'
run 'kubectl scale deployment lele-shop-web --replicas=1'
run 'kubectl rollout status deployment/lele-shop-web --timeout=120s'
run 'helm test lele'

section "02 ex2 schema"
run "helm template lele $C2 --set message="
run "helm template lele $C2 --set service.port=http"

section "02-3 helm vs kustomize"
run 'kubectl get secrets -l owner=helm'
run 'kubectl get secret sh.helm.release.v1.lele.v1 -o jsonpath="{.metadata.labels}"; echo'
run "kubectl apply -k $K/overlays/dev"
run 'kubectl get deployment dev-shop-web -o jsonpath="{.metadata.annotations}" | head -c 200; echo'
run "kubectl delete -k $K/overlays/dev"
run 'helm uninstall lele'
run 'kubectl get secrets -l owner=helm'
run 'kind delete cluster --name lele'
