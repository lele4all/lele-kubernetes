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

section "00 check"
run 'kubectl config current-context'
run 'kubectl get nodes'
run 'kubectl get storageclass'

section "01-1 configmaps"
run "kubectl apply -f $B/shop-settings.yaml"
run 'kubectl get configmap shop-settings'
run 'kubectl describe configmap shop-settings'
run "kubectl apply -f $B/settings-demo.yaml"
run 'kubectl wait --for=condition=Ready pod/settings-demo --timeout=120s'
run 'kubectl logs settings-demo'
run 'kubectl exec settings-demo -- ls -la /etc/shop'
run "kubectl patch configmap shop-settings --type merge -p '{\"data\":{\"SHOP_CURRENCY\":\"BRL\",\"banner.txt\":\"Black Friday at the LeLe Shop!\\n\"}}'"
run 'time (until kubectl exec settings-demo -- cat /etc/shop/banner.txt | grep -q Black; do sleep 5; done)'
run 'sleep 10; kubectl logs settings-demo --tail=1'
run "kubectl delete pod settings-demo"
run "kubectl apply -f $B/settings-demo.yaml"
run 'kubectl wait --for=condition=Ready pod/settings-demo --timeout=120s'
run 'sleep 2; kubectl logs settings-demo'
run 'kubectl create configmap feature-flags --from-literal=NEW_SEARCH=true --from-literal=DARK_MODE=false --dry-run=client -o yaml'
run "kubectl delete -f $B/settings-demo.yaml -f $B/shop-settings.yaml"

section "01-2 secrets"
run "kubectl apply -f $B/shop-db-secret.yaml"
run 'kubectl get secret shop-db'
run 'kubectl describe secret shop-db'
run "kubectl get secret shop-db -o jsonpath='{.data.DB_PASSWORD}'; echo"
run "kubectl get secret shop-db -o jsonpath='{.data.DB_PASSWORD}' | base64 -d; echo"
run 'kubectl create secret generic payment-api --from-literal=API_KEY=not-a-real-key --dry-run=client -o yaml'
run "kubectl apply -f $B/secret-demo.yaml"
run 'kubectl wait --for=condition=Ready pod/secret-demo --timeout=120s'
run 'kubectl exec secret-demo -- sh -c "env | grep DB_"'
run 'kubectl exec secret-demo -- ls -l /etc/shop-db/'
run 'kubectl exec secret-demo -- ls -lL /etc/shop-db/'
run 'kubectl exec secret-demo -- cat /etc/shop-db/DB_PASSWORD; echo'
run 'kubectl exec secret-demo -- id'
run 'kubectl exec secret-demo -- sh -c "echo hacked > /etc/shop-db/DB_PASSWORD"'
run "kubectl delete -f $B/secret-demo.yaml -f $B/shop-db-secret.yaml"

section "01 exercises"
kubectl apply -f $B/shop-settings.yaml > /dev/null
cat > /tmp/envfrom-demo.yaml <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: envfrom-demo
spec:
  restartPolicy: Never
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
    runAsGroup: 10001
    seccompProfile:
      type: RuntimeDefault
  containers:
    - name: app
      image: alpine:3.25
      command: ["sh", "-c", "env | sort | grep -iE 'shop|page|banner'"]
      envFrom:
        - configMapRef:
            name: shop-settings
          prefix: CONFIG_
      resources:
        requests:
          cpu: 10m
          memory: 16Mi
        limits:
          cpu: 100m
          memory: 32Mi
      securityContext:
        allowPrivilegeEscalation: false
        readOnlyRootFilesystem: true
        capabilities:
          drop: ["ALL"]
YAML
run 'kubectl apply -f /tmp/envfrom-demo.yaml'
run "kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/envfrom-demo --timeout=120s"
run 'kubectl logs envfrom-demo'
run 'kubectl get events --field-selector involvedObject.name=envfrom-demo --sort-by=.lastTimestamp | tail -n 3'
run 'kubectl delete -f /tmp/envfrom-demo.yaml'
run "kubectl delete -f $B/shop-settings.yaml"
run "kubectl apply -f $B/secret-demo.yaml"
run "sleep 10; kubectl get pod secret-demo"
run 'kubectl describe pod secret-demo | grep -A2 -E "^Events|Warning" | tail -n 4'
run "kubectl apply -f $B/shop-db-secret.yaml"
run 'kubectl wait --for=condition=Ready pod/secret-demo --timeout=120s'
run 'kubectl get pod secret-demo'
run "kubectl delete -f $B/secret-demo.yaml -f $B/shop-db-secret.yaml"

section "02-1 volumes"
run "kubectl apply -f $I/volumes/notes-emptydir.yaml"
run 'kubectl wait --for=condition=Ready pod/notes-temp --timeout=120s'
run 'kubectl logs notes-temp'
run "kubectl delete -f $I/volumes/notes-emptydir.yaml"
run "sleep 2; kubectl apply -f $I/volumes/notes-emptydir.yaml"
run 'kubectl wait --for=condition=Ready pod/notes-temp --timeout=120s'
run 'kubectl logs notes-temp'
run "kubectl delete -f $I/volumes/notes-emptydir.yaml"
run "kubectl apply -f $I/volumes/notes-pvc.yaml"
run 'kubectl get pvc notes-data'
run 'kubectl describe pvc notes-data | tail -n 3'
run "kubectl apply -f $I/volumes/notes-pod.yaml"
run 'kubectl wait --for=condition=Ready pod/notes --timeout=120s'
run 'kubectl get pvc notes-data'
run 'kubectl get pv'
run 'kubectl logs notes'
run "kubectl delete -f $I/volumes/notes-pod.yaml"
run "kubectl apply -f $I/volumes/notes-pod.yaml"
run 'kubectl wait --for=condition=Ready pod/notes --timeout=120s'
run 'kubectl logs notes'

section "02-2 storageclasses"
run 'kubectl get storageclass'
run 'kubectl describe storageclass standard'
run 'kubectl get pods -n local-path-storage'
PV=$(kubectl get pvc notes-data -o jsonpath='{.spec.volumeName}')
run "kubectl describe pv $PV"
run 'docker exec lele-control-plane ls /var/local-path-provisioner/'
run "docker exec lele-control-plane sh -c 'cat /var/local-path-provisioner/*/notes.txt'"
run "kubectl patch pvc notes-data -p '{\"spec\":{\"resources\":{\"requests\":{\"storage\":\"200Mi\"}}}}'"
run "kubectl delete -f $I/volumes/notes-pod.yaml"
run "kubectl delete -f $I/volumes/notes-pvc.yaml"
run 'sleep 5; kubectl get pv'
run 'docker exec lele-control-plane ls /var/local-path-provisioner/'

section "02 ex1 rwo"
run "kubectl apply -f $I/volumes/notes-pvc.yaml -f $I/volumes/notes-pod.yaml"
run 'kubectl wait --for=condition=Ready pod/notes --timeout=120s'
sed 's/name: notes$/name: notes-2/' $I/volumes/notes-pod.yaml > /tmp/notes-2.yaml
run 'grep -n "name: notes" /tmp/notes-2.yaml'
run 'kubectl apply -f /tmp/notes-2.yaml'
run 'kubectl wait --for=condition=Ready pod/notes-2 --timeout=120s'
run 'kubectl logs notes-2'
run 'kubectl get pods -l app=notes -o wide'
sed -e 's/name: notes-data$/name: notes-private/' -e 's/- ReadWriteOnce/- ReadWriteOncePod/' $I/volumes/notes-pvc.yaml > /tmp/notes-private-pvc.yaml
sed -e 's/claimName: notes-data/claimName: notes-private/' -e 's/name: notes$/name: private-1/' $I/volumes/notes-pod.yaml > /tmp/private-1.yaml
sed -e 's/claimName: notes-data/claimName: notes-private/' -e 's/name: notes$/name: private-2/' $I/volumes/notes-pod.yaml > /tmp/private-2.yaml
run 'kubectl apply -f /tmp/notes-private-pvc.yaml -f /tmp/private-1.yaml'
run 'kubectl wait --for=condition=Ready pod/private-1 --timeout=120s'
run 'kubectl apply -f /tmp/private-2.yaml'
run 'sleep 10; kubectl get pods private-1 private-2'
run 'kubectl describe pod private-2 | tail -n 3'
run "kubectl delete -f /tmp/private-2.yaml -f /tmp/private-1.yaml -f /tmp/notes-private-pvc.yaml -f /tmp/notes-2.yaml -f $I/volumes/notes-pod.yaml -f $I/volumes/notes-pvc.yaml"

section "02 ex2 missing class"
cat > /tmp/fast-pvc.yaml <<'YAML'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: fast-data
spec:
  storageClassName: fast-ssd
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 100Mi
YAML
run 'kubectl apply -f /tmp/fast-pvc.yaml'
run 'sleep 5; kubectl get pvc fast-data'
run 'kubectl describe pvc fast-data | tail -n 3'
run 'kubectl delete -f /tmp/fast-pvc.yaml'

section "02-3 statefulsets"
S=$I/statefulsets/web-statefulset.yaml
run "kubectl apply -f $S"
run 'kubectl rollout status statefulset/web --timeout=180s'
run 'kubectl get pods -l app=web -o wide'
run 'kubectl get pvc'
run "kubectl exec web-0 -- sh -c 'for i in 0 1 2; do wget -qO- http://web-\$i.web:8080; done'"
run 'kubectl exec web-0 -- nslookup web.default.svc.cluster.local'
run 'kubectl delete pod web-1'
run 'kubectl wait --for=condition=Ready pod/web-1 --timeout=120s'
run 'kubectl get pods -l app=web'
run "kubectl exec web-0 -- wget -qO- http://web-1.web:8080"
run 'kubectl scale statefulset web --replicas=1'
run 'sleep 5; kubectl get pods -l app=web; kubectl get pvc'
run 'kubectl scale statefulset web --replicas=3'
run 'kubectl rollout status statefulset/web --timeout=180s'
run "kubectl exec web-0 -- sh -c 'for i in 0 1 2; do wget -qO- http://web-\$i.web:8080; done'"

section "02 ex3 statefulset scale"
run 'kubectl scale statefulset web --replicas=5'
run 'kubectl rollout status statefulset/web --timeout=180s'
run 'kubectl get pods -l app=web'
run 'kubectl scale statefulset web --replicas=2'
run 'sleep 10; kubectl get pods -l app=web; kubectl get pvc -l app=web'
run 'kubectl get pvc'
run "kubectl delete -f $S"
run 'kubectl get pvc'
run 'kubectl delete pvc -l app=web'
run 'kubectl get pvc'

section "02-4 postgres"
run "kubectl apply -f $I/postgres/postgres-secret.yaml -f $I/postgres/postgres.yaml"
run 'kubectl rollout status statefulset/postgres --timeout=180s'
run 'kubectl get pods,pvc -l app=postgres'
run 'kubectl get pvc'
run 'kubectl logs postgres-0 | tail -n 3'
run 'kubectl exec postgres-0 -- id'
run "kubectl exec postgres-0 -- psql -U shop -d shop -c 'CREATE TABLE products (id serial PRIMARY KEY, name text NOT NULL);'"
run "kubectl exec postgres-0 -- psql -U shop -d shop -c \"INSERT INTO products (name) VALUES ('Kubernetes mug'), ('Gateway hoodie');\""
run "kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT * FROM products;'"
run "kubectl exec postgres-0 -- sh -c 'PGPASSWORD=\"\$POSTGRES_PASSWORD\" psql -h postgres-0.postgres -U shop -d shop -c \"SELECT count(*) FROM products;\"'"
run 'kubectl delete pod postgres-0'
run 'kubectl wait --for=condition=Ready pod/postgres-0 --timeout=180s'
run "kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT * FROM products;'"
run 'kubectl logs postgres-0 | grep -iE "skipping initialization|ready to accept" | tail -n 2'
run 'kubectl exec postgres-0 -- ls /var/lib/postgresql/18/docker | head -n 5'

section "02 ex4 backup"
run 'kubectl exec postgres-0 -- pg_dump -U shop -d shop > /tmp/shop.sql; ls -l /tmp/shop.sql | cut -d" " -f5; grep -A3 "^COPY" /tmp/shop.sql'
run "kubectl exec postgres-0 -- psql -U shop -d shop -c 'DROP TABLE products;'"
run 'kubectl exec -i postgres-0 -- psql -q -U shop -d shop < /tmp/shop.sql'
run "kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT * FROM products;'"
run "kubectl delete -f $I/postgres/postgres.yaml"
run 'kubectl get pvc'
run "kubectl apply -f $I/postgres/postgres.yaml"
run 'kubectl rollout status statefulset/postgres --timeout=180s'
run "kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT count(*) FROM products;'"
run "kubectl delete -f $I/postgres/postgres.yaml"
run 'kubectl delete pvc data-postgres-0'

section "challenge broken"
C=$T/02-intermediate/challenges/keep-the-data/postgres.yaml
run "kubectl apply -f $C"
run 'kubectl rollout status statefulset/postgres --timeout=180s'
run "kubectl exec postgres-0 -- psql -U shop -d shop -c 'CREATE TABLE orders (id serial PRIMARY KEY); INSERT INTO orders DEFAULT VALUES;'"
run "kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT count(*) FROM orders;'"
run 'kubectl delete pod postgres-0'
run 'kubectl wait --for=condition=Ready pod/postgres-0 --timeout=180s'
run "kubectl exec postgres-0 -- psql -U shop -d shop -c 'SELECT count(*) FROM orders;'"
run "kubectl delete -f $C"
run "kubectl delete -f $I/postgres/postgres-secret.yaml"
run 'kind delete cluster --name lele'
