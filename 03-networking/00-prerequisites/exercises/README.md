# Exercises — 00 Prerequisites

One exercise per lesson. Try each one before you open the solution.

## Exercise 1 — Check your setup and skills

Lesson: [Check your setup and skills](../01-check-your-setup.md)

Without running anything, answer these questions:

1. Two Pods of the same Deployment run on the same node. Do they share an IP address?
2. You delete one of the Pods and the Deployment replaces it. Does the new Pod keep the old IP address?
3. With Docker, you reached a container from your computer with `docker run -p 8080:80`. Which Kubernetes command
   from `01-cluster-basics` gives you a similar connection to a Pod?
4. A Pod is `Running` but `0/1` ready. Will a Service send it traffic?

<details>
<summary>Solution</summary>

1. No. Every Pod gets its own IP address, even on the same node. Containers **inside** one Pod share an address.
2. No. A new Pod is a new object with a new address. This is why you need Services, the subject of level 01.
3. `kubectl port-forward`, which you met in
   [Your first Pod](../../../01-cluster-basics/01-beginner/02-your-first-pod.md). Level 01 uses it with a Service.
4. No. A Service sends traffic only to ready Pods; that is the whole point of a readiness probe.

If more than one answer surprised you, revisit the lessons from the table in lesson 1 before you go on.

</details>
