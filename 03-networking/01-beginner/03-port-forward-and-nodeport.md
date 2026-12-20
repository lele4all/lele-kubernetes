# Reaching the cluster from your computer: port-forward and NodePort

A ClusterIP Service only exists inside the cluster. To test an application from your own browser or terminal, you
need a way in. This lesson shows the two simplest ones: `kubectl port-forward`, for you as a developer, and a
**NodePort** Service, which opens the same port on every node.

## Learning objectives

- Open a Service from your computer with `kubectl port-forward`, and know its limits.
- Expose a Deployment with a NodePort Service, and reach it from inside and outside the cluster.
- Explain why NodePort is rarely how production traffic arrives.

## Explanation

| Way in | How it works | Use it for |
| --- | --- | --- |
| `kubectl port-forward` | `kubectl` tunnels one local port to **one** Pod through the API server | Debugging and local testing |
| `NodePort` Service | Every node listens on a port from 30000–32767 and forwards to the Service | Simple setups, and as a building block |
| `LoadBalancer` Service | A cloud load balancer gets a public address and sends traffic to the nodes | One Service per load balancer, on a cloud |
| Gateway (level 02) | One entry point routes HTTP requests to many Services | Production HTTP traffic |

`port-forward` to a Service picks one Pod when it starts and keeps using it: it does not load-balance.

On Kind, the "nodes" are Docker containers. On Linux, your computer can reach their IP addresses directly. On macOS
and on Windows, Docker runs inside a virtual machine, so node addresses and NodePorts are **not** reachable from your
computer unless the cluster was created with port mappings. `port-forward` works everywhere.

## Example

### port-forward

The `web` Deployment, its Service, and `client` from the previous lessons are running. Forward local port 8080 to
port 80 of the Service. The command keeps running, so open a **second terminal** for the requests:

```bash
kubectl port-forward service/web 8080:80
```

```text
Forwarding from 127.0.0.1:8080 -> 8080
Forwarding from [::1]:8080 -> 8080
```

In the second terminal (or open `http://localhost:8080` in your browser):

```bash
for i in 1 2 3; do curl -s http://localhost:8080; done
```

```text
Served by web-56876695fb-tm7n2
Served by web-56876695fb-tm7n2
Served by web-56876695fb-tm7n2
```

Always the same Pod: `kubectl` resolved the Service to one Pod (`-> 8080` is the container port). Stop the forward
with `Ctrl+C` in the first terminal.

### NodePort

Apply [`examples/web-nodeport.yaml`](examples/web-nodeport.yaml), a second Service for the same Pods with
`type: NodePort` and `nodePort: 30080`:

```bash
kubectl apply -f 03-networking/01-beginner/examples/web-nodeport.yaml
kubectl get service web-nodeport
kubectl get nodes -o wide
```

```text
service/web-nodeport created
NAME           TYPE       CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
web-nodeport   NodePort   10.96.246.250   <none>        80:30080/TCP   0s
NAME                 STATUS   ROLES           AGE    VERSION   INTERNAL-IP   EXTERNAL-IP   OS-IMAGE                       KERNEL-VERSION           CONTAINER-RUNTIME
lele-control-plane   Ready    control-plane   3m9s   v1.37.0   172.18.0.2    <none>        Debian GNU/Linux 13 (trixie)   7.0.0-1021-aws (amd64)   containerd://2.3.4
```

`80:30080` means: port 80 on the cluster IP, port 30080 on every node. A NodePort Service is also a ClusterIP Service.
Call the node's `INTERNAL-IP` from inside the cluster, using your own address:

```bash
kubectl exec client -- sh -c 'for i in 1 2 3; do wget -qO- http://172.18.0.2:30080; done'
```

```text
Served by web-56876695fb-hzdxf
Served by web-56876695fb-tm7n2
Served by web-56876695fb-hzdxf
```

The node port load-balances like the Service. **On Linux only**, the same address works from your computer:

```bash
curl -s -m 3 http://172.18.0.2:30080
```

```text
Served by web-56876695fb-tm7n2
```

On macOS and Windows this command times out, as explained above. Delete the NodePort Service:

```bash
kubectl delete -f 03-networking/01-beginner/examples/web-nodeport.yaml
```

```text
service "web-nodeport" deleted from default namespace
```

> **In production:** NodePorts expose every node, use unusual port numbers, and need something in front to spread
> traffic across nodes. Clouds put a `LoadBalancer` Service in front instead, and HTTP traffic usually arrives through
> a Gateway, the subject of level 02.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--port-forward-and-nodeport).

## Further reading

- [Use port forwarding to access applications in a cluster](https://kubernetes.io/docs/tasks/access-application-cluster/port-forward-access-application-cluster/).
- [Service types](https://kubernetes.io/docs/concepts/services-networking/service/#publishing-services-service-types).
- [Kind: extra port mappings](https://kind.sigs.k8s.io/docs/user/configuration/#extra-port-mappings), to reach
  NodePorts on macOS and Windows.
