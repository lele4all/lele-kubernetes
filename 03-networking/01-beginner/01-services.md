# Services and ClusterIP: one stable address for many Pods

A Deployment keeps three `web` Pods running, but each Pod has its own IP address, and a replaced Pod gets a new one.
Clients cannot keep a list of Pod addresses up to date. A **Service** gives the whole set of Pods one stable virtual
IP address and spreads requests across them.

## Learning objectives

- Show why calling a Pod by its IP address breaks.
- Expose a Deployment with a ClusterIP Service, and explain `port` and `targetPort`.
- Follow a Service to its EndpointSlice, and watch it follow the Pods.

## Explanation

A Service has a **selector**, like a Deployment. Kubernetes keeps an **EndpointSlice** with the IP address and port
of every **ready** Pod that matches it, and `kube-proxy` on every node turns the Service's virtual IP into one of those
addresses for each new connection.

| Field | Meaning in [`examples/web-service.yaml`](examples/web-service.yaml) |
| --- | --- |
| `selector` | `app: web`: the Pods that receive traffic |
| `port` | `80`: the port clients use on the Service address |
| `targetPort` | `http`: the container port **named** `http` in the Pod template, here 8080 |
| `type` | Not set, so `ClusterIP`: an address reachable only from inside the cluster |

Using the port **name** lets the Pods change their port number without breaking the Service.

The example Pods in [`examples/web-deployment.yaml`](examples/web-deployment.yaml) answer with their own name, so you
can see which one served each request. [`examples/client.yaml`](examples/client.yaml) is a small Alpine Pod to send
requests from inside the cluster.

## Example

### Pod addresses change

```bash
kubectl apply -f 03-networking/01-beginner/examples/web-deployment.yaml
kubectl rollout status deployment/web
kubectl get pods -l app=web -o wide
kubectl apply -f 03-networking/01-beginner/examples/client.yaml
kubectl wait --for=condition=Ready pod/client --timeout=120s
```

```text
deployment.apps/web created
...
deployment "web" successfully rolled out
NAME                   READY   STATUS    RESTARTS   AGE   IP            NODE                 NOMINATED NODE   READINESS GATES
web-56876695fb-2gxxd   1/1     Running   0          3s    10.244.0.8    lele-control-plane   <none>           <none>
web-56876695fb-tm7n2   1/1     Running   0          3s    10.244.0.10   lele-control-plane   <none>           <none>
web-56876695fb-xrnm7   1/1     Running   0          3s    10.244.0.9    lele-control-plane   <none>           <none>
pod/client created
pod/client condition met
```

Call the first Pod by its IP address and port, then delete it. Use the IP and name from your own output:

```bash
kubectl exec client -- wget -qO- http://10.244.0.8:8080
kubectl delete pod web-56876695fb-2gxxd
kubectl get pods -l app=web -o wide
kubectl exec client -- wget -qO- -T 2 http://10.244.0.8:8080
```

```text
Served by web-56876695fb-2gxxd
pod "web-56876695fb-2gxxd" deleted from default namespace
NAME                   READY   STATUS    RESTARTS   AGE   IP            NODE                 NOMINATED NODE   READINESS GATES
web-56876695fb-6vkdq   1/1     Running   0          1s    10.244.0.12   lele-control-plane   <none>           <none>
web-56876695fb-tm7n2   1/1     Running   0          7s    10.244.0.10   lele-control-plane   <none>           <none>
web-56876695fb-xrnm7   1/1     Running   0          7s    10.244.0.9    lele-control-plane   <none>           <none>
wget: download timed out
command terminated with exit code 1
```

The replacement Pod has a new address, and the old one leads nowhere.

### A Service in front of the Pods

```bash
kubectl apply -f 03-networking/01-beginner/examples/web-service.yaml
kubectl get service web
kubectl describe service web
```

```text
service/web created
NAME   TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)   AGE
web    ClusterIP   10.96.135.12   <none>        80/TCP    0s
Name:                     web
Namespace:                default
Labels:                   app=web
Annotations:              <none>
Selector:                 app=web
Type:                     ClusterIP
IP Family Policy:         SingleStack
IP Families:              IPv4
IP:                       10.96.135.12
IPs:                      10.96.135.12
Port:                     http  80/TCP
TargetPort:               http/TCP
Endpoints:                10.244.0.10:8080,10.244.0.9:8080,10.244.0.12:8080
Session Affinity:         None
Internal Traffic Policy:  Cluster
Events:                   <none>
```

`Endpoints` lists the three Pod addresses, including the new one. They live in an EndpointSlice that Kubernetes
manages for you:

```bash
kubectl get endpointslices -l kubernetes.io/service-name=web
```

```text
NAME        ADDRESSTYPE   PORTS   ENDPOINTS                            AGE
web-g7tnq   IPv4          8080    10.244.0.10,10.244.0.9,10.244.0.12   0s
```

Send six requests to the Service's address, `CLUSTER-IP` from your own output, on port 80:

```bash
kubectl exec client -- sh -c 'for i in 1 2 3 4 5 6; do wget -qO- http://10.96.135.12; done'
```

```text
Served by web-56876695fb-6vkdq
Served by web-56876695fb-6vkdq
Served by web-56876695fb-xrnm7
Served by web-56876695fb-tm7n2
Served by web-56876695fb-xrnm7
Served by web-56876695fb-xrnm7
```

All three Pods answer. The choice is random for each connection, not round-robin.

### The Service follows the Pods

Scale down to one replica, wait a few seconds for the other two Pods to stop, and look again:

```bash
kubectl scale deployment web --replicas=1
sleep 5
kubectl get pods -l app=web
kubectl get endpointslices -l kubernetes.io/service-name=web
kubectl exec client -- sh -c 'for i in 1 2 3; do wget -qO- http://web; done'
```

```text
deployment.apps/web scaled
NAME                   READY   STATUS    RESTARTS   AGE
web-56876695fb-8pnpn   1/1     Running   0          15s
NAME        ADDRESSTYPE   PORTS   ENDPOINTS    AGE
web-ms69m   IPv4          8080    10.244.0.5   15s
Served by web-56876695fb-8pnpn
Served by web-56876695fb-8pnpn
Served by web-56876695fb-8pnpn
```

One endpoint, one Pod answering. (`http://web` uses the Service's DNS name, the subject of the next lesson.) Scale back:

```bash
kubectl scale deployment web --replicas=3
kubectl rollout status deployment/web
kubectl get endpointslices -l kubernetes.io/service-name=web
```

```text
deployment.apps/web scaled
...
deployment "web" successfully rolled out
NAME        ADDRESSTYPE   PORTS   ENDPOINTS                           AGE
web-ms69m   IPv4          8080    10.244.0.5,10.244.0.9,10.244.0.10   18s
```

New Pods join the Service as soon as they are ready. Keep `web`, its Service, and `client` for the next lessons.

> **In production:** when a Service sends traffic nowhere, check in this order: does the selector match the Pod labels,
> are the Pods ready, does `targetPort` match the container port? `kubectl get endpointslices` answers the first two at
> once.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--services-and-clusterip).

## Further reading

- [Service](https://kubernetes.io/docs/concepts/services-networking/service/), from the official documentation.
- [EndpointSlices](https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/).
- [Virtual IPs and service proxies](https://kubernetes.io/docs/reference/networking/virtual-ips/), how `kube-proxy` works.
