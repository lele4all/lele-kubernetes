# 00 — Prerequisites

Get ready for Kubernetes: check the container skills you bring from `lele-docker`, learn the YAML that every
manifest uses, and create your first cluster on your own computer.

## Learning objectives

By the end of this level you will be able to:

- Check that you have the container skills Kubernetes builds on, and know where to fill any gap.
- Read and write Kubernetes manifests: the four top-level fields, nested maps and lists, multi-line strings, and
  several objects in one file.
- Install `kubectl` and Kind at pinned versions and verify their checksums.
- Create, check, and delete a local Kubernetes cluster.

## Expected outcome

`kubectl get nodes` shows your own one-node cluster, `lele-control-plane`, in the `Ready` state, and you know how to
delete it and create it again in about a minute.

## Prerequisites

The container skills in [lesson 1](01-what-you-need-from-lele-docker.md), and Docker running on Linux, on Windows
with WSL2, or on macOS. You need about 8 GB of RAM and 10 GB of free disk space.

## Estimated time

1–2 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [What you need from lele-docker](01-what-you-need-from-lele-docker.md) | 15 min |
| 2 | [YAML for Kubernetes](02-yaml-for-kubernetes.md) | 30 min |
| 3 | [Install `kubectl` and Kind, and create your first cluster](03-install-kubectl-and-kind.md) | 45 min |
| 4 | [Optional: the same cluster with Minikube](04-optional-minikube.md) | 20 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

## Your environment

All commands use a Bash-compatible shell, as in `lele-docker`:

| Platform | Terminal to use |
| --- | --- |
| Linux | Your distribution's terminal |
| Windows | Ubuntu inside WSL2, with Docker Desktop's WSL integration turned on |
| macOS | Terminal (best effort: the author tests on Linux and WSL2) |

Run every command from the root of your clone of this repository, so that paths such as `kind/single-node.yaml` work.
