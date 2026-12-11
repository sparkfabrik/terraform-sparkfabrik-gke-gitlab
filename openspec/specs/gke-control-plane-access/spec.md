# gke-control-plane-access Specification

## Purpose

How the module controls access to the GKE control plane endpoints of its cluster.

## Requirements

### Requirement: Opt-in external traffic on the DNS endpoint

The module SHALL accept a `gke_dns_allow_external_traffic` input that sets whether the GKE DNS endpoint of the cluster accepts traffic from outside the VPC.

#### Scenario: Input set to true

- **WHEN** a caller sets `gke_dns_allow_external_traffic = true`
- **THEN** the cluster's DNS endpoint accepts external traffic, subject to IAM `container.clusters.connect`

#### Scenario: Input left unset

- **WHEN** a caller does not set `gke_dns_allow_external_traffic`
- **THEN** the module leaves the cluster's DNS endpoint setting unchanged and the caller's plan shows no change to it
