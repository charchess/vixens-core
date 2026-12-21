# Synelia TrueNAS CSI — development appliance contract

Tracked by #204.

## Scope and ownership

This document records the non-Kubernetes TrueNAS development prerequisite for
`core-synelia-dev-csi`. Kubernetes desired state remains owned by this
repository and Argo CD. The TrueNAS portal is an appliance setting, created
through the authenticated TrueNAS API; it is not represented as a Kubernetes
resource and must not be reconstructed by placing an API credential in Git.

The CSI control-plane API remains strict TLS at the URL declared in
`apps/01-storage/synelia-csi/dev/values.yaml`. This document contains no
credentials, tokens, kubeconfigs, or certificate material.

## Network boundary

The TrueNAS development appliance has separate management and storage
interfaces. The iSCSI listener is deliberately bound only to the storage
interface:

```text
portal: 192.168.111.20:3260
service: iscsitarget enabled and Running
```

Do not use `0.0.0.0`, the management address, or an externally routed address
for this portal. The CSI values, StorageClasses, and NetworkPolicy must retain
that exact portal address. The management API hostname is not an iSCSI portal.

TrueNAS requires a portal to exist before the official `truenas-csi` driver
can provision an iSCSI volume. A missing portal manifests as:

```text
failed to resolve iSCSI portal ID: no iSCSI portal listens on 192.168.111.20
```

## Storage contract

- RWX: NFSv4.1, `storage-rwx-{retain,delete}`, `Immediate`.
- RWO: iSCSI ext4, `storage-rwo-{retain,delete}`, `WaitForFirstConsumer`.
- RWO XFS: iSCSI XFS, `storage-rwo-xfs-{retain,delete}`, `WaitForFirstConsumer`.
- Dev capacity adapter: `storage-rwo-sparse-retain` is iSCSI ext4 with the same
  Retain and `WaitForFirstConsumer` lifecycle, but declares `sparse: "true"`.
  It is deliberately dev-only for the 20Gi shared PostgreSQL claim: the small
  development pool has retained non-sparse ZVOL reservations, while the physical
  pool has adequate free space. It does not replace or alter the six canonical
  prod-compatible StorageClasses.
- Driver identity: `synelia.dev.csi.truenas.io`.
- Data sets: `tank/k8s/vixens/nfs` and `tank/k8s/vixens/iscsi`.

## E2E acceptance procedure

Use a unique disposable namespace and the `*-delete` classes. The probe must:

1. create one `ReadWriteMany` NFS claim and one `ReadWriteOnce` iSCSI claim;
2. wait for `.status.phase=Bound` (not a nonexistent PVC `Bound` condition);
3. mount both claims in a scheduled Pod;
4. write and read a distinct file on each mount;
5. delete the namespace and wait for completion;
6. verify the corresponding PVs disappear and TrueNAS retains no matching NFS
   shares, iSCSI extents, or iSCSI targets.

A root-owned fresh iSCSI filesystem can reject an arbitrary non-root probe user.
That is an application security-context or `fsGroup` concern, not evidence of a
CSI transport failure. The storage acceptance probe uses a constrained
root-running container only to prove the filesystem path; production workloads
must declare their intended user/group ownership explicitly.

## Verified development result

The disposable E2E proof created and mounted both protocols, wrote and read
both paths, then completed `Delete` cleanup:

```text
NFS RWX:  Bound → mounted → write/read OK → PV/share removed
 iSCSI RWO: Bound → mounted → write/read OK → PV/extent/target removed
```

Re-run this procedure after a TrueNAS rebuild, a portal/service change, CSI
chart upgrade, Talos iSCSI extension change, or CSI storage contract change.
