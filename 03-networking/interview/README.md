# Interview preparation — Networking

Ten questions interviewers ask about Services, DNS, traffic into the cluster, and network policies, from junior to
senior roles. For each one: the reasoning a good answer shows, a common wrong answer, and the follow-up you are likely
to get.

Try to answer out loud before you read. Interviewers care more about **why** than about command flags.

| # | Question | Level |
| --- | --- | --- |
| 1 | [Why Services exist](#1-why-do-you-need-a-service-when-every-pod-has-an-ip-address) | 01 |
| 2 | [How a Service finds its Pods](#2-how-does-a-service-know-which-pods-to-send-traffic-to) | 01 |
| 3 | [A Service that does not answer](#3-a-service-does-not-answer-how-do-you-debug-it) | 01 |
| 4 | [Cluster DNS](#4-how-does-a-pod-find-a-service-in-another-namespace) | 01 |
| 5 | [Service types](#5-how-do-clusterip-nodeport-and-loadbalancer-compare) | 01 |
| 6 | [Headless Services](#6-what-is-a-headless-service-and-when-do-you-use-one) | 01 |
| 7 | [Gateway API versus Ingress](#7-why-is-the-ecosystem-moving-from-ingress-to-the-gateway-api) | 02 |
| 8 | [Who owns what in the Gateway API](#8-how-do-the-gateway-api-resources-split-responsibilities) | 02 |
| 9 | [NetworkPolicy basics](#9-how-do-networkpolicies-work-and-what-is-the-default) | 02 |
| 10 | [A policy that breaks things](#10-you-added-a-default-deny-policy-and-the-site-went-down-why) | 02 |

## 1. Why do you need a Service when every Pod has an IP address?

**A good answer:** Pods are replaced all the time (rollouts, scaling, node failures), and every new Pod gets a new IP
address, so no client can keep a list of Pod addresses. A Service gives a set of Pods one stable virtual IP and DNS
name, follows the Pods through their labels, and spreads connections across the ready ones.

**Common wrong answer:** "Pods need a Service to be reachable." Any Pod can reach any other Pod's IP directly; the
Service solves stability and load-balancing, not reachability.

**Follow-ups:** Does a Service load-balance requests or connections? (Connections: a client that keeps one connection
open, like HTTP/2 or gRPC, keeps talking to one Pod.)

## 2. How does a Service know which Pods to send traffic to?

**A good answer:** through its **selector**. Kubernetes keeps EndpointSlices listing the IP and port of each Pod that
matches the selector **and is ready**. `kube-proxy` on each node programs the node (iptables, nftables, or IPVS) so
that connections to the Service IP go to one of those endpoints. `targetPort` picks the container port, by number or by
name.

**Common wrong answer:** "The Service points to the Deployment." Services know nothing about Deployments; they match
Pod labels, which is why a Pod created by hand with the right labels also receives traffic.

**Follow-ups:** What happens to a Pod whose readiness probe fails? (It leaves the EndpointSlice and stops receiving
new traffic, but keeps running.)

## 3. A Service does not answer. How do you debug it?

**A good answer:** work from the client to the Pod. Does the name resolve (`nslookup`)? Does the Service have
endpoints (`kubectl get endpointslices -l kubernetes.io/service-name=<name>`)? None means the selector does not match
the Pod labels, or no Pod is ready. If endpoints exist, call a Pod IP directly on the `targetPort`: if that fails, the
port is wrong or the application listens only on localhost. Finally, look for NetworkPolicies. "Connection refused"
right away and a timeout point to different causes.

**Common wrong answer:** restarting Pods or recreating the Service before looking at endpoints.

**Follow-ups:** Which mistake gives endpoints but still no answer? (A `targetPort` that does not match the container
port, or a NetworkPolicy dropping the traffic.)

## 4. How does a Pod find a Service in another namespace?

**A good answer:** CoreDNS gives every Service the name `<service>.<namespace>.svc.cluster.local`. Each Pod's
`/etc/resolv.conf` has a search list that starts with its own namespace, so `web` means the `web` Service in the
caller's namespace. From another namespace, use `web.<namespace>` or the full name.

**Common wrong answer:** "Services are only reachable inside their namespace." Namespaces separate names, not
networks; only NetworkPolicies restrict traffic between namespaces.

**Follow-ups:** What does `ndots:5` do, and why can it slow down lookups of external names? (Names with fewer than five
dots are tried with every search suffix first; a trailing dot or the full name avoids it.)

## 5. How do ClusterIP, NodePort, and LoadBalancer compare?

**A good answer:** they build on each other. **ClusterIP** is a virtual IP reachable only inside the cluster.
**NodePort** adds a port (30000–32767) on every node that forwards to it. **LoadBalancer** asks the cloud for a load
balancer that sends traffic to those node ports or straight to Pods. Each LoadBalancer Service usually costs one cloud
load balancer, which is why HTTP applications share one entry point through a Gateway.

**Common wrong answer:** "NodePort is for production, ClusterIP for testing." ClusterIP is the normal type for
internal traffic; NodePort is rarely exposed directly.

**Follow-ups:** How do you reach a ClusterIP Service from your laptop? (`kubectl port-forward`, for debugging only.)

## 6. What is a headless Service, and when do you use one?

**A good answer:** a Service with `clusterIP: None`. It has no virtual IP and no `kube-proxy` load-balancing: its DNS
name returns the IP addresses of the ready Pods, and StatefulSet Pods also get their own names
(`<pod>.<service>`). Use it when clients must reach specific replicas, as with database primaries and replicas, or
when the client does its own load-balancing.

**Common wrong answer:** "A Service without a selector." That is a different feature, used to point a Service at
addresses outside the cluster.

**Follow-ups:** Why do StatefulSets need one? (Stable, per-Pod DNS names for members that are not interchangeable.)

## 7. Why is the ecosystem moving from Ingress to the Gateway API?

**A good answer:** Ingress only standardized host and path routing; everything else (rewrites, redirects, header
matches, timeouts, traffic splitting) lives in controller-specific annotations, so manifests are not portable. It
puts entry point and routes in one object, so one team owns both. The Gateway API standardizes those features as
typed fields, splits responsibilities across resources, and supports more than HTTP. The Ingress API is frozen, and
the most used controller, Ingress NGINX, was retired in March 2026.

**Common wrong answer:** "Ingress is deprecated and will be removed." The API is stable and still served; it just
gets no new features. The urgent problem is unmaintained controllers.

**Follow-ups:** How would you migrate? (Inventory Ingresses and annotations, convert with `ingress2gateway`, run both
side by side, switch DNS, then remove the old controller.)

## 8. How do the Gateway API resources split responsibilities?

**A good answer:** the infrastructure provider or platform team installs an implementation and its **GatewayClass**.
Cluster operators define **Gateways**: listeners, ports, TLS certificates, and which namespaces may attach routes.
Application teams write **HTTPRoutes** in their own namespaces. A **ReferenceGrant** is needed when a route points to a
Service in another namespace, so one team cannot send traffic to another team's Service without consent.

**Common wrong answer:** "The Gateway is the proxy." The Gateway is a request for an entry point; the implementation's
controller turns it into a running proxy.

**Follow-ups:** How do you check that a route works? (Its status: `Accepted` and `ResolvedRefs` per parent Gateway.)

## 9. How do NetworkPolicies work, and what is the default?

**A good answer:** by default all Pods can talk to all Pods. Once any policy of type Ingress (or Egress) selects a Pod,
only traffic that some policy allows is accepted for that direction. Policies select Pods by labels and allow peers by
Pod labels, namespace labels, or IP blocks, plus ports. They are additive allow-lists; there is no deny rule. The CNI
plugin enforces them, and some plugins do not.

**Common wrong answer:** "Policies are evaluated in order, and the first match wins." There is no order: the allowed
traffic is the union of all policies that select the Pod.

**Follow-ups:** Which port goes in the policy, the Service port or the container port? (The container port: policies
apply after the Service has chosen a Pod.)

## 10. You added a default-deny policy and the site went down. Why?

**A good answer:** the traffic from the entry point is Pod traffic too. The Gateway or Ingress proxy runs in its own
namespace, so a default-deny Ingress policy in the application namespace drops its connections. The fix is an allow
policy for the proxy's namespace, selected by `kubernetes.io/metadata.name`, on the container port. With an Egress
default-deny, DNS breaks too unless you allow port 53 to CoreDNS.

**Common wrong answer:** removing the default-deny policy. Keep it, and add the missing allow rules.

**Follow-ups:** How do you roll out policies safely? (Write them from observed traffic, test in a staging namespace,
and apply allow rules before the default-deny.)
