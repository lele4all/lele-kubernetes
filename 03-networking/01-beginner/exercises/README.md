# Exercises — 01 Beginner

One exercise per lesson. Try each one before you open the solution. The exercises use the `web` Deployment, its
Service, and the `client` Pod from the lessons.

## Exercise 1 — Services and ClusterIP

Lesson: [Services and ClusterIP](../01-services.md)

1. Create a second Service for `web` with `kubectl expose`, named `web-typo`, port 80, target port `http`, but with a
   typo in the selector: `app=wbe`.
2. Call `http://web-typo` from `client`. What happens, and which command shows you why in one line?
3. Fix the selector without deleting the Service, call it again, then delete it.

<details>
<summary>Solution</summary>

```bash
kubectl expose deployment web --name=web-typo --port=80 --target-port=http --selector=app=wbe
kubectl exec client -- wget -qO- -T 3 http://web-typo
kubectl get endpointslices -l kubernetes.io/service-name=web-typo
```

```text
service/web-typo exposed
wget: can't connect to remote host (10.96.69.240): Connection refused
command terminated with exit code 1
NAME             ADDRESSTYPE   PORTS     ENDPOINTS   AGE
web-typo-6xh4l   IPv4          <unset>   <unset>     1s
```

The name resolves and the Service exists, but it has no endpoints, so the connection is refused at once.
`kubectl describe service web-typo` shows the same thing as `Selector: app=wbe` and an empty `Endpoints:` line.

```bash
kubectl patch service web-typo -p '{"spec":{"selector":{"app":"web"}}}'
kubectl get endpointslices -l kubernetes.io/service-name=web-typo
kubectl exec client -- wget -qO- -T 3 http://web-typo
kubectl delete service web-typo
```

```text
service/web-typo patched
NAME             ADDRESSTYPE   PORTS   ENDPOINTS                             AGE
web-typo-6xh4l   IPv4          8080    10.244.0.13,10.244.0.14,10.244.0.10   2s
Served by web-56876695fb-hzdxf
service "web-typo" deleted from default namespace
```

`Connection refused` with no endpoints, and a timeout with endpoints that do not answer (wrong `targetPort`, or a
network policy as in level 02), are two different problems. Learn to tell them apart.

</details>

## Exercise 2 — Cluster DNS

Lesson: [Cluster DNS](../02-cluster-dns.md)

1. Create a namespace `shop` and run a second `client` Pod in it, from the same manifest.
2. Compare its `/etc/resolv.conf` with the one of `client` in `default`. What changed?
3. From the new client, call `http://web` and then `http://web.default`. Explain both results.
4. The API server also has a Service. Find its full DNS name and its address, then delete the `shop` namespace.

<details>
<summary>Solution</summary>

```bash
kubectl create namespace shop
kubectl apply -n shop -f 03-networking/01-beginner/examples/client.yaml
kubectl wait -n shop --for=condition=Ready pod/client --timeout=120s
kubectl exec -n shop client -- cat /etc/resolv.conf
```

```text
namespace/shop created
pod/client created
pod/client condition met
search shop.svc.cluster.local svc.cluster.local cluster.local us-west-2.compute.internal
nameserver 10.96.0.10
options ndots:5
```

Only the first search domain changed: it contains the Pod's own namespace.

```bash
kubectl exec -n shop client -- wget -qO- -T 3 http://web
kubectl exec -n shop client -- wget -qO- http://web.default
```

```text
wget: bad address 'web'
command terminated with exit code 1
Served by web-56876695fb-hzdxf
```

`web` becomes `web.shop.svc.cluster.local`, and there is no `web` Service in `shop`, so the name does not resolve
(`bad address`). `web.default` names the namespace explicitly.

Question 4: the `kubernetes` Service in `default` points to the API server:

```bash
kubectl exec client -- nslookup kubernetes.default.svc.cluster.local
kubectl get service kubernetes
kubectl delete namespace shop
```

```text
Server:  10.96.0.10
Address: 10.96.0.10:53

Name: kubernetes.default.svc.cluster.local
Address: 10.96.0.1
NAME         TYPE        CLUSTER-IP   EXTERNAL-IP   PORT(S)   AGE
kubernetes   ClusterIP   10.96.0.1    <none>        443/TCP   3m18s
namespace "shop" deleted
```

Programs running in Pods, such as controllers, use this name to talk to the API server.

</details>

## Exercise 3 — Port-forward and NodePort

Lesson: [Reaching the cluster from your computer](../03-port-forward-and-nodeport.md)

1. Expose `web` with a NodePort Service named `web-np`, **without** choosing the node port. Which port did you get?
2. On Linux, call it from your computer through the node address. On macOS or Windows, call it from `client`.
3. Forward local port 9090 to port 8080 of **one** `web` Pod (not the Service), and send two requests.

<details>
<summary>Solution</summary>

```bash
kubectl expose deployment web --name=web-np --type=NodePort --port=80 --target-port=http
kubectl get service web-np
```

```text
service/web-np exposed
NAME     TYPE       CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
web-np   NodePort   10.96.218.207   <none>        80:32001/TCP   0s
```

Kubernetes chose a free port from 30000–32767, here 32001. Fixed node ports, as in the lesson, can collide; let
Kubernetes choose unless something outside the cluster needs a known port.

```bash
curl -s -m 3 http://172.18.0.2:32001
kubectl delete service web-np
```

```text
Served by web-56876695fb-8pnpn
service "web-np" deleted from default namespace
```

On macOS or Windows: `kubectl exec client -- wget -qO- http://172.18.0.2:32001`, with your node address and port.

Question 3, using the name of one of your Pods. Send the requests from a second terminal:

```bash
kubectl port-forward pod/web-56876695fb-2b6mx 9090:8080
for i in 1 2; do curl -s http://localhost:9090; done
```

```text
Forwarding from 127.0.0.1:9090 -> 8080
Forwarding from [::1]:9090 -> 8080
Served by web-56876695fb-2b6mx
Served by web-56876695fb-2b6mx
```

Forwarding to a Pod uses the container port, 8080; forwarding to a Service uses the Service port, 80. Stop it with
`Ctrl+C`.

</details>
