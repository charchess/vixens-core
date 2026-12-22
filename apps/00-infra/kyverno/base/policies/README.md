# Kyverno policy exceptions

## CNPG sizing at Pod admission

`Sizing V2 Mutation` normally derives a container's resources from the
Pod-level label `vixens.io/sizing.<container-name>`. A container with no such
label receives the narrow unlabeled-sidecar default.

CloudNativePG (CNPG) has a specific admission-order limitation: a `Cluster`'s
`spec.inheritedMetadata.labels` are propagated to the generated database Pod
only after the Pod has passed Kyverno's `CREATE` admission mutation. Therefore,
the normal label contract cannot size the initial `postgres` container even
when the final Pod later displays `vixens.io/sizing.postgres`.

The `immich-cnpg-postgres-sizing` rule in `sizing-v2-mutate` is an explicit,
exceptional bridge for this ordering mismatch. Its exact scope is:

- namespace: `immich`
- Pod label: `cnpg.io/cluster=immich-database`
- container: `postgres`
- request: `200m` CPU and `2Gi` memory
- limit: `2000m` CPU and `4Gi` memory

It must not be generalized to all CNPG clusters or used as an application
sizing mechanism. Ordinary workloads—and CNPG workloads whose labels are
present before admission—must continue to use the standard `vixens.io/sizing.*`
contract.

### Retirement condition

Remove this exception only after verifying that the chosen CNPG release emits
the per-container sizing label on the initial Pod admission request, or after
the platform provides an equivalent generic CNPG-aware sizing adapter. Before
removal, test a freshly created `immich-database` Pod and confirm Kyverno
applies the intended resources at admission without this rule.
