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

######################
#  GENERAL SECTION   #
######################

variable "project_id" {
  type        = string
  description = "GCP Project to deploy resources"
}

variable "region" {
  type        = string
  description = "GCP region to deploy resources to"
  default     = "europe-west1"
}

variable "gitlab_address_name" {
  type        = string
  description = "Name of the address to use for GitLab ingress"
  default     = ""
}

##########################
#  POSTGRES DB SECTION   #
##########################

variable "postgresql_version" {
  type        = string
  description = "The PostgreSQL version to use. It must match the GitLab version installed by helm_chart_version: GitLab 18.x requires PostgreSQL 16.5 or later, GitLab 19.x requires PostgreSQL 17. Raising the version upgrades the Cloud SQL instance in place and cannot be undone."
  default     = "POSTGRES_16"
}

variable "postgresql_tier" {
  type        = string
  description = "(Required) The machine type to use.Postgres supports only shared-core machine types, and custom machine types such as db-custom-2-13312"
  default     = "db-custom-2-8192"
}

variable "postgresql_disk_size" {
  type        = number
  description = "he size of data disk, in GB. Size of a running instance cannot be reduced but can be increased. Default to 100 GB"
  default     = "100"
}

variable "postgresql_disk_type" {
  type        = string
  description = "The type of postgresql data disk: PD_SSD or PD_HDD. "
  default     = "PD_SSD"
}

variable "postgresql_availability_type" {
  type        = string
  description = "The availability type of the Cloud SQL instance, high availability (REGIONAL) or single zone (ZONAL)."
  default     = "REGIONAL"
}

variable "postgresql_del_protection" {
  type        = bool
  description = "Whether or not to allow Terraform to destroy the instance. Unless this field is set to false in Terraform state, a terraform destroy or terraform apply command that deletes the instance will fail."
  default     = true
}

variable "postgresql_enable_backup" {
  type        = bool
  description = "Setup if postgres backup configuration is enabled.Default true"
  default     = true
}

variable "postgresql_backup_start_time" {
  type        = string
  description = "HH:MM format time indicating when postgres backup configuration starts."
  default     = "02:00"
}

variable "postgresql_backup_retained_count" {
  type        = number
  description = "Numeber of postgres backup to be retained. Default 30."
  default     = "30"
}

variable "postgresql_db_random_suffix" {
  type        = bool
  description = "Sets random suffix at the end of the Cloud SQL instance name."
  default     = false
}

# Allow passing 0..N database flags (name/value pairs) for Cloud SQL instance
variable "postgresql_database_flags" {
  type = list(object({
    name  = string
    value = string
  }))
  description = "List of database flags for Cloud SQL instance. Each item must be an object with 'name' and 'value'."
  default     = []
}

####################
#  REDIS SECTION   #
####################

variable "redis_tier" {
  type        = string
  description = "The service tier of the instance. Must be one of these values BASIC and STANDARD_HA"
  default     = "STANDARD_HA"
}

variable "redis_size" {
  type        = number
  description = "Redis memory size in GiB."
  default     = 1
}

variable "redis_version" {
  type        = string
  description = "The version of Redis software. GitLab 19.0 and later require REDIS_7_0 or higher. Raising the version upgrades the instance in place, lowering it replaces the instance."
  default     = "REDIS_7_0"
}

variable "redis_maxmemory_gb" {
  type        = number
  description = "Set a Max memory usage limit for Redis specified in GiB."
  default     = 0.8
}

variable "redis_maintenance_policy" {
  type = object({
    day = string
    start_time = object({
      hours   = number
      minutes = optional(number, 0)
      seconds = optional(number, 0)
      nanos   = optional(number, 0)
    })
  })
  description = "Weekly maintenance window of the Redis instance: the day (MONDAY to SUNDAY) and the start time in UTC. The window lasts one hour. When null, Memorystore can run maintenance at any time. Default to null."
  default     = null

  validation {
    condition     = var.redis_maintenance_policy == null || try(contains(["MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY", "SUNDAY"], var.redis_maintenance_policy.day), false)
    error_message = "redis_maintenance_policy.day must be a day of the week in upper case, from MONDAY to SUNDAY."
  }

  validation {
    condition     = var.redis_maintenance_policy == null || try(var.redis_maintenance_policy.start_time.hours >= 0 && var.redis_maintenance_policy.start_time.hours <= 23, false)
    error_message = "redis_maintenance_policy.start_time.hours must be between 0 and 23."
  }
}

##################
#  GCS SECTION   #
##################

variable "gcs_bucket_allow_force_destroy" {
  type        = bool
  default     = false
  description = "Allows full cleanup of buckets by disabling any deletion safe guards"
}

variable "gcs_bucket_storage_class" {
  type        = string
  description = "Bucket storage class. Supported values include: STANDARD, MULTI_REGIONAL, REGIONAL, NEARLINE, COLDLINE, ARCHIVE "
  default     = "STANDARD"
}

variable "gcs_bucket_versioning" {
  type        = bool
  description = "Setup Object Storage versioning for all Bucket created."
  default     = true
}

variable "gcs_bucket_soft_delete_retention" {
  type        = number
  description = "The duration in seconds that soft-deleted objects in the bucket will be retained and cannot be permanently deleted.The value must be in between 604800(7 days) and 7776000(90 days). Note: To disable the soft delete policy on a bucket, This field must be set to 0"
  default     = 0
  validation {
    condition     = var.gcs_bucket_soft_delete_retention == 0 || (var.gcs_bucket_soft_delete_retention >= 604800 && var.gcs_bucket_soft_delete_retention <= 7776000)
    error_message = "The value must be in between 604800(7 days) and 7776000(90 days).To turn off this feature this field must be set to 0."
  }
}

variable "gcs_bucket_enable_backup_lifecycle_rule" {
  type        = bool
  description = "Enable lifecycle rule for backup bucket"
  default     = false
}

variable "gcs_bucket_age_backup_sc_change" {
  type        = number
  description = "When the backup lifecycle is enabled, set the number of days after the storage class changes"
  default     = 30
}

variable "gcs_bucket_target_storage_class" {
  type        = string
  description = "The target Storage Class of objects affected by this Lifecycle Rule. Supported values include: STANDARD, MULTI_REGIONAL, REGIONAL, NEARLINE, COLDLINE, ARCHIVE."
  default     = "COLDLINE"
}

variable "gcs_bucket_backup_duration" {
  type        = number
  description = "When the backup lifecycle is enabled, set the number of days after which the backup files are deleted"
  default     = 120
}

variable "gcs_bucket_versioned_files_duration" {
  type        = number
  description = "When the bucket versioning is enabled, Delete noncurrent versions of objects after they've been noncurrent for X days. Objects subject to this rule are permanently deleted and cannot be recovered."
  default     = 120
}

variable "gcs_bucket_num_newer_version" {
  type        = number
  description = "When the bucket versioning is enabled, Delete noncurrent versions of objects if there are X newer versions of the object in the bucket. Objects subject to this rule are permanently deleted and cannot be recovered."
  default     = 2
}

##################
#  GKE SECTION   #
##################

variable "gke_node_pool_name" {
  type        = string
  description = "Name of the node pool for the GitLab cluster"
  default     = "gitlab"
}

variable "gke_node_pool_description" {
  type        = string
  description = "Description of the node pool for the GitLab cluster"
  default     = "Gitlab Cluster"
}

variable "gke_enable_private_nodes" {
  type        = bool
  description = "Whether nodes have internal IP addresses only (private nodes) at the cluster level. When true, the cluster defaults to private nodes; individual node pools can still opt out via `gke_node_pool_enable_private_nodes` or the `enable_private_nodes` key in `gke_additional_node_pools`. Set to false to give nodes ephemeral (public) external IPs by default."
  default     = true
}

variable "gke_node_pool_enable_private_nodes" {
  type        = bool
  description = "Override `enable_private_nodes` for the default GitLab node pool. When null the pool inherits the cluster-level `gke_enable_private_nodes`. Set to false to give this pool ephemeral (public) external IPs, or true to force private nodes."
  default     = null
}

variable "gke_master_ipv4_cidr_block" {
  type        = string
  description = "The /28 CIDR of the GKE control plane (hosted master) private network. Set this for private clusters so the master-webhook firewall rule sources from the control-plane range; when null the module falls back to the node subnet CIDR, which is only populated when cluster firewall rules are enabled. Leave null for public clusters without a private control plane."
  default     = null
}

variable "gke_node_count" {
  type        = number
  description = "Define the number of nodes of the cluster. Default 1"
  default     = 1
}

variable "gke_disk_size_gb" {
  type        = number
  description = "Define the size of the disk of the cluster. Default 100"
  default     = 100
}

variable "gke_disk_type" {
  type        = string
  description = "Define the type of the disk of the cluster. Default pd-balanced"
  default     = "pd-balanced"
}

variable "gke_image_type" {
  type        = string
  description = "Define the image type of the cluster. Default COS_CONTAINERD"
  default     = "COS_CONTAINERD"
}

variable "gke_auto_repair" {
  type        = bool
  description = "Enable auto repair for the cluster. Default true"
  default     = true
}

variable "gke_auto_upgrade" {
  type        = bool
  description = "Enable auto upgrade for the cluster. Default true"
  default     = true
}

variable "gke_enable_pod_security_policy" {
  type        = bool
  description = "Enable Pod Security Policy for the cluster. Default false"
  default     = false
}

variable "gke_preemptible" {
  type        = bool
  description = "Enable preemptible nodes for the cluster. Default false"
  default     = false
}

variable "gke_auto_scaling" {
  type        = bool
  description = "Enable auto scaling for the cluster. Default true"
  default     = true
}

variable "gke_min_node_count" {
  type        = number
  description = "Define the minimum number of nodes of the autoscaling cluster. Default 1"
  default     = 1
}

variable "gke_max_node_count" {
  type        = number
  description = "Define the maximum number of nodes of the autoscaling cluster. Default 5"
  default     = 5
}

variable "gke_machine_type" {
  type        = string
  description = "Machine type used for the node-pool"
  default     = "n1-standard-4"
}

variable "gke_storage_class" {
  type        = string
  description = "Default storage class for GKE Cluster. Default pd-sdd"
  default     = "pd-ssd"
}

variable "gke_storage_class_reclaim_policy" {
  type        = string
  description = "Set storage class reclaim policy. Default Retain"
  default     = "Retain"
}

variable "gke_disk_replication" {
  type        = string
  description = "Setup replication type for disk persistent volune. Possible values none or regional-pd. Default to none."
  default     = "none"
}

variable "gke_version" {
  type        = string
  description = "Version of GKE to use for the GitLab cluster"
  default     = "latest"
}

variable "gke_maintenance_start_time" {
  type        = string
  description = "Start time for GKE maintenance window in RFC3339 format."
  default     = "1970-01-01T00:30:00Z"
}

variable "gke_maintenance_end_time" {
  type        = string
  description = "End time for GKE maintenance window in RFC3339 format."
  default     = "1970-01-01T04:30:00Z"
}

variable "gke_maintenance_recurrence" {
  type        = string
  description = "Recurrence rule for the GKE maintenance window in RRULE format."
  default     = "FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR"
}

variable "gke_nodes_subnet_cidr" {
  type        = string
  default     = "10.10.0.0/16"
  description = "Cidr range to use for gitlab GKE nodes subnet"
}

variable "gke_pods_subnet_cidr" {
  type        = string
  default     = "10.30.0.0/16"
  description = "Cidr range to use for gitlab GKE pods subnet"
}

variable "gke_services_subnet_cidr" {
  type        = string
  default     = "10.20.0.0/16"
  description = "Cidr range to use for gitlab GKE services subnet"
}

variable "gke_proxy_only_subnet_cidr" {
  type        = string
  description = "CIDR of the regional proxy-only subnet used by the GKE Gateway regional load balancer and by the GitLab Shell load balancer. When set, the module creates the subnet in the GitLab VPC. The GKE Gateway controller creates the firewall rule that admits it to Envoy, the module the one that admits it to GitLab Shell. Default to null."
  default     = null
}

variable "gke_enable_cloudrun" {
  type        = bool
  description = "Enable Google Cloudrun on GKE Cluster. Default false"
  default     = false
}

variable "gke_datapath" {
  type        = string
  description = "The desired datapath provider for this cluster. By default, DATAPATH_PROVIDER_UNSPECIFIED enables the IPTables-based kube-proxy implementation. ADVANCED_DATAPATH enables Dataplane-V2 feature."
  default     = "DATAPATH_PROVIDER_UNSPECIFIED"
}

variable "gke_google_group_rbac_mail" {
  type        = string
  description = "The name of the RBAC security group for use with Google security groups in Kubernetes RBAC. Group name must be in format gke-security-groups@yourdomain.com"
  default     = "null"
}

variable "gke_enable_image_stream" {
  type        = bool
  description = "Google Container File System (gcfs) has to be enabled for image streaming to be active. Needs image_type to be set to COS_CONTAINERD."
  default     = false
}

variable "gke_enable_backup_agent" {
  type        = bool
  description = "Whether Backup for GKE agent is enabled for this cluster."
  default     = false
}

variable "gke_monitoring_enable_managed_prometheus" {
  type        = bool
  description = "Whether Google Managed Service for Prometheus managed collection is enabled on the cluster."
  default     = false
}

variable "gke_monitoring_enabled_components" {
  type        = list(string)
  description = "Monitoring components to enable when managed collection is on. Defaults to SYSTEM_COMPONENTS so enabling managed Prometheus does not disable GKE system metrics. Only applied when gke_monitoring_enable_managed_prometheus is true."
  default     = ["SYSTEM_COMPONENTS"]
}

variable "gke_enable_secret_sync" {
  type        = bool
  description = "Whether the GKE Secret Sync add-on is enabled on the cluster. It syncs Secret Manager secrets into Kubernetes Secrets."
  default     = false
}

variable "gke_sc_gitlab_backup_disk" {
  type        = string
  description = "Storage class for Perstistent Volume used for extra space in Backup Cron Job . Default pd-sdd."
  default     = "standard"
}

variable "gke_sc_gitlab_restore_disk" {
  type        = string
  description = "Storage class for Perstistent Volume used for extra space in Backup Restore Job. Default pd-sdd."
  default     = "standard"
}

variable "gke_cluster_resource_labels" {
  type        = map(string)
  description = "The GCE resource labels (a map of key/value pairs) to be applied to the cluster"
  default     = {}
}

variable "gke_gitaly_pv_labels" {
  type        = map(string)
  description = "The GITALY Persistent Volume labels (a map of key/value pairs comma separeted) to match against when choosing a volume to bind. This is used in the PersistentVolumeClaim selector section"
  default     = {}
}

variable "gke_cluster_autoscaling" {
  type = object({
    enabled             = bool
    auto_repair         = bool
    auto_upgrade        = bool
    autoscaling_profile = string
    min_cpu_cores       = number
    max_cpu_cores       = number
    min_memory_gb       = number
    max_memory_gb       = number
    gpu_resources       = list(object({ resource_type = string, minimum = number, maximum = number }))
  })
  description = "Setup Profile and Resources for Cluster Autoscaler - BALANCED (Default Profile) or OPTIMIZE UTILIZATION (Prioritize optimizing utilization of resources)"
  default = {
    "autoscaling_profile" : "BALANCED",
    "enabled" : false,
    "auto_repair" : true,
    "auto_upgrade" : true,
    "gpu_resources" : [],
    "max_cpu_cores" : 0,
    "max_memory_gb" : 0,
    "min_cpu_cores" : 0,
    "min_memory_gb" : 0
  }
}

variable "gke_location_policy" {
  type        = string
  description = "Location policy specifies the algorithm used when scaling-up the node pool. Location policy is supported only in 1.24.1+ clusters.Supported values BALANCED or ANY. Default BALANCED"
  default     = "BALANCED"
}

variable "gke_additional_node_pools" {
  type        = list(map(any))
  description = "Additional node pools to create in the cluster. Each pool may set `enable_private_nodes` (bool) to control whether its nodes are private (internal IP only) or public (ephemeral external IPs); when omitted the pool inherits the cluster-level `gke_enable_private_nodes`."
  default     = []
}

variable "gke_node_pools_taints" {
  type        = map(list(object({ key = string, value = string, effect = string })))
  description = "Map of lists containing node taints by node-pool name"
  default = {
    gitlab = []
  }
}

variable "gke_node_pools_labels" {
  type        = map(map(string))
  description = "Map of maps containing node labels by node-pool name"
  default = {
    all               = {}
    default-node-pool = {}
  }
}

# Migration from in-tree to CSI Driver: https://kubernetes.io/blog/2019/12/09/kubernetes-1-17-feature-csi-migration-beta/
variable "gke_gce_pd_csi_driver" {
  type        = bool
  description = "Enable GCE Persistent Disk CSI Driver for GKE Cluster. Default true"
  default     = true
}

variable "gke_add_master_webhook_firewall_rules" {
  type        = bool
  description = "Create firewall rules to allow GKE master to communicate with cluster nodes for webhook functionality. Default true"
  default     = true
}

##################
# GITLAB SECTION #
##################

# Gitlab Version Helm CHart
variable "helm_chart_version" {
  type        = string
  default     = "9.2.4"
  description = "Helm chart version to install during deployment - Default Gitlab 18.2.4"
}

variable "domain" {
  type        = string
  description = "Domain for hosting gitlab functionality (ie mydomain.com would access gitlab at gitlab.mydomain.com)"
  default     = ""
}

variable "gitlab_db_name" {
  type        = string
  description = "Instance name for the GitLab Postgres database."
  default     = "gitlab-db"
}

variable "gcp_existing_db_secret_name" {
  type        = string
  description = "Setup the GCP secret name where to retrieve the password value that will be used for postgres DB. In case an empty string is passed,a random value will be filled in a default gcp secret named gitlab-db-password"
  default     = ""
}

variable "gcp_existing_smtp_secret_name" {
  type        = string
  description = "Only if STMP is enabled. Setup the GCP secret name where to retrieve the password value that will be used for Smtp Account."
  default     = ""
}

variable "gcp_existing_omniauth_secret_name" {
  type        = string
  description = "Only if Omniauth is enabled. Setup the GCP secret name where to retrieve the configuration that will be used for Omniauth Configuration."
  default     = ""
}

variable "gcp_existing_incomingmail_secret_name" {
  type        = string
  description = "Only if Incoming Mail is enabled. Setup the GCP secret name where to retrieve the configuration that will be used for Incoming Mail Configuration."
  default     = ""
}

variable "gcp_existing_servicedesk_secret_name" {
  type        = string
  description = "Only if Service Desk is enabled. Setup the GCP secret name where to retrieve the configuration that will be used for Service Desk Configuration."
  default     = ""
}

variable "certmanager_email" {
  type        = string
  description = "Email used to retrieve SSL certificates from Let's Encrypt. Required when cert-manager issues the Ingress certificates (gitlab_ingress_configure_certmanager, which follows gitlab_enable_certmanager when null) or, on helm_chart_version 10.0 or later, the Gateway API certificates (gitlab_gateway_api_configure_certmanager). Default to null."
  default     = null
}

variable "gitlab_install_runner" {
  type        = string
  description = "Choose whether to install the gitlab runner in the cluster"
  default     = true
}

variable "gitlab_install_prometheus" {
  type        = bool
  description = "Choose whether to install a Prometheus instance using the Gitlab chart. Default to false."
  default     = false
}

variable "gitlab_install_grafana" {
  type        = bool
  description = "Choose whether to install a Grafana instance using the Gitlab chart. Default to false."
  default     = false
}

variable "gitlab_install_ingress_nginx" {
  type        = bool
  description = "Choose whether to install the ingress nginx controller in the cluster. Default to true."
  default     = true
}

variable "gitlab_ingress_nginx_replicas" {
  type        = number
  description = "Number of NGINX Ingress controller replicas. It has no effect when gitlab_install_ingress_nginx is false. Leave null to keep the chart default."
  default     = null

  validation {
    condition     = var.gitlab_ingress_nginx_replicas == null ? true : var.gitlab_ingress_nginx_replicas >= 1 && floor(var.gitlab_ingress_nginx_replicas) == var.gitlab_ingress_nginx_replicas
    error_message = "gitlab_ingress_nginx_replicas must be a whole number of at least 1, or null."
  }
}

variable "gitlab_ingress_nginx_min_available" {
  type        = number
  description = "Minimum number of NGINX Ingress controller pods that must stay available during voluntary disruptions such as a node drain, set on the controller PodDisruptionBudget. It must be lower than gitlab_ingress_nginx_replicas, which is two replicas when null, or node drains are blocked. It has no effect when gitlab_install_ingress_nginx is false. Leave null to keep the chart default."
  default     = null

  validation {
    condition     = var.gitlab_ingress_nginx_min_available == null ? true : var.gitlab_ingress_nginx_min_available >= 1 && floor(var.gitlab_ingress_nginx_min_available) == var.gitlab_ingress_nginx_min_available
    error_message = "gitlab_ingress_nginx_min_available must be a whole number of at least 1, or null."
  }
}

variable "gitlab_enable_ingress" {
  type        = bool
  description = "Choose whether the GitLab chart creates its Ingress resources (global.ingress.enabled). Set it to false when GitLab is exposed through the Gateway API and no Ingress controller runs, so cert-manager does not keep renewing certificates for unused Ingresses. It also sets global.ingress.tls.enabled, so with false the chart creates no self-signed wildcard certificate for the Ingresses. Default to true."
  default     = true
}

variable "gitlab_enable_gateway_api" {
  type        = bool
  description = "Choose whether to expose GitLab through the Gateway API instead of the NGINX Ingress. Helm chart 10.0 and later enable it by default, so it stays disabled here to keep the NGINX Ingress. Default to false."
  default     = false
}

variable "gitlab_gateway_api_install_envoy" {
  type        = bool
  description = "Choose whether to install Envoy Gateway as the Gateway API implementation. When gitlab_enable_gateway_api is false, it installs only the Envoy Gateway controller and its CRDs, with no Gateway: use this state as the first step of a rollback to the NGINX Ingress, so the controller removes the Envoy proxy before a second apply uninstalls it. The module installs the Envoy Gateway CRDs from the configured chart version and never deletes them. GKE must supply the Gateway API CRDs, so it requires gke_gateway_api_channel = CHANNEL_STANDARD and helm_chart_version 10.3 or later. GKE does not serve TCPRoute, so the chart's GitLab Shell route is disabled: expose SSH with gitlab_enable_shell_load_balancer. Default to false."
  default     = false
}

variable "gitlab_gateway_api_envoy_replicas" {
  type        = number
  description = "Number of Envoy proxy replicas run by the chart's Envoy Gateway. Every request through the Gateway API crosses these pods, so use at least 2 to keep serving during a node drain. It has no effect unless gitlab_enable_gateway_api and gitlab_gateway_api_install_envoy are true. Leave null to keep the Envoy Gateway default of one replica."
  default     = null

  validation {
    condition     = var.gitlab_gateway_api_envoy_replicas == null ? true : var.gitlab_gateway_api_envoy_replicas >= 1 && floor(var.gitlab_gateway_api_envoy_replicas) == var.gitlab_gateway_api_envoy_replicas
    error_message = "gitlab_gateway_api_envoy_replicas must be a whole number of at least 1, or null."
  }
}

variable "gitlab_gateway_api_envoy_min_available" {
  type        = number
  description = "Minimum number of Envoy proxy pods that must stay available during voluntary disruptions such as a node drain. When set, the chart's Envoy Gateway creates a PodDisruptionBudget for the Envoy proxy. It must be lower than gitlab_gateway_api_envoy_replicas, or node drains are blocked. It has no effect unless gitlab_enable_gateway_api and gitlab_gateway_api_install_envoy are true. Leave null to create no PodDisruptionBudget."
  default     = null

  validation {
    condition     = var.gitlab_gateway_api_envoy_min_available == null ? true : var.gitlab_gateway_api_envoy_min_available >= 1 && floor(var.gitlab_gateway_api_envoy_min_available) == var.gitlab_gateway_api_envoy_min_available
    error_message = "gitlab_gateway_api_envoy_min_available must be a whole number of at least 1, or null."
  }
}

variable "gitlab_gateway_api_configure_certmanager" {
  type        = bool
  description = "Choose whether cert-manager issues the certificate used by the Gateway API listeners. On helm_chart_version 10.0 or later it requires certmanager_email: the chart creates the ACME Issuer for these certificates also when gitlab_enable_gateway_api is false. Default to false."
  default     = false
}

variable "gke_gateway_api_channel" {
  type        = string
  description = "Gateway API channel of the GKE cluster: CHANNEL_STANDARD installs the standard Gateway API CRDs and enables the GKE Gateway controller, CHANNEL_DISABLED disables it. GKE does not support the experimental channel. Default to null, which leaves the cluster setting unchanged."
  default     = null

  validation {
    condition     = contains(["CHANNEL_STANDARD", "CHANNEL_DISABLED"], coalesce(var.gke_gateway_api_channel, "CHANNEL_STANDARD"))
    error_message = "gke_gateway_api_channel must be null, CHANNEL_STANDARD or CHANNEL_DISABLED."
  }
}

variable "gke_dns_allow_external_traffic" {
  type        = bool
  description = "Allow traffic from outside Google Cloud on the DNS-based endpoint of the GKE control plane. Clients still need IAM permissions on the cluster. Default to null, which leaves the cluster setting unchanged."
  default     = null
}

variable "gitlab_enable_gateway_certificate" {
  type        = bool
  description = "Choose whether to create the regional Certificate Manager certificates used by the GKE Gateway: one certificate and one DNS authorization per GitLab host. Create the records in the gitlab_gateway_certificate_dns_records output so the certificates become active. It can be enabled while the NGINX Ingress still serves traffic. Default to false."
  default     = false
}

variable "gitlab_gke_gateway" {
  type = object({
    cloud_armor_policy_name = optional(string)
    backend_timeout_sec     = optional(number, 3600)
    envoy_listener_mode     = optional(string, "http")
    log_sample_rate         = optional(number)
  })
  description = "Expose GitLab HTTPS through a GKE Gateway of class gke-l7-regional-external-managed on the GitLab IP, in front of the chart's Envoy Gateway. cloud_armor_policy_name is the name of an existing regional Cloud Armor policy in the same project and region, attached to the Envoy backend. backend_timeout_sec is the load balancer backend timeout: the total time allowed for an HTTP response and the maximum lifetime of a WebSocket connection. envoy_listener_mode sets how the chart's Envoy listeners serve the plain HTTP traffic from the load balancer: http (chart 10.3 or later) makes them HTTP on port 80 and replaces the chart's ClientTrafficPolicies with one Gateway-wide policy; external_tls_termination (chart 10.6 or later) uses the chart's global.gatewayApi.externalTlsTermination. log_sample_rate turns on the load balancer request logs for the Envoy backends, with the fraction of requests to log between 0 and 1 (1 logs every request, 0 turns logging off); null leaves the logging setting unmanaged. Cloud Armor verdicts appear only in these logs. Requires gke_gateway_api_channel = CHANNEL_STANDARD, gke_proxy_only_subnet_cidr, gitlab_enable_gateway_certificate, gitlab_enable_gateway_api, gitlab_gateway_api_install_envoy and gitlab_install_ingress_nginx = false. Default to null."
  default     = null

  validation {
    condition     = var.gitlab_gke_gateway == null || contains(["http", "external_tls_termination"], try(var.gitlab_gke_gateway.envoy_listener_mode, "http"))
    error_message = "gitlab_gke_gateway.envoy_listener_mode must be \"http\" or \"external_tls_termination\"."
  }

  validation {
    condition     = var.gitlab_gke_gateway == null || try(var.gitlab_gke_gateway.log_sample_rate == null || (var.gitlab_gke_gateway.log_sample_rate >= 0 && var.gitlab_gke_gateway.log_sample_rate <= 1), true)
    error_message = "gitlab_gke_gateway.log_sample_rate must be between 0 and 1."
  }
}

variable "gitlab_enable_shell_load_balancer" {
  type        = bool
  description = "Choose whether to expose GitLab Shell (SSH) on port 22 of the GitLab IP through its own regional external proxy Network Load Balancer, and disable the chart's GitLab Shell TCPRoute. The module creates the load balancer, a firewall rule for it and a ClusterIP Service with standalone network endpoint groups of the GitLab Shell pods. Requires gke_proxy_only_subnet_cidr and gitlab_install_ingress_nginx = false. Default to false."
  default     = false
}

variable "gitlab_shell_load_balancer_idle_timeout_sec" {
  type        = number
  description = "Idle timeout in seconds of the GitLab Shell (SSH) load balancer: it closes a connection that carries no data for this long. It has no effect when gitlab_enable_shell_load_balancer is false. Default to 3600."
  default     = 3600
  nullable    = false

  validation {
    condition     = var.gitlab_shell_load_balancer_idle_timeout_sec >= 1 && floor(var.gitlab_shell_load_balancer_idle_timeout_sec) == var.gitlab_shell_load_balancer_idle_timeout_sec
    error_message = "gitlab_shell_load_balancer_idle_timeout_sec must be a whole number of seconds, 1 or more."
  }
}

variable "gitlab_install_kas" {
  type        = bool
  description = "Choose whether to install the Gitlab agent server in the cluster. Default to false. If enabled with gitlab_kas_hostname variable empty, kas address will be defaulted to kas.<domain_variable_value> (i.e. for domain set to example.com, kas will be enabled to kas.example.com)"
  default     = false
}

variable "gitlab_kas_hostname" {
  type        = string
  description = "Gitlab custom hostname KAS. If set, this hostname is used with domain set in domain variable (i.e. my_kas_hostname.example.com)"
  default     = ""
}

variable "gitlab_enable_certmanager" {
  type        = bool
  description = "Choose whether to Install certmanager through Gitlab Helm Chart. Default to true."
  default     = true
}

variable "gitlab_ingress_configure_certmanager" {
  type        = bool
  description = "Choose whether the chart configures cert-manager for the Ingress certificates (global.ingress.configureCertmanager). Set it to true with gitlab_enable_certmanager = false when a cert-manager installed outside the chart issues the Ingress certificates. Default to null, which follows gitlab_enable_certmanager."
  default     = null
}

variable "gitlab_enable_smtp" {
  type        = bool
  description = "Setup Gitlab email address to send email."
  default     = false
}

variable "gitlab_smtp_user" {
  type        = string
  description = "Setup email sender address for Gitlab smtp server to send emails."
  default     = "user@example.com"
}

variable "gitlab_time_zone" {
  type        = string
  description = "Setup timezone for gitlab containers"
  default     = "Europe/Rome"
}

variable "gitlab_namespace" {
  type        = string
  description = "Setup  the Kubernetes Namespace where to install gitlab"
  default     = "gitlab"
}

variable "gitlab_backup_extra_args" {
  type        = string
  description = "Add a string of extra arguments for the gitlab backup-utility."
  default     = ""
}

variable "gitlab_enable_registry" {
  type        = bool
  description = "Choose whether to enable Gitlab Container registry. Default to false."
  default     = false
}

variable "gitlab_enable_cron_backup" {
  type        = bool
  description = "Choose whether to enable Gitlab Scheduled Backups. Default to true."
  default     = true
}

variable "gitlab_schedule_cron_backup" {
  type        = string
  description = "Setup Cron Job for Gitlab Scheduled Backup using unix-cron string format. Default to '0 1 * * *' (Everyday at 1 AM)."
  default     = "0 1 * * *"
}

variable "gitlab_gitaly_disk_size" {
  type        = number
  description = "Setup persistent disk size for gitaly data in GB. Default 100 GB"
  default     = 100
}

variable "gitlab_enable_omniauth" {
  type        = bool
  description = "Choose whether to enable Gitlab Omniauth integration. Default to false."
  default     = false
}

variable "gitlab_enable_backup_pv" {
  type        = bool
  description = "Enable additional storage for TAR backup creation of any appreciable size"
  default     = false
}

variable "gitlab_backup_pv_size" {
  type        = number
  description = "Set the size of the additional storage for Backup TAR Creation"
  default     = 100
}

variable "gitlab_enable_restore_pv" {
  type        = bool
  description = "Enable additional storage for TAR Restoration creation of any appreciable size"
  default     = false
}

variable "gitlab_restore_pv_size" {
  type        = number
  description = "Set the size of the additional storage for Backup TAR Restoration Process"
  default     = 100
}

variable "gitab_enable_migrations" {
  type        = bool
  description = "Enable migrations sub chart"
  default     = true
}

variable "gitab_enable_prom_exporter" {
  type        = bool
  description = "Enable gitlab prometheus exporter"
  default     = false
}

variable "gitlab_enable_service_ping" {
  type        = bool
  description = "Enable Gitlab Service Ping"
  default     = true
}

variable "gitlab_enable_incoming_mail" {
  type        = bool
  description = "Enable Gitlab Incoming Mail Service"
  default     = false
}

variable "gitlab_incoming_mail_address" {
  type        = string
  description = "Email Address for Incoming Mail Service"
  default     = ""
}

variable "gitlab_incoming_imap_user" {
  type        = string
  description = "Imap server user for Incoming Mail Imap server"
  default     = ""
}

variable "gitlab_incoming_imap_host" {
  type        = string
  description = "Imap server address for the Incoming Mail"
  default     = ""
}

variable "gitlab_incoming_imap_port" {
  type        = number
  description = "Imap Port for the Incoming Mail Host"
  default     = 993
}

variable "gitlab_incoming_mail_k8s_secret" {
  type        = string
  description = "Kubernetes secret name for storing Incoming Mail account password"
  default     = "gitlab-incomingmail-secret"
}

variable "gitlab_enable_service_desk" {
  type        = bool
  description = "Enable Gitlab Service Desk"
  default     = false
}

variable "gitlab_service_desk_mail_address" {
  type        = string
  description = "Email Address for Service Desk Service"
  default     = ""
}

variable "gitlab_service_desk_imap_user" {
  type        = string
  description = "Imap server user for Service Desk Imap Service"
  default     = ""
}

variable "gitlab_service_desk_imap_host" {
  type        = string
  description = "Imap server address for the Service Desk"
  default     = ""
}

variable "gitlab_service_desk_imap_port" {
  type        = number
  description = "Imap Port for the Service Desk Mail Host"
  default     = 993
}

variable "gitlab_service_desk_k8s_secret" {
  type        = string
  description = "Kubernetes secret name for storing Service Desk Mail account password"
  default     = "gitlab-servicedesk-secret"
}

# Peformance optimization. Max and min pod replicas for HPA.
variable "gitlab_hpa_min_replicas_registry" {
  type        = number
  description = "Set the minimum hpa pod replicas for the Gitlab Registry."
  default     = 2
}

variable "gitlab_hpa_min_replicas_shell" {
  type        = number
  description = "Set the minimum hpa pod replicas for the Gitlab Shell."
  default     = 2
}

variable "gitlab_hpa_min_replicas_kas" {
  type        = number
  description = "Set the minimum hpa pod replicas for the Gitlab Kas."
  default     = 2
}

variable "gitlab_hpa_min_replicas_sidekiq" {
  type        = number
  description = "Set the minimum hpa pod replicas for the Gitlab sidekiq."
  default     = 1
}

variable "gitlab_hpa_min_replicas_webservice" {
  type        = number
  description = "Set the minimum hpa pod replicas for the Gitlab webservice."
  default     = 2
}

variable "gitlab_hpa_max_replicas_registry" {
  type        = number
  description = "Set the maximum hpa pod replicas for the Gitlab Registry."
  default     = 10
}

variable "gitlab_hpa_max_replicas_shell" {
  type        = number
  description = "Set the maximum hpa pod replicas for the Gitlab Shell."
  default     = 10
}

variable "gitlab_hpa_max_replicas_kas" {
  type        = number
  description = "Set the maximum hpa pod replicas for the Gitlab Kas."
  default     = 10
}

variable "gitlab_hpa_max_replicas_sidekiq" {
  type        = number
  description = "Set the maximum hpa pod replicas for the Gitlab sidekiq."
  default     = 10
}

variable "gitlab_hpa_max_replicas_webservice" {
  type        = number
  description = "Set the maximum hpa pod replicas for the Gitlab webservice."
  default     = 10
}

variable "gitlab_webservice_startup_probe_enabled" {
  type        = bool
  description = "Add a startup probe to the Gitlab webservice container. The liveness probe starts only after the startup probe succeeds."
  default     = false
}

variable "gitlab_webservice_startup_probe_period_seconds" {
  type        = number
  description = "Seconds between two checks of the Gitlab webservice startup probe. Used only when gitlab_webservice_startup_probe_enabled is true."
  default     = 10
  validation {
    condition     = try(var.gitlab_webservice_startup_probe_period_seconds >= 1 && floor(var.gitlab_webservice_startup_probe_period_seconds) == var.gitlab_webservice_startup_probe_period_seconds, false)
    error_message = "Startup probe period must be a positive integer."
  }
}

variable "gitlab_webservice_startup_probe_timeout_seconds" {
  type        = number
  description = "Seconds after which a check of the Gitlab webservice startup probe times out. Used only when gitlab_webservice_startup_probe_enabled is true."
  default     = 5
  validation {
    condition     = try(var.gitlab_webservice_startup_probe_timeout_seconds >= 1 && floor(var.gitlab_webservice_startup_probe_timeout_seconds) == var.gitlab_webservice_startup_probe_timeout_seconds, false)
    error_message = "Startup probe timeout must be a positive integer."
  }
}

variable "gitlab_webservice_startup_probe_failure_threshold" {
  type        = number
  description = "Failed checks of the Gitlab webservice startup probe before the container is restarted. The container has period times threshold seconds to boot (300 with the defaults). Used only when gitlab_webservice_startup_probe_enabled is true."
  default     = 30
  validation {
    condition     = try(var.gitlab_webservice_startup_probe_failure_threshold >= 1 && floor(var.gitlab_webservice_startup_probe_failure_threshold) == var.gitlab_webservice_startup_probe_failure_threshold, false)
    error_message = "Startup probe failure threshold must be a positive integer."
  }
}

variable "gitlab_webservice_request_cpu" {
  type        = string
  description = "CPU request for the Gitlab webservice container (e.g., 300m or 1). Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_webservice_request_cpu == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?m?$", var.gitlab_webservice_request_cpu))
    error_message = "CPU request must be a valid Kubernetes CPU value (e.g., 300m, 1 or 1.5)."
  }
}

variable "gitlab_webservice_request_mem" {
  type        = string
  description = "Memory request for the Gitlab webservice container (e.g., 2.5G or 3Gi). Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_webservice_request_mem == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?(Ki|Mi|Gi|Ti|k|M|G|T)$", var.gitlab_webservice_request_mem))
    error_message = "Memory request must be a valid Kubernetes memory value (e.g., 2500M, 2.5G or 3Gi)."
  }
}

variable "gitlab_hpa_behavior_webservice" {
  type        = any
  description = "Scaling behavior of the Gitlab webservice HPA, written as the Kubernetes behavior block (scaleUp and scaleDown with stabilizationWindowSeconds and policies). It is merged over the chart default. Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_hpa_behavior_webservice == null ? true : try(length(setsubtract(keys(var.gitlab_hpa_behavior_webservice), ["scaleUp", "scaleDown"])) == 0 && length([for key, value in var.gitlab_hpa_behavior_webservice : key if value != null && !can(keys(value))]) == 0, false)
    error_message = "HPA behavior must be an object with only the scaleUp and scaleDown keys, each one an object."
  }
}

variable "gitlab_registry_request_cpu" {
  type        = string
  description = "CPU request for the Gitlab Registry container (e.g., 300m or 1). Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_registry_request_cpu == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?m?$", var.gitlab_registry_request_cpu))
    error_message = "CPU request must be a valid Kubernetes CPU value (e.g., 300m, 1 or 1.5)."
  }
}

variable "gitlab_registry_request_mem" {
  type        = string
  description = "Memory request for the Gitlab Registry container (e.g., 2.5G or 3Gi). Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_registry_request_mem == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?(Ki|Mi|Gi|Ti|k|M|G|T)$", var.gitlab_registry_request_mem))
    error_message = "Memory request must be a valid Kubernetes memory value (e.g., 2500M, 2.5G or 3Gi)."
  }
}

variable "gitlab_hpa_behavior_registry" {
  type        = any
  description = "Scaling behavior of the Gitlab Registry HPA, written as the Kubernetes behavior block (scaleUp and scaleDown with stabilizationWindowSeconds and policies). It is merged over the chart default. Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_hpa_behavior_registry == null ? true : try(length(setsubtract(keys(var.gitlab_hpa_behavior_registry), ["scaleUp", "scaleDown"])) == 0 && length([for key, value in var.gitlab_hpa_behavior_registry : key if value != null && !can(keys(value))]) == 0, false)
    error_message = "HPA behavior must be an object with only the scaleUp and scaleDown keys, each one an object."
  }
}

variable "gitlab_shell_request_cpu" {
  type        = string
  description = "CPU request for the Gitlab Shell container (e.g., 300m or 1). Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_shell_request_cpu == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?m?$", var.gitlab_shell_request_cpu))
    error_message = "CPU request must be a valid Kubernetes CPU value (e.g., 300m, 1 or 1.5)."
  }
}

variable "gitlab_shell_request_mem" {
  type        = string
  description = "Memory request for the Gitlab Shell container (e.g., 2.5G or 3Gi). Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_shell_request_mem == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?(Ki|Mi|Gi|Ti|k|M|G|T)$", var.gitlab_shell_request_mem))
    error_message = "Memory request must be a valid Kubernetes memory value (e.g., 2500M, 2.5G or 3Gi)."
  }
}

variable "gitlab_hpa_behavior_shell" {
  type        = any
  description = "Scaling behavior of the Gitlab Shell HPA, written as the Kubernetes behavior block (scaleUp and scaleDown with stabilizationWindowSeconds and policies). It is merged over the chart default. Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_hpa_behavior_shell == null ? true : try(length(setsubtract(keys(var.gitlab_hpa_behavior_shell), ["scaleUp", "scaleDown"])) == 0 && length([for key, value in var.gitlab_hpa_behavior_shell : key if value != null && !can(keys(value))]) == 0, false)
    error_message = "HPA behavior must be an object with only the scaleUp and scaleDown keys, each one an object."
  }
}

variable "gitlab_kas_request_cpu" {
  type        = string
  description = "CPU request for the Gitlab Kas container (e.g., 300m or 1). Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_kas_request_cpu == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?m?$", var.gitlab_kas_request_cpu))
    error_message = "CPU request must be a valid Kubernetes CPU value (e.g., 300m, 1 or 1.5)."
  }
}

variable "gitlab_kas_request_mem" {
  type        = string
  description = "Memory request for the Gitlab Kas container (e.g., 2.5G or 3Gi). Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_kas_request_mem == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?(Ki|Mi|Gi|Ti|k|M|G|T)$", var.gitlab_kas_request_mem))
    error_message = "Memory request must be a valid Kubernetes memory value (e.g., 2500M, 2.5G or 3Gi)."
  }
}

variable "gitlab_hpa_behavior_kas" {
  type        = any
  description = "Scaling behavior of the Gitlab Kas HPA, written as the Kubernetes behavior block (scaleUp and scaleDown with stabilizationWindowSeconds and policies). It is merged over the chart default. Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_hpa_behavior_kas == null ? true : try(length(setsubtract(keys(var.gitlab_hpa_behavior_kas), ["scaleUp", "scaleDown"])) == 0 && length([for key, value in var.gitlab_hpa_behavior_kas : key if value != null && !can(keys(value))]) == 0, false)
    error_message = "HPA behavior must be an object with only the scaleUp and scaleDown keys, each one an object."
  }
}

variable "gitlab_sidekiq_request_cpu" {
  type        = string
  description = "CPU request for the Gitlab sidekiq container (e.g., 300m or 1). Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_sidekiq_request_cpu == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?m?$", var.gitlab_sidekiq_request_cpu))
    error_message = "CPU request must be a valid Kubernetes CPU value (e.g., 300m, 1 or 1.5)."
  }
}

variable "gitlab_sidekiq_request_mem" {
  type        = string
  description = "Memory request for the Gitlab sidekiq container (e.g., 2.5G or 3Gi). Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_sidekiq_request_mem == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?(Ki|Mi|Gi|Ti|k|M|G|T)$", var.gitlab_sidekiq_request_mem))
    error_message = "Memory request must be a valid Kubernetes memory value (e.g., 2500M, 2.5G or 3Gi)."
  }
}

variable "gitlab_hpa_behavior_sidekiq" {
  type        = any
  description = "Scaling behavior of the Gitlab sidekiq HPA, written as the Kubernetes behavior block (scaleUp and scaleDown with stabilizationWindowSeconds and policies). It is merged over the chart default. Leave null to keep the chart default."
  default     = null
  validation {
    condition     = var.gitlab_hpa_behavior_sidekiq == null ? true : try(length(setsubtract(keys(var.gitlab_hpa_behavior_sidekiq), ["scaleUp", "scaleDown"])) == 0 && length([for key, value in var.gitlab_hpa_behavior_sidekiq : key if value != null && !can(keys(value))]) == 0, false)
    error_message = "HPA behavior must be an object with only the scaleUp and scaleDown keys, each one an object."
  }
}

variable "gitlab_monitoring_restrict_to_pod_subnet" {
  type        = bool
  description = "Restricrt access to the Gitlab monitoring paths (readiness, liveness and metrics) to the pod cidr. If you specify the 'gitlab_monitoring_allowed_cidrs' list, the pod subnet will be automatically added to the list to grant access to the probes."
  default     = true
}

variable "gitlab_monitoring_allowed_cidrs" {
  type        = list(string)
  description = "Set the list of the allowed CIDRs for the Gitlab monitoring paths (readiness, liveness and metrics)."
  default     = []
}

variable "gitlab_gitaly_max_unavailable" {
  type        = number
  description = "For PodDisruptionBudget, how many pods can be unavailable at one time for Gitaly StatefulSet"
  default     = 0
}

variable "gitlab_gitaly_request_cpu" {
  type        = string
  description = "CPU request for gitaly POD. Measurement unit needs to be specified. Default 100m."
  default     = "100m"
  validation {
    condition     = can(regex("^[0-9]+(m|\\.[0-9]+)$", var.gitlab_gitaly_request_cpu))
    error_message = "CPU request must be a valid Kubernetes CPU value (e.g., 100m or 0.1)."
  }
}

variable "gitlab_gitaly_request_mem" {
  type        = string
  description = "Memory request for gitaly POD. Measurement unit needs to be specified. Default 200Mi."
  default     = "200Mi"
  validation {
    condition     = can(regex("^[0-9]+(Mi|Gi|Ti|Ki)$", var.gitlab_gitaly_request_mem))
    error_message = "Memory request must be a valid Kubernetes memory value (e.g., 200Mi, 1Gi)."
  }
}

variable "cloud_nat_endpoint_independent_mapping" {
  type        = bool
  description = "Specifies if endpoint independent mapping is enabled."
  default     = false
}

variable "cloud_nat_min_ports_per_vm" {
  type        = string
  description = "Minimum number of ports allocated to a VM from this NAT config."
  default     = "64"
}

variable "cloud_nat_max_ports_per_vm" {
  type        = string
  description = "Maximum number of ports allocated to a VM from this NAT. This field can only be set when cloud_nat_dynamic_port_allocation is enabled.This will be ignored if cloud_nat_dynamic_port_allocation is set to false."
  default     = null
}

variable "cloud_nat_dynamic_port_allocation" {
  type        = bool
  description = "Enable Dynamic Port Allocation. If cloud_nat_min_ports_per_vm is set, cloud_nat_min_ports_per_vm must be set to a power of two greater than or equal to 32."
  default     = false
}

variable "cloud_nat_log_config_enable" {
  type        = bool
  description = "Indicates whether or not to export logs."
  default     = false
}

variable "cloud_nat_log_config_filter" {
  type        = string
  description = "Specifies the desired filtering of logs on this NAT. Valid values are: 'ERRORS_ONLY', 'TRANSLATIONS_ONLY', 'ALL'."
  default     = "ALL"
}

variable "gitlab_backup_job_nodeselector" {
  type        = map(string)
  description = "Map of node selector labels for backup jobs"
  default     = {}
}

variable "gitlab_backup_job_tolerations" {
  description = "List of tolerations for backup jobs"
  type = list(object({
    key      = string
    value    = string
    operator = string
    effect   = string
  }))
  default = []
}

variable "gitlab_log_level" {
  type        = string
  description = "Override the minimum log level for GitLab loggers. Valid values are either a value of 0 to 5, or the name of the log level. Default to an empty string, which keeps the chart's log level."
  default     = ""
  validation {
    condition = var.gitlab_log_level == "" || contains([
      "0", "1", "2", "3", "4", "5",
      "debug", "info", "warn", "error", "fatal", "unknown"
    ], lower(var.gitlab_log_level))
    error_message = "Log level must be empty, an integer between 0-5 or a valid log level (debug, info, warn, error, fatal, unknown). Case-insensitive."
  }
}

variable "gitlab_backup_job_volume_fsgroup_policy" {
  type        = string
  description = "Sets the fsGroupChangePolicy for the backup job volume. Supported values: 'OnRootMismatch', 'Always'. If not set, the fsGroupChangePolicy will not be specified."
  default     = ""
  validation {
    condition     = var.gitlab_backup_job_volume_fsgroup_policy == "" || contains(["OnRootMismatch", "Always"], var.gitlab_backup_job_volume_fsgroup_policy)
    error_message = "Value for fsGroupChangePolicy must be either OnRootMismatch or Always if specified."
  }
}
