# 01 — Beginner

Build one image and run it everywhere: move settings into ConfigMaps and passwords into Secrets, and give them to your
containers as environment variables or files.

## Learning objectives

By the end of this level you will be able to:

- Store settings in a ConfigMap and use them as environment variables and as files.
- Explain which changes reach a running Pod and which need a new Pod.
- Store credentials in a Secret, read it back, and explain why base64 is not encryption.
- Mount Secrets as read-only files with restrictive permissions.

## Expected outcome

You can configure a Pod without changing its image, change a setting and predict when the Pod sees it, and explain
to a teammate what a Kubernetes Secret protects and what it does not.

## Prerequisites

[00 — Prerequisites](../00-prerequisites/README.md).

## Estimated time

2–3 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [ConfigMaps: settings as environment variables and files](01-configmaps.md) | 1 h 15 min |
| 2 | [Secrets, and why base64 is not encryption](02-secrets.md) | 1 h |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Images used in this level: `alpine:3.25`. Commands were run with Kind 0.33.0, Kubernetes 1.37.0, and `kubectl`
1.37.4 on Linux.
