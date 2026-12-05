# vixens-core

Core platform contracts: network, storage, certificates, secrets, ingress and policy primitives.

## Scope and ownership

This repository supplies the Kubernetes layer above the Terraform/Talos bootstrap supplied by `terravixens`.

- **TerraVixens provides:** a ready Kubernetes API, Cilium, CoreDNS forwarding, the four development StorageClasses, a dev OpenBao bootstrap token, and the root Argo CD Application pointing at `argocd/overlays/dev`.
- **Core provides:** Argo CD child Applications and Core-owned runtime contracts: namespaces, ingress, certificates, External Secrets consumers, monitoring, storage consumers and network policies.
- **Upper layers consume:** the Core contracts; product, personal and Fabric workloads are not deployed by this dev Core composition.

Every migrated child Application has a `core-` identity. Desired state contains no credentials, kubeconfigs, Terraform state, or runtime Secret values.

## Development platform contract

A successful fresh dev bootstrap provides the following observable interfaces to upper layers:

- Kubernetes API ready; one Talos control-plane node Ready.
- Cilium networking and a `core-traefik` IngressClass.
- Traefik dev is a **V3 canary** (`v3.8.0`); production remains pinned to its V2 chart and values.
- Cilium LoadBalancer Service address `192.168.208.70` is published by Traefik onto Core Ingress status.
- Argo CD root and all Core child Applications converge to `Synced/Healthy`.
- StorageClasses: `storage-rwo-delete`, `storage-rwo-retain`, `storage-rwx-delete`, `storage-rwx-retain`.
- cert-manager obtains dev certificates through DNS-01 Gandi; the Gandi credential is consumed from OpenBao dev through External Secrets and is never stored in Git.
- VictoriaMetrics stack is ready: VMSingle, VMAgent, VMAlert and VMAlertmanager. Dev Alertmanager evaluates alerts with a `blackhole` receiver and sends no external notifications.

### Ingress contract

Core dev Ingresses must use `ingressClassName: core-traefik`. The Helm release name determines this class; `traefik` is not a valid dev class name. A valid Ingress must expose the LoadBalancer status `192.168.208.70`; this status is part of the Argo health contract.

### Fresh-bootstrap acceptance gate

After `terraform destroy` followed by `terraform apply` in the dev root, the acceptance gate is:

```text
Kubernetes /readyz = ok
Talos node          = Ready
Argo root           = Synced / Healthy
Core applications   = 17/17 Synced / Healthy
ArgoCD Ingresses    = class core-traefik, LB 192.168.208.70
```

## Safe teardown contract

Before a dev destroy removes the Argo namespace, Terraform requests deletion of Argo Applications, waits for normal finalization, and releases only residual Application finalizers in the explicitly destructive dev path. It verifies that no Applications remain before Terraform tears down CRDs, namespace and VM. This avoids a namespace stuck in `Terminating` because its controllers disappeared before their finalizers completed.

## Production boundary

No production runtime change is implied by the dev contracts above. In particular, the Traefik V3 canary, `core-traefik` dev IngressClass, dev Gandi/OpenBao material and Alertmanager blackhole behavior are dev-only. Production promotion requires its own reviewed release and runtime qualification.

## CI and delivery

Changes follow Issue → branch → PR → required CI → merge. A passing repository check validates desired state only; it is not proof of runtime convergence. Runtime qualification uses the observable acceptance gate above.
