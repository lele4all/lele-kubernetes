# Exercises — 00 Prerequisites

One exercise per lesson. Try each one before you open the solution.

## Exercise 1 — Check your setup and skills

Lesson: [Check your setup and skills](../01-check-your-setup.md)

Without running anything, answer these questions:

1. A Pod of a Deployment writes an order to `/data/orders.txt` in its own filesystem. The Pod is deleted and replaced.
   Is the order still there?
2. Your image contains `DATABASE_URL=postgres://shop@db-prod:5432/shop`. Name two problems with that.
3. Which Kubernetes object gives `web-0.web` and `web-1.web` their DNS names?

<details>
<summary>Solution</summary>

1. No. The replacement is a new Pod with a new container and a fresh filesystem, exactly like a new Docker container
   from the same image. Level 02 stores data on volumes that outlive Pods.
2. The same image cannot run in another environment without a rebuild, and anyone who can pull the image can read the
   address (and, worse, a password if there were one). Level 01 moves settings to ConfigMaps and Secrets.
3. A headless Service (`clusterIP: None`) named `web`, together with a StatefulSet that uses it as its `serviceName`.

If more than one answer surprised you, revisit the lessons from the table in lesson 1 before you go on.

</details>
