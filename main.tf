# Copyright 2018 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

provider "google" {
  project = var.project_id
}

provider "google-beta" {
  project = var.project_id
}

# google_client_config and kubernetes provider must be explicitly specified like the following.
data "google_client_config" "default" {}

provider "helm" {
  kubernetes = {
    host                   = "https://${module.gke.endpoint}"
    token                  = data.google_client_config.default.access_token
    cluster_ca_certificate = base64decode(module.gke.ca_certificate)
  }
}

provider "kubernetes" {
  host                   = "https://${module.gke.endpoint}"
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(module.gke.ca_certificate)
}

provider "kubectl" {
  host                   = "https://${module.gke.endpoint}"
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(module.gke.ca_certificate)
  load_config_file       = false
}

locals {
  # Postgres DB Name
  gitlab_db_name = var.postgresql_db_random_suffix ? "${var.gitlab_db_name}-${random_id.postgres_suffix[0].hex}" : var.gitlab_db_name

  buckets = [
    "artifacts",
    "runner-cache",
    "backups",
    "dependency-proxy",
    "external-diffs",
    "git-lfs",
    "packages",
    "registry",
    "pseudo",
    "terraform-state",
    "tmp-backups",
    "uploads"
  ]

  subnet_name_pod_cidr     = "gitlab-cluster-pod-cidr"
  subnet_name_service_cidr = "gitlab-cluster-service-cidr"
}

resource "random_id" "postgres_suffix" {
  count       = var.postgresql_db_random_suffix ? 1 : 0
  byte_length = 4
}

# Services
module "project_services" {
  source  = "terraform-google-modules/project-factory/google//modules/project_services"
  version = "~> 17.1.0"

  project_id                  = var.project_id
  disable_services_on_destroy = false

  activate_apis = concat([
    "compute.googleapis.com",
    "container.googleapis.com",
    "servicenetworking.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "redis.googleapis.com",
    "secretmanager.googleapis.com",
    "containerfilesystem.googleapis.com",
    "storagetransfer.googleapis.com",
    "storage.googleapis.com",
  ], var.gitlab_enable_gateway_certificate ? ["certificatemanager.googleapis.com"] : [])
}

# GCS Service Account
resource "google_service_account" "gitlab_gcs" {
  project      = var.project_id
  account_id   = "gitlab-gcs"
  display_name = "GitLab Cloud Storage"
}

resource "google_service_account_key" "gitlab_gcs" {
  service_account_id = google_service_account.gitlab_gcs.name
}

# Networking
resource "google_compute_network" "gitlab" {
  name                    = "gitlab"
  project                 = module.project_services.project_id
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnetwork" {
  name                     = "gitlab"
  ip_cidr_range            = var.gke_nodes_subnet_cidr
  region                   = var.region
  network                  = google_compute_network.gitlab.self_link
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = local.subnet_name_pod_cidr
    ip_cidr_range = var.gke_pods_subnet_cidr
  }

  secondary_ip_range {
    range_name    = local.subnet_name_service_cidr
    ip_cidr_range = var.gke_services_subnet_cidr
  }
}

resource "google_compute_address" "gitlab" {
  name         = "gitlab"
  region       = var.region
  address_type = "EXTERNAL"
  description  = "Gitlab Ingress IP"
  depends_on   = [module.project_services.project_id]
  count        = var.gitlab_address_name == "" ? 1 : 0
}

resource "random_id" "cloudnat_suffix" {
  byte_length = 4
}

module "cloud_nat" {
  source        = "terraform-google-modules/cloud-nat/google"
  version       = "~> 5.4.0"
  project_id    = var.project_id
  region        = var.region
  router        = format("%s-router", var.project_id)
  name          = "${var.project_id}-cloud-nat-${random_id.cloudnat_suffix.hex}"
  network       = google_compute_network.gitlab.self_link
  create_router = true
  # We force the endpoint independent mapping to false as described in this issue:
  # https://github.com/hashicorp/terraform-provider-google/issues/10609
  enable_endpoint_independent_mapping = var.cloud_nat_endpoint_independent_mapping
  enable_dynamic_port_allocation      = var.cloud_nat_dynamic_port_allocation
  min_ports_per_vm                    = var.cloud_nat_min_ports_per_vm
  max_ports_per_vm                    = var.cloud_nat_max_ports_per_vm
  log_config_enable                   = var.cloud_nat_log_config_enable
  log_config_filter                   = var.cloud_nat_log_config_filter
}

# Database
resource "google_compute_global_address" "gitlab_sql" {
  provider      = google-beta
  project       = var.project_id
  name          = "gitlab-sql"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  network       = google_compute_network.gitlab.self_link
  address       = "10.1.0.0"
  prefix_length = 16
}

resource "google_service_networking_connection" "private_vpc_connection" {
  provider                = google-beta
  network                 = google_compute_network.gitlab.self_link
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.gitlab_sql.name]
  depends_on              = [module.project_services.project_id]
}

resource "google_sql_database_instance" "gitlab_db" {
  depends_on          = [google_service_networking_connection.private_vpc_connection]
  name                = local.gitlab_db_name
  region              = var.region
  database_version    = var.postgresql_version
  deletion_protection = var.postgresql_del_protection

  settings {
    tier                        = var.postgresql_tier
    availability_type           = var.postgresql_availability_type
    disk_size                   = var.postgresql_disk_size
    disk_type                   = var.postgresql_disk_type
    disk_autoresize             = true
    user_labels                 = var.gke_cluster_resource_labels
    deletion_protection_enabled = var.postgresql_del_protection

    ip_configuration {
      ipv4_enabled    = "false"
      private_network = google_compute_network.gitlab.self_link
      ssl_mode        = "TRUSTED_CLIENT_CERTIFICATE_REQUIRED"
    }

    dynamic "database_flags" {
      for_each = var.postgresql_database_flags
      content {
        name  = lookup(database_flags.value, "name", null)
        value = lookup(database_flags.value, "value", null)
      }
    }

    insights_config {
      query_insights_enabled = false
    }

    backup_configuration {
      enabled    = var.postgresql_enable_backup
      start_time = var.postgresql_backup_start_time
      # Enable/Disable Point in Time Recovery according to Postgresql Backup
      point_in_time_recovery_enabled = var.postgresql_enable_backup
      backup_retention_settings {
        retained_backups = var.postgresql_backup_retained_count
      }
    }

    maintenance_window {
      day          = 7
      hour         = 2
      update_track = "stable"
    }
  }
}

resource "google_sql_ssl_cert" "postgres_client_cert" {
  common_name = "gitlab.${var.domain}"
  instance    = google_sql_database_instance.gitlab_db.name
  project     = var.project_id
}

resource "google_sql_user" "gitlab" {
  name     = "gitlab"
  instance = google_sql_database_instance.gitlab_db.name
  password = module.gitlab_db_pass.secret_value
}

resource "google_sql_database" "gitlabhq_production" {
  name     = "gitlabhq_production"
  instance = google_sql_database_instance.gitlab_db.name
}

# Redis
resource "google_redis_instance" "gitlab" {
  display_name       = "GitLab Redis"
  name               = "gitlab"
  tier               = var.redis_tier
  redis_version      = var.redis_version
  memory_size_gb     = var.redis_size
  region             = var.region
  authorized_network = google_compute_network.gitlab.self_link
  redis_configs = {
    "maxmemory-gb" = var.redis_maxmemory_gb
  }

  dynamic "maintenance_policy" {
    for_each = var.redis_maintenance_policy == null ? [] : [var.redis_maintenance_policy]
    content {
      weekly_maintenance_window {
        day = maintenance_policy.value.day
        start_time {
          hours   = maintenance_policy.value.start_time.hours
          minutes = maintenance_policy.value.start_time.minutes
          seconds = maintenance_policy.value.start_time.seconds
          nanos   = maintenance_policy.value.start_time.nanos
        }
      }
    }
  }

  depends_on = [module.project_services.project_id]
}

# Cloud Storage
resource "random_string" "random_suffix" {
  length  = 4
  upper   = "false"
  lower   = "true"
  numeric = "false"
  special = "false"
}

resource "google_storage_bucket" "gitlab_bucket" {
  for_each = toset(local.buckets)

  name          = "${var.project_id}-gitlab-${each.value}-${random_string.random_suffix.result}"
  location      = var.region
  storage_class = var.gcs_bucket_storage_class
  force_destroy = var.gcs_bucket_allow_force_destroy
  labels        = var.gke_cluster_resource_labels

  versioning {
    enabled = var.gcs_bucket_versioning
  }
  dynamic "lifecycle_rule" {
    for_each = var.gcs_bucket_versioning == true ? [1] : []
    content {
      action {
        type = "Delete"
      }
      condition {
        num_newer_versions = var.gcs_bucket_num_newer_version
      }
    }
  }
  dynamic "lifecycle_rule" {
    for_each = var.gcs_bucket_versioning == true ? [1] : []
    content {
      action {
        type = "Delete"
      }
      condition {
        days_since_noncurrent_time = var.gcs_bucket_versioned_files_duration
      }
    }
  }
  dynamic "lifecycle_rule" {
    for_each = var.gcs_bucket_enable_backup_lifecycle_rule == true && each.value == "backups" ? [1] : []
    content {
      action {
        type          = "SetStorageClass"
        storage_class = var.gcs_bucket_target_storage_class
      }
      condition {
        age                   = var.gcs_bucket_age_backup_sc_change
        matches_storage_class = [var.gcs_bucket_storage_class]
      }
    }
  }
  dynamic "lifecycle_rule" {
    for_each = var.gcs_bucket_enable_backup_lifecycle_rule == true && each.value == "backups" ? [1] : []
    content {
      action {
        type = "Delete"
      }
      condition {
        age                   = var.gcs_bucket_backup_duration
        matches_storage_class = [var.gcs_bucket_target_storage_class]
      }
    }
  }
  dynamic "soft_delete_policy" {
    for_each = var.gcs_bucket_soft_delete_retention == 0 || (var.gcs_bucket_soft_delete_retention >= 604800 && var.gcs_bucket_soft_delete_retention <= 7776000) ? [1] : []
    content {
      retention_duration_seconds = var.gcs_bucket_soft_delete_retention
    }
  }
}

resource "google_storage_bucket_iam_binding" "gitlab_bucket_iam_binding_admin" {
  for_each = google_storage_bucket.gitlab_bucket
  bucket   = each.value.name
  role     = "roles/storage.objectAdmin"
  members = [
    "serviceAccount:${google_service_account.gitlab_gcs.email}"
  ]
}

# GKE Cluster
module "gke" {
  source  = "terraform-google-modules/kubernetes-engine/google//modules/beta-private-cluster"
  version = "~> 37.0"

  # Create an implicit dependency on service activation
  project_id = module.project_services.project_id

  name               = "gitlab"
  region             = var.region
  regional           = true
  kubernetes_version = var.gke_version

  network                           = google_compute_network.gitlab.name
  subnetwork                        = google_compute_subnetwork.subnetwork.name
  ip_range_pods                     = local.subnet_name_pod_cidr
  ip_range_services                 = local.subnet_name_service_cidr
  add_master_webhook_firewall_rules = var.gke_add_master_webhook_firewall_rules
  enable_private_endpoint           = false
  enable_private_nodes              = var.gke_enable_private_nodes
  dns_allow_external_traffic        = var.gke_dns_allow_external_traffic
  master_ipv4_cidr_block            = var.gke_master_ipv4_cidr_block
  release_channel                   = "STABLE"
  gateway_api_channel               = var.gke_gateway_api_channel
  maintenance_start_time            = var.gke_maintenance_start_time
  maintenance_end_time              = var.gke_maintenance_end_time
  maintenance_recurrence            = var.gke_maintenance_recurrence
  network_policy                    = false
  enable_shielded_nodes             = true
  dns_cache                         = true

  remove_default_node_pool = true

  # Kube-proxy - eBPF setting
  datapath_provider = var.gke_datapath
  # Google Group for RBAC
  authenticator_security_group = var.gke_google_group_rbac_mail
  # Backup for GKE
  gke_backup_agent_config = var.gke_enable_backup_agent
  # Istio
  istio      = var.gke_enable_istio_addon
  istio_auth = var.gke_istio_auth

  cluster_autoscaling = var.gke_cluster_autoscaling

  # Google Managed Service for Prometheus (managed collection).
  # Enabling managed collection activates the cluster monitoring_config block,
  # whose enable_components defaults to empty. Set the components explicitly so
  # GKE system metrics are retained instead of being dropped.
  monitoring_enable_managed_prometheus = var.gke_monitoring_enable_managed_prometheus
  monitoring_enabled_components        = var.gke_monitoring_enable_managed_prometheus ? var.gke_monitoring_enabled_components : []

  node_pools = concat(
    [
      {
        name                       = var.gke_node_pool_name
        description                = var.gke_node_pool_description
        machine_type               = var.gke_machine_type
        node_count                 = var.gke_node_count
        min_count                  = var.gke_min_node_count
        max_count                  = var.gke_max_node_count
        disk_size_gb               = var.gke_disk_size_gb
        disk_type                  = var.gke_disk_type
        image_type                 = var.gke_image_type
        auto_repair                = var.gke_auto_repair
        auto_upgrade               = var.gke_auto_upgrade
        cloudrun                   = var.gke_enable_cloudrun
        enable_pod_security_policy = var.gke_enable_pod_security_policy
        preemptible                = var.gke_preemptible
        autoscaling                = var.gke_auto_scaling
        location_policy            = var.gke_location_policy
        enable_private_nodes       = coalesce(var.gke_node_pool_enable_private_nodes, var.gke_enable_private_nodes)

        #Image Streaming
        enable_gcfs = var.gke_enable_image_stream
      },
    ],
    var.gke_additional_node_pools
  )

  gce_pd_csi_driver = var.gke_gce_pd_csi_driver

  cluster_resource_labels = var.gke_cluster_resource_labels

  node_pools_taints = var.gke_node_pools_taints
  node_pools_labels = var.gke_node_pools_labels
  node_pools_oauth_scopes = {
    all = ["https://www.googleapis.com/auth/cloud-platform"]
  }
}

# Fix Cilium warning message about patching the nodes
# https://github.com/cilium/cilium/issues/19816#issuecomment-1144551910
resource "kubernetes_cluster_role_binding" "cilium_node_patcher" {
  metadata {
    name = "cilium-node-patcher"
  }
  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "system:node"
  }
  subject {
    api_group = ""
    kind      = "ServiceAccount"
    name      = "cilium"
    namespace = "kube-system"
  }

  depends_on = [
    module.gke
  ]
}

resource "kubernetes_namespace" "gitlab_namespace" {
  metadata {
    name = var.gitlab_namespace
  }
  depends_on = [time_sleep.sleep_for_cluster_fix_helm_6361]
}

resource "kubernetes_storage_class" "storage_class" {
  metadata {
    name = var.gke_storage_class
  }
  reclaim_policy      = var.gke_storage_class_reclaim_policy
  storage_provisioner = "kubernetes.io/gce-pd"
  parameters = {
    type             = var.gke_storage_class
    replication-type = var.gke_disk_replication
  }
  depends_on = [time_sleep.sleep_for_cluster_fix_helm_6361]
}

# Secret for Postgres DB Pass
module "gitlab_db_pass" {
  source          = "./modules/secret_manager"
  project         = var.project_id
  region          = var.region
  secret_id       = var.gcp_existing_db_secret_name
  k8s_namespace   = kubernetes_namespace.gitlab_namespace.metadata[0].name
  k8s_secret_name = "gitlab-postgres-secret"
  k8s_secret_key  = "password"
}

# Secret for External Object Storage (LFS, Artifacts, Uploads, etc..)
resource "kubernetes_secret" "gitlab_rails_storage" {
  metadata {
    name      = "gitlab-rails-storage"
    namespace = var.gitlab_namespace
  }

  data = {
    connection = <<EOT
provider: Google
google_project: ${var.project_id}
google_json_key_string: '${base64decode(google_service_account_key.gitlab_gcs.private_key)}'
EOT
  }

  depends_on = [kubernetes_namespace.gitlab_namespace]
}

# Secret for Docker Registry on External Object Storage
resource "kubernetes_secret" "gitlab_registry_storage" {
  metadata {
    name      = "gitlab-registry-storage"
    namespace = var.gitlab_namespace
  }

  data = {
    "gcs.json" = <<EOT
${base64decode(google_service_account_key.gitlab_gcs.private_key)}
EOT
    storage    = <<EOT
gcs:
  bucket: ${google_storage_bucket.gitlab_bucket["registry"].name}
  keyfile: /etc/docker/registry/storage/gcs.json
EOT
  }

  depends_on = [kubernetes_namespace.gitlab_namespace]
}

# Secret for Buckup and Runner Cache on External Object Storage
resource "kubernetes_secret" "gitlab_gcs_credentials" {
  metadata {
    name      = "google-application-credentials"
    namespace = var.gitlab_namespace
  }

  data = {
    gcs-application-credentials-file = base64decode(google_service_account_key.gitlab_gcs.private_key)
  }
  depends_on = [kubernetes_namespace.gitlab_namespace]
}

#Secret for Mutual TLS Postgres Implementation
resource "kubernetes_secret" "postgresql_mtls_secret" {
  metadata {
    name      = "gitlab-postgres-mtls"
    namespace = var.gitlab_namespace
  }

  data = {
    cert           = google_sql_ssl_cert.postgres_client_cert.cert
    private_key    = google_sql_ssl_cert.postgres_client_cert.private_key
    server_ca_cert = google_sql_ssl_cert.postgres_client_cert.server_ca_cert
  }
  depends_on = [kubernetes_namespace.gitlab_namespace]
}

#Secret for SMTP Pass
module "gitlab_smtp_pass" {
  source          = "./modules/secret_manager"
  project         = var.project_id
  region          = var.region
  secret_id       = var.gcp_existing_smtp_secret_name
  k8s_namespace   = kubernetes_namespace.gitlab_namespace.metadata[0].name
  k8s_secret_name = "gitlab-smtp-secret"
  k8s_secret_key  = "password"

  count = var.gitlab_enable_smtp ? 1 : 0
}

#Secret for Omniauth Pass
module "gitlab_omniauth_pass" {
  source          = "./modules/secret_manager"
  project         = var.project_id
  region          = var.region
  secret_id       = var.gcp_existing_omniauth_secret_name
  k8s_namespace   = kubernetes_namespace.gitlab_namespace.metadata[0].name
  k8s_secret_name = "gitlab-omniauth-secret"
  k8s_secret_key  = "provider"

  count = var.gitlab_enable_omniauth ? 1 : 0
}

#Secret for Incoming Mail Pass
module "gitlab_incomingmail_pass" {
  source          = "./modules/secret_manager"
  project         = var.project_id
  region          = var.region
  secret_id       = var.gcp_existing_incomingmail_secret_name
  k8s_namespace   = kubernetes_namespace.gitlab_namespace.metadata[0].name
  k8s_secret_name = local.gitlab_incomingmail_k8ssecret
  k8s_secret_key  = "password"

  count = var.gitlab_enable_incoming_mail ? 1 : 0
}

#Secret for Service Desk Mail Pass
module "gitlab_servicedesk_pass" {
  source          = "./modules/secret_manager"
  project         = var.project_id
  region          = var.region
  secret_id       = var.gcp_existing_servicedesk_secret_name
  k8s_namespace   = kubernetes_namespace.gitlab_namespace.metadata[0].name
  k8s_secret_name = local.gitlab_servicedesk_k8ssecret
  k8s_secret_key  = "password"

  count = var.gitlab_enable_service_desk ? 1 : 0
}

data "google_compute_address" "gitlab" {
  name   = var.gitlab_address_name
  region = var.region

  # Do not get data if the address is being created as part of the run
  count = var.gitlab_address_name == "" ? 0 : 1
}

locals {
  gitlab_address                = var.gitlab_address_name == "" ? google_compute_address.gitlab[0].address : data.google_compute_address.gitlab[0].address
  domain                        = var.domain != "" ? var.domain : "${local.gitlab_address}.xip.io"
  kas_domain                    = var.gitlab_kas_hostname != "" ? "${var.gitlab_kas_hostname}.${local.domain}" : ""
  gitlab_smtp_user              = var.gitlab_enable_smtp ? var.gitlab_smtp_user : ""
  gitlab_incomingmail_k8ssecret = var.gitlab_enable_incoming_mail ? var.gitlab_incoming_mail_k8s_secret : ""
  gitlab_servicedesk_k8ssecret  = var.gitlab_enable_service_desk ? var.gitlab_service_desk_k8s_secret : ""

  monitoring_allowed_cidrs = distinct(
    concat(
      var.gitlab_monitoring_restrict_to_pod_subnet ? ["127.0.0.0/8", var.gke_pods_subnet_cidr] : [],
      length(var.gitlab_monitoring_allowed_cidrs) > 0 ? concat(["127.0.0.0/8", var.gke_pods_subnet_cidr], var.gitlab_monitoring_allowed_cidrs) : []
    )
  )

  # HPA behavior per component as YAML. Null attributes are dropped at the first
  # two levels, so that a null never reaches the Helm values, where it could
  # remove a chart default instead of being merged over it.
  hpa_behavior_yaml = {
    for name, behavior in {
      registry   = var.gitlab_hpa_behavior_registry
      shell      = var.gitlab_hpa_behavior_shell
      kas        = var.gitlab_hpa_behavior_kas
      sidekiq    = var.gitlab_hpa_behavior_sidekiq
      webservice = var.gitlab_hpa_behavior_webservice
      } : name => behavior == null ? "" : trimspace(yamlencode({
        for key, value in behavior : key => { for k, v in value : k => v if v != null } if value != null
    }))
  }

  # Null follows gitlab_enable_certmanager.
  ingress_configure_certmanager = coalesce(var.gitlab_ingress_configure_certmanager, var.gitlab_enable_certmanager)
  # The chart creates an ACME Issuer when cert-manager issues the Ingress or
  # the Gateway API certificates. The Ingress Issuer always needs the email.
  # The Gateway API Issuer needs it from chart 10.0: chart 9 has no such Issuer
  # up to 9.2 and makes its email optional later.
  certmanager_email_required = local.ingress_configure_certmanager || (var.gitlab_gateway_api_configure_certmanager && local.helm_chart_major >= 10)
  # Null and blank both count as not set.
  certmanager_email = try(trimspace(var.certmanager_email), "") == "" ? "" : var.certmanager_email

  gitlab_release_helm_values_vars = {
    # Hosts, project and logging
    DOMAIN     = local.domain
    KAS_DOMAIN = local.kas_domain
    # Not rendered behind the GKE Gateway (GKE_GATEWAY): the chart would put
    # it on its own Envoy Gateway, whose Service is ClusterIP.
    INGRESS_IP = local.gitlab_address
    PROJECT_ID = var.project_id
    TIMEZONE   = var.gitlab_time_zone
    LOG_LEVEL  = var.gitlab_log_level

    # External PostgreSQL and Redis
    DB_PRIVATE_IP    = google_sql_database_instance.gitlab_db.private_ip_address
    REDIS_PRIVATE_IP = google_redis_instance.gitlab.host

    # Ingress and NGINX
    INSTALL_INGRESS_NGINX = var.gitlab_install_ingress_nginx
    # An empty string keeps the chart default.
    NGINX_REPLICAS      = var.gitlab_ingress_nginx_replicas == null ? "" : tostring(var.gitlab_ingress_nginx_replicas)
    NGINX_MIN_AVAILABLE = var.gitlab_ingress_nginx_min_available == null ? "" : tostring(var.gitlab_ingress_nginx_min_available)
    # Also sets global.ingress.tls.enabled: without Ingresses nothing uses the
    # wildcard certificate, and with TLS on and configureCertmanager off the
    # chart's shared-secrets hook would still create a self-signed one. The
    # note lives here because a comment in values.yaml changes the release values.
    ENABLE_INGRESS = var.gitlab_enable_ingress

    # cert-manager
    ENABLE_CERT_MANAGER           = var.gitlab_enable_certmanager
    INGRESS_CONFIGURE_CERTMANAGER = local.ingress_configure_certmanager
    # An empty string leaves certmanager-issuer out of the values.
    CERT_MANAGER_EMAIL = local.certmanager_email

    # Gateway API, see gateway.tf
    ENABLE_GATEWAY_API                = var.gitlab_enable_gateway_api
    GATEWAY_API_INSTALL_ENVOY         = var.gitlab_gateway_api_install_envoy
    GATEWAY_API_CONFIGURE_CERTMANAGER = var.gitlab_gateway_api_configure_certmanager
    ENVOY_MODULE_CRDS                 = local.envoy_installed
    GKE_GATEWAY                       = local.gke_gateway_enabled
    GKE_GATEWAY_EXTERNAL_TLS          = local.gke_gateway_external_tls
    ENVOY_REPLICAS                    = local.envoy_enabled && var.gitlab_gateway_api_envoy_replicas != null ? tostring(var.gitlab_gateway_api_envoy_replicas) : ""
    ENVOY_MIN_AVAILABLE               = local.envoy_enabled && var.gitlab_gateway_api_envoy_min_available != null ? tostring(var.gitlab_gateway_api_envoy_min_available) : ""
    SHELL_LOAD_BALANCER               = var.gitlab_enable_shell_load_balancer
    WORKHORSE_TRUSTED_CIDRS           = local.workhorse_trusted_cidrs

    # Optional components
    INSTALL_KAS       = var.gitlab_install_kas
    ENABLE_REGISTRY   = var.gitlab_enable_registry
    INSTALL_RUNNER    = var.gitlab_install_runner
    ENABLE_MIGRATIONS = var.gitab_enable_migrations
    ENABLE_OMNIAUTH   = var.gitlab_enable_omniauth

    # Monitoring
    INSTALL_PROMETHEUS       = var.gitlab_install_prometheus
    INSTALL_GRAFANA          = var.gitlab_install_grafana
    ENABLE_PROM_EXPORTER     = var.gitab_enable_prom_exporter
    ENABLE_SERVICE_PING      = var.gitlab_enable_service_ping
    MONITORING_ALLOWED_CIDRS = local.monitoring_allowed_cidrs

    # Outgoing email
    ENABLE_SMTP = var.gitlab_enable_smtp
    SMTP_USER   = local.gitlab_smtp_user

    # Incoming email
    ENABLE_INCOMING_MAIL = var.gitlab_enable_incoming_mail
    INC_MAIL_ADDR        = var.gitlab_incoming_mail_address
    INC_MAIL_IMAP_HOST   = var.gitlab_incoming_imap_host
    INC_MAIL_IMAP_PORT   = var.gitlab_incoming_imap_port
    INC_MAIL_USER        = var.gitlab_incoming_imap_user
    INC_MAIL_K8S_SECRET  = local.gitlab_incomingmail_k8ssecret

    # Service Desk
    ENABLE_SERVICE_DESK     = var.gitlab_enable_service_desk
    SERVICE_DESK_MAIL_ADDR  = var.gitlab_service_desk_mail_address
    SERVICE_DESK_IMAP_HOST  = var.gitlab_service_desk_imap_host
    SERVICE_DESK_IMAP_PORT  = var.gitlab_service_desk_imap_port
    SERVICE_DESK_MAIL_USER  = var.gitlab_service_desk_imap_user
    SERVICE_DESK_K8S_SECRET = local.gitlab_servicedesk_k8ssecret

    # Gitaly
    GITALY_PV_SIZE         = var.gitlab_gitaly_disk_size
    PV_STORAGE_CLASS       = var.gke_storage_class
    PV_MATCH_LABEL         = var.gke_gitaly_pv_labels
    GITALY_MAX_UNAVAILABLE = var.gitlab_gitaly_max_unavailable
    GITALY_REQUEST_CPU     = var.gitlab_gitaly_request_cpu
    GITALY_REQUEST_MEMORY  = var.gitlab_gitaly_request_mem

    # Backup and restore
    ENABLE_CRON_BACKUP               = var.gitlab_enable_cron_backup
    SCHEDULE_CRON_BACKUP             = var.gitlab_schedule_cron_backup
    BACKUP_EXTRA                     = var.gitlab_backup_extra_args
    ENABLE_BACKUP_PV                 = var.gitlab_enable_backup_pv
    BACKUP_PV_SIZE                   = var.gitlab_backup_pv_size
    BACKUP_PV_SC                     = var.gke_sc_gitlab_backup_disk
    ENABLE_RESTORE_PV                = var.gitlab_enable_restore_pv
    RESTORE_PV_SIZE                  = var.gitlab_restore_pv_size
    RESTORE_PV_SC                    = var.gke_sc_gitlab_restore_disk
    BACKUP_JOB_NODESELECTOR          = var.gitlab_backup_job_nodeselector
    BACKUP_JOB_TOLERATIONS           = var.gitlab_backup_job_tolerations
    BACKUP_JOB_VOLUME_FSGROUP_POLICY = var.gitlab_backup_job_volume_fsgroup_policy

    # Bucket names
    ARTIFACTS_BCKT    = google_storage_bucket.gitlab_bucket["artifacts"].name
    BACKUP_BCKT       = google_storage_bucket.gitlab_bucket["backups"].name
    BACKUP_TMP_BCKT   = google_storage_bucket.gitlab_bucket["tmp-backups"].name
    DEP_PROXY_BCKT    = google_storage_bucket.gitlab_bucket["dependency-proxy"].name
    EXT_DIFF_BCKT     = google_storage_bucket.gitlab_bucket["external-diffs"].name
    LFS_BCKT          = google_storage_bucket.gitlab_bucket["git-lfs"].name
    PACKAGES_BCKT     = google_storage_bucket.gitlab_bucket["packages"].name
    REGISTRY_BCKT     = google_storage_bucket.gitlab_bucket["registry"].name
    RUNNER_CACHE_BCKT = google_storage_bucket.gitlab_bucket["runner-cache"].name
    TERRAFORM_BCKT    = google_storage_bucket.gitlab_bucket["terraform-state"].name
    UPLOADS_BCKT      = google_storage_bucket.gitlab_bucket["uploads"].name

    # HPA settings for cost/performance optimization
    HPA_MIN_REPLICAS_WEBSERVICE = var.gitlab_hpa_min_replicas_webservice
    HPA_MAX_REPLICAS_WEBSERVICE = var.gitlab_hpa_max_replicas_webservice
    HPA_MIN_REPLICAS_SIDEKIQ    = var.gitlab_hpa_min_replicas_sidekiq
    HPA_MAX_REPLICAS_SIDEKIQ    = var.gitlab_hpa_max_replicas_sidekiq
    HPA_MIN_REPLICAS_KAS        = var.gitlab_hpa_min_replicas_kas
    HPA_MAX_REPLICAS_KAS        = var.gitlab_hpa_max_replicas_kas
    HPA_MIN_REPLICAS_SHELL      = var.gitlab_hpa_min_replicas_shell
    HPA_MAX_REPLICAS_SHELL      = var.gitlab_hpa_max_replicas_shell
    HPA_MIN_REPLICAS_REGISTRY   = var.gitlab_hpa_min_replicas_registry
    HPA_MAX_REPLICAS_REGISTRY   = var.gitlab_hpa_max_replicas_registry

    # Requests and HPA behavior per component. An empty string keeps the chart default.
    REGISTRY_REQUEST_CPU                       = var.gitlab_registry_request_cpu == null ? "" : var.gitlab_registry_request_cpu
    REGISTRY_REQUEST_MEM                       = var.gitlab_registry_request_mem == null ? "" : var.gitlab_registry_request_mem
    REGISTRY_HPA_BEHAVIOR                      = local.hpa_behavior_yaml["registry"]
    SHELL_REQUEST_CPU                          = var.gitlab_shell_request_cpu == null ? "" : var.gitlab_shell_request_cpu
    SHELL_REQUEST_MEM                          = var.gitlab_shell_request_mem == null ? "" : var.gitlab_shell_request_mem
    SHELL_HPA_BEHAVIOR                         = local.hpa_behavior_yaml["shell"]
    KAS_REQUEST_CPU                            = var.gitlab_kas_request_cpu == null ? "" : var.gitlab_kas_request_cpu
    KAS_REQUEST_MEM                            = var.gitlab_kas_request_mem == null ? "" : var.gitlab_kas_request_mem
    KAS_HPA_BEHAVIOR                           = local.hpa_behavior_yaml["kas"]
    SIDEKIQ_REQUEST_CPU                        = var.gitlab_sidekiq_request_cpu == null ? "" : var.gitlab_sidekiq_request_cpu
    SIDEKIQ_REQUEST_MEM                        = var.gitlab_sidekiq_request_mem == null ? "" : var.gitlab_sidekiq_request_mem
    SIDEKIQ_HPA_BEHAVIOR                       = local.hpa_behavior_yaml["sidekiq"]
    WEBSERVICE_STARTUP_PROBE_ENABLED           = var.gitlab_webservice_startup_probe_enabled
    WEBSERVICE_STARTUP_PROBE_PERIOD_SECONDS    = var.gitlab_webservice_startup_probe_period_seconds
    WEBSERVICE_STARTUP_PROBE_TIMEOUT_SECONDS   = var.gitlab_webservice_startup_probe_timeout_seconds
    WEBSERVICE_STARTUP_PROBE_FAILURE_THRESHOLD = var.gitlab_webservice_startup_probe_failure_threshold
    WEBSERVICE_REQUEST_CPU                     = var.gitlab_webservice_request_cpu == null ? "" : var.gitlab_webservice_request_cpu
    WEBSERVICE_REQUEST_MEM                     = var.gitlab_webservice_request_mem == null ? "" : var.gitlab_webservice_request_mem
    WEBSERVICE_HPA_BEHAVIOR                    = local.hpa_behavior_yaml["webservice"]
  }

  gitlab_release_helm_values = templatefile("${path.module}/values.yaml", local.gitlab_release_helm_values_vars)
}

resource "time_sleep" "sleep_for_cluster_fix_helm_6361" {
  create_duration  = "180s"
  destroy_duration = "180s"
  depends_on       = [module.gke.endpoint, google_sql_database.gitlabhq_production]
}

# Cross-input check for the NGINX Ingress controller. Variable validations
# cannot reference other inputs on the Terraform versions this module supports.
resource "terraform_data" "ingress_nginx_checks" {
  count = var.gitlab_install_ingress_nginx && var.gitlab_ingress_nginx_min_available != null ? 1 : 0

  lifecycle {
    # The chart runs two controller replicas unless gitlab_ingress_nginx_replicas is set.
    precondition {
      condition     = var.gitlab_ingress_nginx_min_available < coalesce(var.gitlab_ingress_nginx_replicas, 2)
      error_message = "gitlab_ingress_nginx_min_available must be lower than gitlab_ingress_nginx_replicas, which is two replicas when null: a PodDisruptionBudget that allows no eviction blocks node drains."
    }
  }
}

resource "helm_release" "gitlab" {
  name       = local.gitlab_release_name
  namespace  = var.gitlab_namespace
  repository = "https://charts.gitlab.io"
  chart      = "gitlab"
  version    = var.helm_chart_version
  timeout    = 600

  values = [local.gitlab_release_helm_values]

  lifecycle {
    # Variable validations cannot reference other inputs on the Terraform
    # versions this module supports.
    precondition {
      condition     = !local.certmanager_email_required || local.certmanager_email != ""
      error_message = "certmanager_email is required when cert-manager issues the Ingress certificates (gitlab_ingress_configure_certmanager, which follows gitlab_enable_certmanager when null) or, on helm_chart_version 10.0 or later, the Gateway API certificates (gitlab_gateway_api_configure_certmanager)."
    }
  }

  depends_on = [
    google_redis_instance.gitlab,
    google_sql_user.gitlab,
    kubernetes_namespace.gitlab_namespace,
    kubernetes_storage_class.storage_class,
    kubernetes_secret.gitlab_rails_storage,
    kubernetes_secret.gitlab_registry_storage,
    kubernetes_secret.gitlab_gcs_credentials,
    kubernetes_secret.postgresql_mtls_secret,
    time_sleep.sleep_for_cluster_fix_helm_6361,
    module.cloud_nat,
    module.gitlab_db_pass,
    # The release's Envoy resources need the Envoy CRDs first. The module
    # never deletes the CRDs, see kubectl_manifest.envoy_crds.
    kubectl_manifest.envoy_crds,
  ]
}
