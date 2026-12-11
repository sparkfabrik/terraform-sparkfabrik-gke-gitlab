## Why

The module has no input to open the GKE DNS endpoint of its cluster to traffic from outside the VPC. Callers that reach the control plane through that endpoint, for example tools authenticating with Workload Identity Federation, therefore cannot use it.

## What Changes

- New variable `gke_dns_allow_external_traffic` (`bool`, default `null`), passed to the GKE module's `dns_allow_external_traffic`.
- `true` lets clients outside the VPC reach the DNS endpoint, after Google checks the IAM permission `container.clusters.connect`. `null` leaves the cluster setting unchanged, so existing users see no plan change.

## Capabilities

### New Capabilities

- `gke-control-plane-access`: the module input that controls external traffic on the cluster's DNS endpoint.

### Modified Capabilities

None.

## Impact

- `variables.tf`, `main.tf` (`module "gke"`), `README.md` (generated inputs table), `CHANGELOG.md`.
- A minor release (`3.2.0`), tagged by the maintainers after merge.
