# Jobs and CronJobs

Not everything should run forever. A catalog export, a database migration, or a nightly report must run, **finish**,
and report whether it worked. A Deployment would restart such a container endlessly. A **Job** runs it to completion,
with retries, and a **CronJob** creates Jobs on a schedule.

## Learning objectives

- Run a Job with several completions in parallel, and read its status and logs.
- Explain retries, `backoffLimit`, and what a failed Job leaves behind for debugging.
- Schedule work with a CronJob, run it on demand, and suspend it.

## Explanation

| Field | Meaning |
| --- | --- |
| `completions` | How many Pods must succeed for the Job to be complete (default 1) |
| `parallelism` | How many Pods may run at the same time (default 1) |
| `backoffLimit` | How many failed retries before the Job is marked failed (default 6). Retries wait 10 s, 20 s, 40 s, … |
| `ttlSecondsAfterFinished` | Delete the Job and its Pods this long after it finishes |
| `template.spec.restartPolicy` | `Never` (a new Pod for each retry) or `OnFailure` (restart the container in the same Pod). `Always` is not allowed |

A CronJob adds a `schedule` in [cron format](https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/#schedule-syntax)
(`minute hour day-of-month month day-of-week`), a `timeZone`, and a `concurrencyPolicy`: `Allow` (default), `Forbid`
(skip a run while the previous one is still running), or `Replace`.

Design batch work to be **idempotent**: running it twice must give the same result. Kubernetes may run a Pod again
after a node failure, and a retry runs the whole Pod again.

## Example

### A Job with parallel completions

[`examples/jobs/catalog-export.yaml`](examples/jobs/catalog-export.yaml) exports the catalog in three parts, two at a
time. Each part takes five seconds:

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/jobs/catalog-export.yaml
kubectl get pods -l job-name=catalog-export
```

```text
job.batch/catalog-export created
NAME                   READY   STATUS              RESTARTS   AGE
catalog-export-4s5xf   0/1     ContainerCreating   0          2s
catalog-export-tr2r9   0/1     ContainerCreating   0          2s
```

Two Pods, the `parallelism`. Kubernetes labels them `job-name=<job>`. Wait for the Job, not the Pods:

```bash
kubectl wait --for=condition=Complete job/catalog-export --timeout=120s
kubectl get job catalog-export
kubectl get pods -l job-name=catalog-export
```

```text
job.batch/catalog-export condition met
NAME             STATUS     COMPLETIONS   DURATION   AGE
catalog-export   Complete   3/3           20s        20s
NAME                   READY   STATUS      RESTARTS   AGE
catalog-export-4s5xf   0/1     Completed   0          20s
catalog-export-8xbmk   0/1     Completed   0          10s
catalog-export-tr2r9   0/1     Completed   0          20s
```

The third Pod started when one of the first two finished. Completed Pods stay, so you can read their logs:

```bash
kubectl logs job/catalog-export
```

```text
Found 3 pods, using pod/catalog-export-4s5xf
Exporting part on catalog-export-4s5xf...
Done.
```

`logs job/...` picks one Pod. For all of them, select by label and prefix each line with its Pod:

```bash
kubectl logs -l job-name=catalog-export --prefix
```

```text
[pod/catalog-export-4s5xf/export] Exporting part on catalog-export-4s5xf...
[pod/catalog-export-4s5xf/export] Done.
[pod/catalog-export-8xbmk/export] Exporting part on catalog-export-8xbmk...
[pod/catalog-export-8xbmk/export] Done.
[pod/catalog-export-tr2r9/export] Exporting part on catalog-export-tr2r9...
[pod/catalog-export-tr2r9/export] Done.
```

This Job deletes itself 10 minutes after it finishes (`ttlSecondsAfterFinished: 600`).

### A Job that fails

[`examples/jobs/failing-job.yaml`](examples/jobs/failing-job.yaml) always exits with code 1, and allows two retries:

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/jobs/failing-job.yaml
kubectl wait --for=condition=Failed job/failing-import --timeout=180s
kubectl get job failing-import
kubectl get pods -l job-name=failing-import
```

```text
job.batch/failing-import created
job.batch/failing-import condition met
NAME             STATUS   COMPLETIONS   DURATION   AGE
failing-import   Failed   0/1           39s        39s
NAME                   READY   STATUS   RESTARTS   AGE
failing-import-8vvjc   0/1     Error    0          27s
failing-import-kldbm   0/1     Error    0          39s
failing-import-wmfw5   0/1     Error    0          5s
```

Three Pods: the first try and two retries, each one later than the last. They are kept so you can read why they failed
with `kubectl logs failing-import-kldbm`. The Job's events give the verdict:

```bash
kubectl describe job failing-import | sed -n '/^Events:/,$p'
```

```text
Events:
  Type     Reason                Age   From            Message
  ----     ------                ----  ----            -------
  Normal   SuccessfulCreate      39s   job-controller  Created pod: failing-import-kldbm
  Normal   SuccessfulCreate      27s   job-controller  Created pod: failing-import-8vvjc
  Normal   SuccessfulCreate      5s    job-controller  Created pod: failing-import-wmfw5
  Warning  BackoffLimitExceeded  0s    job-controller  Job has reached the specified backoff limit
```

### A CronJob

[`examples/jobs/nightly-report.yaml`](examples/jobs/nightly-report.yaml) runs every minute so that you can watch it.
A real nightly report would use `"0 2 * * *"`, 02:00 every day:

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/jobs/nightly-report.yaml
kubectl get cronjob nightly-report
```

```text
cronjob.batch/nightly-report created
NAME             SCHEDULE      TIMEZONE   SUSPEND   ACTIVE   LAST SCHEDULE   AGE
nightly-report   */1 * * * *   Etc/UTC    False     0        <none>          0s
```

You do not have to wait for the schedule to test it. Create a Job from the CronJob's template now:

```bash
kubectl create job report-now --from=cronjob/nightly-report
kubectl wait --for=condition=Complete job/report-now --timeout=120s
kubectl logs job/report-now
```

```text
job.batch/report-now created
job.batch/report-now condition met
Sales report for 2026-12-20 generated at 22:03:11 UTC
```

Wait a little over a minute, then:

```bash
kubectl get cronjob nightly-report
kubectl get jobs
```

```text
NAME             SCHEDULE      TIMEZONE   SUSPEND   ACTIVE   LAST SCHEDULE   AGE
nightly-report   */1 * * * *   Etc/UTC    False     0        29s             80s
NAME                      STATUS     COMPLETIONS   DURATION   AGE
catalog-export            Complete   3/3           20s        2m19s
failing-import            Failed     0/1           119s       119s
nightly-report-29963404   Complete   1/1           5s         29s
report-now                Complete   1/1           5s         80s
```

The scheduled run created `nightly-report-29963404`: CronJobs name each Job after the scheduled time. To stop the
schedule without deleting the CronJob, suspend it:

```bash
kubectl patch cronjob nightly-report -p '{"spec":{"suspend":true}}'
kubectl get cronjob nightly-report
```

```text
cronjob.batch/nightly-report patched
NAME             SCHEDULE      TIMEZONE   SUSPEND   ACTIVE   LAST SCHEDULE   AGE
nightly-report   */1 * * * *   Etc/UTC    True      0        29s             80s
```

In a team, set `suspend: true` in the manifest instead, so Git agrees. Clean up the whole folder:

```bash
kubectl delete -f 02-workloads/02-intermediate/examples/jobs/
kubectl get jobs,pods
```

```text
job.batch "catalog-export" deleted from default namespace
job.batch "failing-import" deleted from default namespace
cronjob.batch "nightly-report" deleted from default namespace
No resources found in default namespace.
```

`report-now` is gone too: a Job created with `--from=cronjob/...` is owned by the CronJob, like the scheduled ones.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--jobs-and-cronjobs).

## Further reading

- [Jobs](https://kubernetes.io/docs/concepts/workloads/controllers/job/), from the official documentation.
- [CronJob](https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/).
