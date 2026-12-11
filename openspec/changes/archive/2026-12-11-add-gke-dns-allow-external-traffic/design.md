## Context

`module "gke"` in `main.tf` uses `terraform-google-modules/kubernetes-engine/google//modules/beta-private-cluster` `~> 37.0`. That module has had a `dns_allow_external_traffic` input (`bool`, default `null`) since `v37.0.0`. When it is not `null` the module writes `control_plane_endpoints_config.dns_endpoint_config.allow_external_traffic`; when it is `null` the block is left out and GKE keeps its current value.

## Goals / Non-Goals

**Goals:** expose the DNS endpoint setting as an opt-in input with no plan change for anyone who does not set it.

**Non-Goals:** inputs for authorized networks, the private endpoint or `dns_enable_k8s_tokens_via_dns`; tagging the release.

## Decisions

1. **Name the variable `gke_dns_allow_external_traffic`.** The `gke_` prefix matches the other cluster inputs (`gke_enable_private_nodes`, `gke_gateway_api_channel`), and the rest matches the upstream input it feeds.
2. **Type `bool`, default `null`, no validation.** `null` keeps today's behaviour for every existing caller, the same pattern as `gke_gateway_api_channel`. Description: `Whether clients outside the VPC can reach the GKE DNS endpoint of the control plane. IAM container.clusters.connect still applies, and Kubernetes tokens stay rejected there. Default to null, which leaves the cluster setting unchanged.`
3. **Pass it straight through** as `dns_allow_external_traffic = var.gke_dns_allow_external_traffic` in `module "gke"`, next to `enable_private_nodes`.
4. **Do not expose `dns_enable_k8s_tokens_via_dns`.** Its default keeps Kubernetes tokens off the DNS endpoint, which is the property that makes the endpoint safe to open.
5. **No new `terraform test` run.** The tests replace `module.gke` with `override_module`, so no run can observe an input passed to it. The existing suite must stay green, and `terraform validate` proves the wiring.

**Rejected:** adding the authorized-networks input in the same release. It changes who can reach the IP endpoint, which is a separate decision for each caller.

## Risks / Trade-offs

- **The upstream input is missing or named differently at the resolved `~> 37.0` version**: `terraform validate` fails with an unsupported argument. Stop and report the resolved version; do not bump the upstream module.
- **`terraform test` fails on something unrelated to this input**: report the failing run and its message; do not change other tests.
