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

section "00 check"
run 'kubectl config current-context'
run 'kubectl get nodes'
run "kubectl apply -f $P1"
run 'kubectl wait --for=condition=Ready pod/web --timeout=120s'
run "kubectl delete -f $P1"

section "01-1 replicaset"
R=$B/01-beginner/examples/replicaset-web.yaml
run "kubectl apply -f $R"
run 'kubectl get replicaset web'
run 'kubectl wait --for=condition=Ready pod -l app=web --timeout=120s'
run 'kubectl get replicaset web'
run 'kubectl get pods -l app=web'
P=$(podname app=web)
run "kubectl get pod $P -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{\"\\n\"}'"
run "kubectl delete pod $P"
run 'kubectl get pods -l app=web'
P=$(podname app=web)
run "kubectl label pod $P app=debug --overwrite"
run 'sleep 2; kubectl get pods -L app'
run "kubectl get pod $P -o jsonpath='{.metadata.ownerReferences}{\"\\n\"}'"
run "kubectl delete pod $P"
run "kubectl delete -f $R"
run 'sleep 3; kubectl get pods -l app=web'

section "01-2 deployment"
D=$B/01-beginner/examples/deployment-web.yaml
run 'kubectl create deployment web --image=nginxinc/nginx-unprivileged:1.30-alpine --replicas=3 --dry-run=client -o yaml'
run "kubectl apply -f $D"
run 'kubectl rollout status deployment/web'
run 'kubectl get deployment web'
run 'kubectl get replicaset -l app=web'
run 'kubectl get pods -l app=web --show-labels'
P=$(podname app=web)
RS=$(kubectl get rs -l app=web -o jsonpath='{.items[0].metadata.name}')
run "kubectl get pod $P -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{\"\\n\"}'"
run "kubectl get replicaset $RS -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{\"\\n\"}'"
run 'kubectl describe deployment web'
run "kubectl delete pod $P"
run 'kubectl get pods -l app=web'

section "01-3 scaling"
run 'kubectl scale deployment web --replicas=5'
run 'kubectl get pods -l app=web'
run 'kubectl rollout status deployment/web'
run 'kubectl get deployment web'
run 'kubectl scale deployment web --replicas=0'
run 'sleep 3; kubectl get pods -l app=web'
run 'kubectl get deployment,replicaset -l app=web'
run "kubectl apply -f $D"
run 'kubectl rollout status deployment/web'
run 'kubectl get deployment web'
cp $D /tmp/d.yaml
sed -i 's/replicas: 3/replicas: 2/' $D
run "kubectl diff -f $D | grep -E '^[-+] '"
run "kubectl apply -f $D"
run 'sleep 3; kubectl get pods -l app=web'
cp /tmp/d.yaml $D
run 'kubectl describe deployment web | sed -n "/^Events:/,\$p"'
run "kubectl delete -f $D"
run 'sleep 3; kubectl get deployment,replicaset,pods -l app=web'

section "01 exercises"
run "kubectl apply -f $R"
run 'kubectl wait --for=condition=Ready pod -l app=web --timeout=120s'
run 'kubectl delete pods -l app=web'
run 'kubectl get pods -l app=web'
run 'kubectl scale replicaset web --replicas=1'
run 'sleep 3; kubectl get pods -l app=web'
run "kubectl delete -f $R"
run 'kubectl create deployment hello --image=alpine:3.25 --replicas=2 -- sleep 3600'
run 'kubectl rollout status deployment/hello'
run 'kubectl get deployment,replicaset,pods -l app=hello'
run 'kubectl delete deployment hello'
run 'sleep 5; kubectl get replicaset,pods -l app=hello'
run "kubectl apply -f $D"
run 'kubectl scale deployment web --replicas=6'
run 'kubectl rollout status deployment/web'
run 'kubectl get pods -l app=web -o wide'
run "kubectl apply -f $D"
run 'sleep 3; kubectl get deployment web'
run "kubectl delete -f $D"

section "02-1 rollouts"
S=$B/02-intermediate/examples/rollouts/shop-web.yaml
run "kubectl apply -f $S"
run 'kubectl rollout status deployment/shop-web'
run 'kubectl get replicaset -l app=shop-web'
(kubectl get pods -l app=shop-web -w --output-watch-events --request-timeout=45s > /tmp/w.log 2>&1 &)
run 'kubectl set image deployment/shop-web nginx=nginxinc/nginx-unprivileged:1.31-alpine'
run 'kubectl rollout status deployment/shop-web'
run 'kubectl get replicaset -l app=shop-web'
run "kubectl annotate deployment/shop-web kubernetes.io/change-cause='Upgrade nginx to 1.31'"
run 'kubectl rollout history deployment/shop-web'
run 'kubectl rollout history deployment/shop-web --revision=2'
run 'kubectl describe deployment shop-web | sed -n "/^Events:/,\$p"'
run 'kubectl set image deployment/shop-web nginx=nginxinc/nginx-unprivileged:1.31-alpnie'
run 'kubectl rollout status deployment/shop-web --timeout=60s'
run 'kubectl get pods -l app=shop-web'
run 'kubectl get deployment shop-web'
run 'kubectl rollout undo deployment/shop-web'
run 'kubectl rollout status deployment/shop-web'
run 'kubectl rollout history deployment/shop-web'
run "kubectl get deployment shop-web -o jsonpath='{.spec.template.spec.containers[0].image}{\"\\n\"}'"
run 'kubectl rollout undo deployment/shop-web --to-revision=1'
run 'kubectl rollout status deployment/shop-web'
run "kubectl get deployment shop-web -o jsonpath='{.spec.template.spec.containers[0].image}{\"\\n\"}'"
run 'kubectl rollout restart deployment/shop-web'
run 'kubectl rollout status deployment/shop-web'
run 'kubectl rollout history deployment/shop-web'
run "kubectl diff -f $S | grep -E '^[-+] '"
run 'cat /tmp/w.log | head -n 40'
run "kubectl delete -f $S"

section "02-2 probes"
C=$B/02-intermediate/examples/probes/catalog-web.yaml
run "kubectl apply -f $C"
run 'kubectl get pods -l app=catalog-web'
run 'kubectl rollout status deployment/catalog-web'
run 'kubectl get pods -l app=catalog-web'
P=$(podname app=catalog-web)
run "kubectl describe pod $P | grep -E 'Liveness|Readiness|Startup'"
run "kubectl exec $P -- rm /tmp/ready"
run 'sleep 8; kubectl get pods -l app=catalog-web'
run "kubectl describe pod $P | sed -n '/^Events:/,\$p' | tail -n 3"
run 'kubectl get deployment catalog-web'
run "kubectl exec $P -- touch /tmp/ready"
run 'sleep 8; kubectl get pods -l app=catalog-web'
X=$B/02-intermediate/examples/probes/broken-liveness.yaml
run "kubectl apply -f $X"
run 'sleep 50; kubectl get pods -l app=broken-liveness'
P=$(podname app=broken-liveness)
run "kubectl describe pod $P | sed -n '/^Events:/,\$p'"
run "kubectl logs $P | tail -n 3"
run "kubectl delete -f $C -f $X"

section "02-3 resources"
Q=$B/02-intermediate/examples/resources/qos-classes.yaml
run "kubectl apply -f $Q"
run 'kubectl wait --for=condition=Ready pod -l app=qos-demo --timeout=120s'
run 'kubectl get pods -l app=qos-demo -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass,CPU_REQUEST:.spec.containers[0].resources.requests.cpu,MEMORY_LIMIT:.spec.containers[0].resources.limits.memory'
run 'kubectl describe node lele-control-plane | sed -n "/^Allocated resources:/,/^Events:/p"'
run 'kubectl describe node lele-control-plane | sed -n "/^Non-terminated Pods:/,/^Allocated resources:/p" | grep -E "Namespace|default"'
run 'kubectl top pods'
M=$B/02-intermediate/examples/resources/memory-hog.yaml
run "kubectl apply -f $M"
run "kubectl wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CrashLoopBackOff pod/memory-hog --timeout=120s"
run 'kubectl get pod memory-hog'
run 'kubectl describe pod memory-hog | sed -n "/State:/,/Restart Count:/p"'
run "kubectl delete -f $Q -f $M"

section "02-4 jobs"
J=$B/02-intermediate/examples/jobs
run "kubectl apply -f $J/catalog-export.yaml"
run 'sleep 2; kubectl get pods -l job-name=catalog-export'
run 'kubectl wait --for=condition=Complete job/catalog-export --timeout=120s'
run 'kubectl get job catalog-export'
run 'kubectl get pods -l job-name=catalog-export'
run 'kubectl logs job/catalog-export'
run 'kubectl logs -l job-name=catalog-export --prefix'
run "kubectl apply -f $J/failing-job.yaml"
run 'kubectl wait --for=condition=Failed job/failing-import --timeout=180s'
run 'kubectl get job failing-import'
run 'kubectl get pods -l job-name=failing-import'
run 'kubectl describe job failing-import | sed -n "/^Events:/,\$p"'
run "kubectl apply -f $J/nightly-report.yaml"
run 'kubectl get cronjob nightly-report'
run 'kubectl create job report-now --from=cronjob/nightly-report'
run 'kubectl wait --for=condition=Complete job/report-now --timeout=120s'
run 'kubectl logs job/report-now'
run 'sleep 75; kubectl get cronjob nightly-report'
run 'kubectl get jobs'
run "kubectl patch cronjob nightly-report -p '{\"spec\":{\"suspend\":true}}'"
run 'kubectl get cronjob nightly-report'
run "kubectl delete -f $J/"
run 'kubectl delete job report-now'
run 'kubectl get jobs,pods'

section "02-5 daemonset"
DS=$B/02-intermediate/examples/daemonsets/node-agent.yaml
run "kubectl apply -f $DS"
run 'kubectl rollout status daemonset/node-agent'
run 'kubectl get daemonset node-agent'
run 'kubectl get pods -l app=node-agent -o wide'
run 'kubectl logs daemonset/node-agent'
run 'kubectl get daemonsets -n kube-system'
run "kubectl delete -f $DS"
run 'kind create cluster --config kind/multi-node.yaml'
run 'kubectl wait --for=condition=Ready nodes --all --timeout=180s --context kind-lele-multi'
run 'kubectl get nodes --context kind-lele-multi'
run "kubectl apply -f $DS --context kind-lele-multi"
run 'kubectl rollout status daemonset/node-agent --context kind-lele-multi'
run 'kubectl get pods -l app=node-agent -o wide --context kind-lele-multi'
run "kubectl get nodes -o custom-columns=NAME:.metadata.name,TAINTS:.spec.taints[*].key --context kind-lele-multi"
sed '/^    spec:$/a\      tolerations:\n        - key: node-role.kubernetes.io/control-plane\n          operator: Exists\n          effect: NoSchedule' $DS > /tmp/ds-tol.yaml
run 'grep -A4 tolerations /tmp/ds-tol.yaml'
run 'kubectl apply -f /tmp/ds-tol.yaml --context kind-lele-multi'
run 'kubectl rollout status daemonset/node-agent --context kind-lele-multi'
run 'kubectl get pods -l app=node-agent -o wide --context kind-lele-multi'
run 'kind delete cluster --name lele-multi'
run 'kubectl config current-context'

section "02 exercises"
run "kubectl apply -f $S"
run 'kubectl rollout status deployment/shop-web'
cp $S /tmp/s.yaml
sed -i 's#nginx-unprivileged:1.30-alpine#nginx-unprivileged:1.31-alpine#' $S
sed -i 's#^  labels:\n    app: shop-web#&#' $S
python3 - "$S" <<'PY'
import sys
p=sys.argv[1]; s=open(p).read()
s=s.replace("metadata:\n  name: shop-web\n","metadata:\n  name: shop-web\n  annotations:\n    kubernetes.io/change-cause: Upgrade nginx to 1.31\n",1)
open(p,'w').write(s)
PY
run "kubectl apply -f $S"
run 'kubectl rollout status deployment/shop-web'
run 'kubectl rollout history deployment/shop-web'
cp /tmp/s.yaml $S
run "kubectl delete -f $S"
run "kubectl apply -f $C"
run 'kubectl rollout status deployment/catalog-web'
run 'kubectl scale deployment catalog-web --replicas=3'
run 'kubectl rollout status deployment/catalog-web'
run "for p in \$(kubectl get pods -l app=catalog-web -o name); do kubectl exec \$p -- rm /tmp/ready; done"
run 'sleep 8; kubectl get pods -l app=catalog-web; kubectl get deployment catalog-web'
run "kubectl delete -f $C"
cat > /tmp/export-5.yaml <<'YAML'
YAML
sed -e 's/completions: 3 /completions: 5 /' -e 's/parallelism: 2 /parallelism: 5 /' -e 's/name: catalog-export/name: catalog-export-fast/' $J/catalog-export.yaml > /tmp/export-5.yaml
run 'grep -E "name:|completions|parallelism" /tmp/export-5.yaml | head -n 4'
run 'kubectl apply -f /tmp/export-5.yaml'
run 'kubectl wait --for=condition=Complete job/catalog-export-fast --timeout=120s'
run 'kubectl get job catalog-export-fast'
run 'kubectl delete -f /tmp/export-5.yaml'

section "challenge broken"
Z=$B/02-intermediate/challenges/zero-downtime
run "kubectl apply -f $Z/"
run 'kubectl rollout status deployment/shop-web --timeout=120s'
run 'kubectl wait --for=condition=Ready pod/traffic --timeout=120s'
run 'sleep 5; kubectl logs traffic | tail -n 3'
B0=$(kubectl logs traffic | grep -c FAIL)
run 'kubectl set image deployment/shop-web nginx=nginxinc/nginx-unprivileged:1.31-alpine'
run 'kubectl rollout status deployment/shop-web --timeout=120s'
run 'sleep 5; kubectl get pods'
B1=$(kubectl logs traffic | grep -c FAIL)
echo "FAIL during broken rollout: $((B1-B0))"
run 'kubectl logs traffic | grep FAIL | head -n 3'
run "kubectl delete -f $Z/"

section "challenge fixed (verification only)"
python3 - "$Z/shop-web.yaml" <<'PY'
import sys
s=open(sys.argv[1]).read()
s=s.replace("""  strategy:
    type: Recreate
""","""  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
""")
s=s.replace("""          resources:""","""          readinessProbe:
            httpGet:
              path: /
              port: 8080
            periodSeconds: 2
          lifecycle:
            preStop:
              exec:
                command: ["sleep", "5"]
          resources:""",1)
open('/tmp/fixed-shop-web.yaml','w').write(s)
PY
run 'kubectl apply -f /tmp/fixed-shop-web.yaml'
run "kubectl apply -f $Z/traffic.yaml"
run 'kubectl rollout status deployment/shop-web --timeout=120s'
run 'kubectl wait --for=condition=Ready pod/traffic --timeout=120s'
run 'sleep 5'
F0=$(kubectl logs traffic | grep -c FAIL)
run 'kubectl set image deployment/shop-web nginx=nginxinc/nginx-unprivileged:1.31-alpine'
run 'kubectl rollout status deployment/shop-web --timeout=180s'
run 'sleep 5'
F1=$(kubectl logs traffic | grep -c FAIL)
echo "FAIL during fixed rollout: $((F1-F0)); OK lines: $(kubectl logs traffic | grep -c OK)"
run 'kubectl delete -f /tmp/fixed-shop-web.yaml'
run "kubectl delete -f $Z/traffic.yaml"
run 'kind delete cluster --name lele'
