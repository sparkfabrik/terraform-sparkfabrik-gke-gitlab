# Change Log

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](http://keepachangelog.com/) and this
project adheres to [Semantic Versioning](http://semver.org/).

## [4.0.0] - 2026-12-14

### Added

- `gke_enable_secret_sync` variable (default `false`) enabling the GKE Secret Sync add-on, which syncs Secret Manager secrets into Kubernetes Secrets.
- [UPGRADING.md](UPGRADING.md) with the steps to upgrade from 3.x to 4.0.0.

### Changed

- **Breaking:** `hashicorp/google` and `hashicorp/google-beta` provider requirement from `>= 6.38.0, < 7.0.0` to `>= 7.39.0, < 9.0.0`. Update the root module constraints as described in [UPGRADING.md](UPGRADING.md).
- **Breaking:** `hashicorp/kubernetes` provider requirement from `~> 2.10` to `>= 3.0, < 4`. Update the root module constraint as described in [UPGRADING.md](UPGRADING.md).
- `terraform-google-modules/kubernetes-engine` `beta-private-cluster` module from `~> 37.0` to `~> 47.1`.
- `terraform-google-modules/project-factory` `project_services` module from `~> 17.1.0` to `~> 18.4`.
- `terraform-google-modules/cloud-nat` module from `~> 5.4.0` to `~> 7.1`.
- The first apply after the upgrade updates the cluster node service account in place, setting its description and its display name to its account ID. Depending on the inputs it also updates the cluster in place: with `gke_monitoring_enable_managed_prometheus = true` it adds auto-monitoring with scope `NONE`, which keeps auto-monitoring off, and with a `node_pool_auto_config` block it sets an empty `resource_manager_tags` map. The deployment checked with google 7.46.2 had nothing replaced or destroyed.

### Removed

- **Breaking:** `gke_enable_istio_addon` and `gke_istio_auth` variables, because the GKE module no longer supports the Istio add-on. Remove them from the module call, see [UPGRADING.md](UPGRADING.md).

### Fixed

- `gitlab_log_level` accepts its empty default, which keeps the chart's log level. Callers that left it unset no longer fail validation.

## [3.2.0] - 2026-12-14

### Added

- `gke_dns_allow_external_traffic` variable (default `null`) allowing traffic from outside Google Cloud on the DNS-based endpoint of the GKE control plane.

## [3.1.1] - 2026-12-04

### Added

- `redis_maintenance_policy` variable (default `null`) setting the weekly maintenance window of the Memorystore Redis instance.

## [3.1.0] - 2026-11-30

### Changed

- `certmanager_email` is optional (default `null`). It stays required when `gitlab_ingress_configure_certmanager` (which follows `gitlab_enable_certmanager` when `null`) is `true`, or when `gitlab_gateway_api_configure_certmanager` is `true` on `helm_chart_version` 10.0 or later.
- `certmanager-issuer.email` is left out of the Helm values when `certmanager_email` is not set.
- `global.ingress.tls.enabled` follows `gitlab_enable_ingress` instead of always being `true`. With `gitlab_enable_ingress = false` and `global.ingress.configureCertmanager` off, the chart no longer runs the hook Job that creates the self-signed `<release>-wildcard-tls` Secrets. Secrets it already created stay in the cluster.
- The first apply after the upgrade updates the GitLab Helm release for deployments with `gitlab_enable_ingress = false`, also with unchanged inputs. The chart's migrations and shared-secrets Jobs run again.

## [3.0.0] - 2026-11-23

### Added

- `gke_gateway_api_channel` variable (default `null`) setting the GKE Gateway API channel to `CHANNEL_STANDARD` or `CHANNEL_DISABLED`.
- `gke_proxy_only_subnet_cidr` variable (default `null`) creating the regional proxy-only subnet used by the GKE Gateway and GitLab Shell load balancers.
- `gitlab_enable_gateway_certificate` variable (default `false`) enabling the Certificate Manager API and creating one regional certificate and one DNS authorization for each of the GitLab, KAS and registry hosts.
- `gitlab_gateway_certificate_dns_records` output listing the CNAME records the DNS zone owner must create for the certificate.
- `gitlab_gke_gateway` variable (default `null`) exposing GitLab HTTPS through a GKE Gateway of class `gke-l7-regional-external-managed` on the GitLab IP, in front of the chart's Envoy Gateway, with an optional Cloud Armor policy, optional load balancer request logs, a backend timeout (default 3600 seconds) and an Envoy listener mode: `http` for chart 10.3 or later, or `external_tls_termination` for chart 10.6 or later.
- `gitlab_enable_ingress` variable (default `true`) controlling `global.ingress.enabled`.
- `gitlab_ingress_configure_certmanager` variable (default `null`) setting `global.ingress.configureCertmanager`. When `null`, it follows `gitlab_enable_certmanager`.
- `gitlab_enable_shell_load_balancer` variable (default `false`) exposing GitLab Shell on port 22 of the GitLab IP through its own regional external proxy Network Load Balancer. It requires `gke_proxy_only_subnet_cidr`.
- `gitlab_shell_load_balancer_idle_timeout_sec` variable (default `3600`) setting the idle timeout of the GitLab Shell load balancer.
- Envoy Gateway CRDs installed by the module from the configured chart version when `gitlab_enable_gateway_api` and `gitlab_gateway_api_install_envoy` are both `true`. The module never deletes them.
- `gitlab_gateway_api_envoy_replicas` variable (default `null`) setting the number of Envoy proxy replicas of the chart's Envoy Gateway.
- `gitlab_gateway_api_envoy_min_available` variable (default `null`) creating a PodDisruptionBudget for the Envoy proxy.
- `gitlab_ingress_nginx_replicas` variable (default `null`) setting the number of NGINX Ingress controller replicas.
- `gitlab_ingress_nginx_min_available` variable (default `null`) setting `minAvailable` on the NGINX Ingress controller PodDisruptionBudget.
- `alekc/kubectl` provider requirement. Run `terraform init -upgrade` and commit the dependency lock file after upgrading.

### Changed

- Minimum Terraform version from 0.13 to 1.4.
- `hashicorp/helm` provider requirement from `~> 2.5` to `~> 3.3`. Update the root module constraint, convert any `provider "helm"` `kubernetes` block to an attribute, and run `terraform init -upgrade`.
- Envoy Gateway CRDs ownership moves from the GitLab Helm release to Terraform for deployments that already set `gitlab_gateway_api_install_envoy = true`. The release sets `envoy-gateway.crds.enabled = false`.
- `gitlab_gateway_api_install_envoy = true` now requires `gke_gateway_api_channel = "CHANNEL_STANDARD"` and `helm_chart_version` 10.3 or later, and disables the chart's GitLab Shell `TCPRoute`.
- `gitlab_gateway_api_install_envoy = true` installs the Envoy Gateway controller and its CRDs also when `gitlab_enable_gateway_api` is `false`.
- `global.ingress.configureCertmanager` follows `gitlab_enable_certmanager` instead of always being `true`. Deployments that set `gitlab_enable_certmanager = false` and use their own cert-manager must set `gitlab_ingress_configure_certmanager = true`, or the Ingresses switch to self-signed certificates.

## [2.37.0] - 2026-11-11

### Added

- `gitlab_webservice_startup_probe_enabled` variable (default `false`) adding a startup probe to the GitLab webservice container.
- `gitlab_webservice_startup_probe_period_seconds` variable (default `10`) setting the period of the webservice startup probe.
- `gitlab_webservice_startup_probe_timeout_seconds` variable (default `5`) setting the timeout of the webservice startup probe.
- `gitlab_webservice_startup_probe_failure_threshold` variable (default `30`) setting the failure threshold of the webservice startup probe.
- `gitlab_webservice_request_cpu` variable (default `null`) setting the CPU request of the GitLab webservice container.
- `gitlab_webservice_request_mem` variable (default `null`) setting the memory request of the GitLab webservice container.
- `gitlab_hpa_behavior_webservice` variable (default `null`) setting the scaling behavior of the GitLab webservice HPA.
- `gitlab_sidekiq_request_cpu` variable (default `null`) setting the CPU request of the GitLab Sidekiq container.
- `gitlab_sidekiq_request_mem` variable (default `null`) setting the memory request of the GitLab Sidekiq container.
- `gitlab_hpa_behavior_sidekiq` variable (default `null`) setting the scaling behavior of the GitLab Sidekiq HPA.
- `gitlab_kas_request_cpu` variable (default `null`) setting the CPU request of the GitLab KAS container.
- `gitlab_kas_request_mem` variable (default `null`) setting the memory request of the GitLab KAS container.
- `gitlab_hpa_behavior_kas` variable (default `null`) setting the scaling behavior of the GitLab KAS HPA.
- `gitlab_shell_request_cpu` variable (default `null`) setting the CPU request of the GitLab Shell container.
- `gitlab_shell_request_mem` variable (default `null`) setting the memory request of the GitLab Shell container.
- `gitlab_hpa_behavior_shell` variable (default `null`) setting the scaling behavior of the GitLab Shell HPA.
- `gitlab_registry_request_cpu` variable (default `null`) setting the CPU request of the GitLab Registry container.
- `gitlab_registry_request_mem` variable (default `null`) setting the memory request of the GitLab Registry container.
- `gitlab_hpa_behavior_registry` variable (default `null`) setting the scaling behavior of the GitLab Registry HPA.

## [2.36.0] - 2026-09-17

### Added

- `redis_version` variable (default `REDIS_7_0`) setting the Memorystore Redis version. The instance previously kept the version Memorystore assigned at creation, and GitLab requires Redis 7.0 or later. Deployments that do not set the variable are upgraded in place on the next apply, which fails the instance over.
- `gitlab_enable_gateway_api`, `gitlab_gateway_api_install_envoy` and `gitlab_gateway_api_configure_certmanager` variables (all default `false`) controlling `global.gatewayApi`. Helm chart 10.0 enables the Gateway API with Envoy Gateway and disables the NGINX Ingress by default, so the defaults keep an upgrade to chart 10 serving traffic through the NGINX Ingress.

### Changed

- `postgresql_version` default from `POSTGRES_12` to `POSTGRES_16`. `POSTGRES_12` has not matched a supported GitLab since GitLab 15, so a deployment on defaults built a database GitLab refuses to start against. Deployments that do not set the variable and still run PostgreSQL 12 are upgraded in place on the next apply, which cannot be undone.
- `terraform-google-modules/cloud-nat/google` to `~> 5.4.0`.
- tflint to v0.64.0 and the tflint google ruleset to 0.39.0.

### Fixed

- Declare a version constraint for the `time` provider in `required_providers`. The module uses `time_sleep` without declaring the provider.
- Set `certmanager.config.enableGatewayAPI` from `gitlab_enable_gateway_api`. Helm chart 10.0 and later default it to `true`, which makes cert-manager require the Gateway API CRDs at startup and crash when they are absent.

## [2.35.1] - 2026-07-28

### Fixed

- Stop the `secret_manager` submodule data source reads from being deferred to apply time. The five `gitlab_*_pass` module calls no longer carry a module level `depends_on` on `kubernetes_namespace.gitlab_namespace`, and instead take the namespace as a resource attribute so only `kubernetes_secret.k8s_secret` inherits the dependency. Previously any pending change inside `module.gke` made the four `google_secret_manager_secret_version` reads unknown at plan time, which in turn planned the `kubernetes_secret` payloads and `google_sql_user.gitlab.password` as changing on every cluster or node pool change.

## [2.35.0] - 2026-07-28

### Added

- `gke_enable_private_nodes` variable (default `true`) controlling whether cluster nodes are private (internal IP only) by default.
- `gke_node_pool_enable_private_nodes` variable (default `null`) overriding `enable_private_nodes` for the default GitLab node pool; set to `false` for a node pool with ephemeral (public) external IPs.
- `enable_private_nodes` key support per pool in `gke_additional_node_pools`, allowing individual node pools to be public or private.
- `gke_master_ipv4_cidr_block` variable (default `null`) passing the control-plane (hosted master) CIDR to the GKE module, so the master-webhook firewall rule sources from the control-plane range on private clusters.

### Changed

- Bump `terraform-google-modules/kubernetes-engine` GKE module from `~> 34.0.0` to `~> 37.0`.
- Raise the `google` and `google-beta` provider floor to `>= 6.38.0` (still `< 7.0.0`), required by the GKE module bump.
- Replace the removed Cloud SQL `require_ssl = true` argument with `ssl_mode = "TRUSTED_CLIENT_CERTIFICATE_REQUIRED"`, required by the `google` 6.x provider. This is the documented equivalent of `require_ssl = true`, so the database keeps requiring encrypted connections with valid client certificates.

## [2.34.2] - 2026-07-01

### Fixed

- Fix - refs https://gitlab.sparkfabrik.com/sparkfabrik-innovation-team/board/-/work_items/4574: make the gitlab-exporter database probes actually connect over mTLS, fixing two defects in the 2.34.1 attempt. First, mounting the client certificate at `/etc/gitlab/postgres/ssl` nested it inside the chart's read-only `/etc/gitlab` mount (the `gitlab-exporter-secrets` emptyDir), so kubelet could not create the mountpoint and the container crash-looped with "read-only file system"; the certificate is now mounted at the non-nested `/etc/postgresql/ssl`. Second, the chart's shared `postgresql-ssl-secrets` volume renders the private key as mode 0660 (group write), which libpq rejects ("private key file has group or world access"), so the exporter now uses its own volume built from the mTLS secret with `defaultMode: 0440` (group read only), which libpq accepts and the uid/gid 1000 process can read. The exporter's `PGSSLCERT`, `PGSSLKEY`, and `PGSSLROOTCERT` point at the new path, overriding the `global.extraEnv` defaults that target `/etc/gitlab/postgres/ssl` for the Rails apps. Verified live: with these changes the exporter starts and the database probers connect to Cloud SQL over mTLS with no `pg_hba` or private-key permission error.

## [2.34.1] - 2026-07-01

### Fixed

- Fix - refs https://gitlab.sparkfabrik.com/sparkfabrik-innovation-team/board/-/work_items/4574: enable SSL (mTLS) for the gitlab-exporter database connection. Mount the `postgresql-ssl-secrets` volume into the exporter's main container at `/etc/gitlab/postgres/ssl` and set `PGSSLMODE=verify-ca`, so its Postgres probes work against a Cloud SQL instance that requires a client certificate. Only applied when the exporter is enabled (`gitab_enable_prom_exporter`).

## [2.34.0] - 2026-06-30

### Fixed

- Fix - refs sparkfabrik-innovation-team/board#4565: keep `SYSTEM_COMPONENTS` monitoring when enabling managed Prometheus. Enabling `gke_monitoring_enable_managed_prometheus` activates the cluster `monitoring_config` block, whose `enable_components` defaults to empty and previously dropped GKE system metrics. A new `gke_monitoring_enabled_components` variable (default `["SYSTEM_COMPONENTS"]`) is now applied so system metrics are retained.

## [2.33.0] - 2026-06-30

### Changed

- Feature - refs sparkfabrik-innovation-team/board#4564: add `gke_monitoring_enable_managed_prometheus` variable to enable Google Managed Service for Prometheus managed collection on the cluster.
- Feature - refs platform/#2564: add `ssl-reject-handshake` nginx ingress configuration option.

## [0.5.2](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/compare/v0.5.1...v0.5.2) (2021-04-23)

### Bug Fixes

- update project services to 10.x ([#79](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/79)) ([0900ee8](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/0900ee8faf89a5091bcdc59ede2f6774d370001e))

## [0.5.1](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/compare/v0.5.0...v0.5.1) (2021-04-05)

### Bug Fixes

- Allow cleanup of buckets even if there are objects in them ([#72](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/72)) ([cad73dd](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/cad73ddda1e69504ac51fa757cd1bc95621c0645))

## [0.5.0](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/compare/v0.4.0...v0.5.0) (2021-03-22)

### ⚠ BREAKING CHANGES

- add Terraform 0.13 constraint and module attribution (#73)

### Features

- add Terraform 0.13 constraint and module attribution ([#73](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/73)) ([14b9e72](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/14b9e7212f36a8a96e8c76108343364f0914df56))

### Bug Fixes

- Dependency fixes for the Kubernetes resources ([#65](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/65)) ([802759d](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/802759d8cbac136b62ba027c3542c04991a84851))
- Update so we don't rebuild the domain used for output.gitlab_url ([#62](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/62)) ([5248208](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/52482084dc445525d48fbd737764822a9d69b172))
- Updating the project services and gke module versions. ([#61](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/61)) ([5e2f645](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/5e2f64573419dd31bf246c9fb90ff7f33d194a8e))
- Upgrade minimum Google provider version to 3.39.0 ([#64](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/64)) ([1ed4fd4](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/1ed4fd49075978dbb97683b7e534defcc2200956))

## [0.4.0](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/compare/v0.3.1...v0.4.0) (2020-08-28)

### Features

- Broaden oauth scope to cloud-platform ([#56](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/56)) ([6eea966](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/6eea966f4ea4d5de2b5570f908ec756361ef8bcd))

### [0.3.1](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/compare/v0.3.0...v0.3.1) (2020-08-13)

### Bug Fixes

- Fixed typo in values.yaml.tpl which prevented cache from working on GCS. ([#52](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/52)) ([ba4d0df](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/ba4d0df929627c75d76d7da1ad33f165b7d1a8a9))
- Update to enable working with v4.2.4 of GitLab Helm Chart ([#55](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/55)) ([8dfded6](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/8dfded6d6c9fd507740ce3968614f46fa10e4454))

## [0.3.0](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/compare/v0.2.0...v0.3.0) (2020-07-16)

### Features

- Expose the K8s cluster info as outputs ([#50](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/50)) ([1ea4e88](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/1ea4e882d13b800ca213b89a27a134efc28d4afe))

## [0.2.0](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/compare/v0.1.1...v0.2.0) (2020-06-27)

### Features

- Optionally add random prefix to csql db instance ([#47](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/47)) ([8edb48c](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/8edb48ce868f0ca9374213aae767a363f03474a7))

### Bug Fixes

- Switch to helm3 and add tests ([#46](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/46)) ([6f4b9f7](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/6f4b9f745c3f5a51e018b47d1ade7f9d32c36630))
- terraform fmt, and fixing tf 0.12 warnings ([#42](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/issues/42)) ([c3dd306](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/c3dd306bb46ed92cfac24be0ad7e680ae769f6dd))

### [0.1.1](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/compare/v0.1.0...v0.1.1) (2020-05-20)

### Bug Fixes

- Switch to using module for service activation and ensure ordering. ([ef2a316](https://www.github.com/terraform-google-modules/terraform-google-gke-gitlab/commit/ef2a3166a2746e6544c3c33f5aba7a19d5034765))

## [v0.1.0](https://github.com/terraform-google-modules/terraform-google-gke-gitlab/releases/tag/v0.1.0) - 2020-05-15

This is the initial module release.

[4.0.0]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v3.2.0...v4.0.0
[3.2.0]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v3.1.1...v3.2.0
[3.1.1]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v3.1.0...v3.1.1
[3.1.0]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v3.0.0...v3.1.0
[3.0.0]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v2.37.0...v3.0.0
[2.37.0]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v2.36.0...v2.37.0
[2.36.0]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v2.35.1...v2.36.0
[2.35.1]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v2.35.0...v2.35.1
[2.35.0]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v2.34.2...v2.35.0
[2.34.2]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v2.34.1...v2.34.2
[2.34.1]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v2.34.0...v2.34.1
[2.34.0]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v2.33.0...v2.34.0
[2.33.0]: https://github.com/sparkfabrik/terraform-sparkfabrik-gke-gitlab/compare/v2.32.0...v2.33.0
