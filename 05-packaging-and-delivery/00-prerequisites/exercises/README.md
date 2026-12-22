# Exercises — 00 Prerequisites

One exercise per lesson. Try each one before you open the solution.

## Exercise 1 — Install Helm 4

Lesson: [Install Helm 4](../01-install-helm.md)

1. Why does the lesson check a SHA-256 checksum instead of trusting the HTTPS download?
2. A teammate still has Helm 3 and says "Helm needs Tiller in the cluster". What do you answer?
3. Where does Helm read the address of the cluster from?

<details>
<summary>Solution</summary>

1. HTTPS proves that you talked to `get.helm.sh`; the checksum proves that the file is the one the Helm project
   published for that version. If the download was corrupted, or a mirror served something else, `sha256sum --check`
   prints `FAILED` and exits with an error.
2. Tiller was the server component of Helm 2, removed in Helm 3 (2019). Helm 3 and Helm 4 are only a client: they use
   your kubeconfig and your own permissions, and store release history in Secrets in the release's namespace.
3. From the same kubeconfig file as `kubectl` (`~/.kube/config`, or the `KUBECONFIG` variable), using the current
   context. `helm --kube-context <name>` picks another one.

</details>

## Exercise 2 — Check your setup and skills

Lesson: [Check your setup and skills](../02-check-your-setup.md)

Without running anything, answer these questions:

1. You need the same application in `dev` and `prod`, with 1 and 3 replicas. Which parts of the Deployment YAML
   differ, and which stay the same?
2. You change a ConfigMap that a Deployment mounts as files. Does the Deployment roll out new Pods?
3. How does a Service find its Pods, and what breaks if two Deployments use the same labels?

<details>
<summary>Solution</summary>

1. Only `spec.replicas` (and maybe resources or settings) differ. Everything else, the image, ports, probes, and
   security context, is the same. Copying the whole file for each environment is the problem level 01 solves.
2. No. The files in the running Pods change after a short delay, but the Pod template did not change, so there is no
   rollout. Helm and Kustomize both have a way to force one; you will see them in this topic.
3. Through its label selector. If two Deployments share the labels, the Service sends traffic to the Pods of both:
   a common bug when two copies of an application run in one namespace.

If more than one answer surprised you, revisit the lessons from the table in lesson 2 before you go on.

</details>
