# terraform-sparkfabrik-gke-gitlab

This module creates a reslient and fault tolerant GitLab installation using Google
Kubernetes Engine (GKE) as the computing environment and the following services for storing
data:
- CloudSQL for PostgreSQL
- Memorystore for Redis
- Cloud Storage

![GitLab on GKE architecture diagram](img/arch.png)

## Usage
There are examples included in the [examples](./examples/) folder but simple usage is as follows:

```hcl
module "gke-gitlab" {
  source                     = "terraform-google-modules/gke-gitlab/google"
  project_id                 = "<PROJECT ID>"
  certmanager_email          = "test@example.com"
}
```

Then perform the following commands on the root folder:

- `terraform init` to get the plugins
- `terraform plan` to see the infrastructure plan
- `terraform apply` to apply the infrastructure build
- `terraform destroy` to destroy the built infrastructure

To upgrade from 3.x to 4.0.0, follow [UPGRADING.md](UPGRADING.md).


 <!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| certmanager\_email | Email used to retrieve SSL certificates from Let's Encrypt. Required when cert-manager issues the Ingress certificates (gitlab\_ingress\_configure\_certmanager, which follows gitlab\_enable\_certmanager when null) or, on helm\_chart\_version 10.0 or later, the Gateway API certificates (gitlab\_gateway\_api\_configure\_certmanager). Default to null. | `string` | `null` | no |
| cloud\_nat\_dynamic\_port\_allocation | Enable Dynamic Port Allocation. If cloud\_nat\_min\_ports\_per\_vm is set, cloud\_nat\_min\_ports\_per\_vm must be set to a power of two greater than or equal to 32. | `bool` | `false` | no |
| cloud\_nat\_endpoint\_independent\_mapping | Specifies if endpoint independent mapping is enabled. | `bool` | `false` | no |
| cloud\_nat\_log\_config\_enable | Indicates whether or not to export logs. | `bool` | `false` | no |
| cloud\_nat\_log\_config\_filter | Specifies the desired filtering of logs on this NAT. Valid values are: 'ERRORS\_ONLY', 'TRANSLATIONS\_ONLY', 'ALL'. | `string` | `"ALL"` | no |
| cloud\_nat\_max\_ports\_per\_vm | Maximum number of ports allocated to a VM from this NAT. This field can only be set when cloud\_nat\_dynamic\_port\_allocation is enabled.This will be ignored if cloud\_nat\_dynamic\_port\_allocation is set to false. | `string` | `null` | no |
| cloud\_nat\_min\_ports\_per\_vm | Minimum number of ports allocated to a VM from this NAT config. | `string` | `"64"` | no |
| domain | Domain for hosting gitlab functionality (ie mydomain.com would access gitlab at gitlab.mydomain.com) | `string` | `""` | no |
| gcp\_existing\_db\_secret\_name | Setup the GCP secret name where to retrieve the password value that will be used for postgres DB. In case an empty string is passed,a random value will be filled in a default gcp secret named gitlab-db-password | `string` | `""` | no |
| gcp\_existing\_incomingmail\_secret\_name | Only if Incoming Mail is enabled. Setup the GCP secret name where to retrieve the configuration that will be used for Incoming Mail Configuration. | `string` | `""` | no |
| gcp\_existing\_omniauth\_secret\_name | Only if Omniauth is enabled. Setup the GCP secret name where to retrieve the configuration that will be used for Omniauth Configuration. | `string` | `""` | no |
| gcp\_existing\_servicedesk\_secret\_name | Only if Service Desk is enabled. Setup the GCP secret name where to retrieve the configuration that will be used for Service Desk Configuration. | `string` | `""` | no |
| gcp\_existing\_smtp\_secret\_name | Only if STMP is enabled. Setup the GCP secret name where to retrieve the password value that will be used for Smtp Account. | `string` | `""` | no |
| gcs\_bucket\_age\_backup\_sc\_change | When the backup lifecycle is enabled, set the number of days after the storage class changes | `number` | `30` | no |
| gcs\_bucket\_allow\_force\_destroy | Allows full cleanup of buckets by disabling any deletion safe guards | `bool` | `false` | no |
| gcs\_bucket\_backup\_duration | When the backup lifecycle is enabled, set the number of days after which the backup files are deleted | `number` | `120` | no |
| gcs\_bucket\_enable\_backup\_lifecycle\_rule | Enable lifecycle rule for backup bucket | `bool` | `false` | no |
| gcs\_bucket\_num\_newer\_version | When the bucket versioning is enabled, Delete noncurrent versions of objects if there are X newer versions of the object in the bucket. Objects subject to this rule are permanently deleted and cannot be recovered. | `number` | `2` | no |
| gcs\_bucket\_soft\_delete\_retention | The duration in seconds that soft-deleted objects in the bucket will be retained and cannot be permanently deleted.The value must be in between 604800(7 days) and 7776000(90 days). Note: To disable the soft delete policy on a bucket, This field must be set to 0 | `number` | `0` | no |
| gcs\_bucket\_storage\_class | Bucket storage class. Supported values include: STANDARD, MULTI\_REGIONAL, REGIONAL, NEARLINE, COLDLINE, ARCHIVE | `string` | `"STANDARD"` | no |
| gcs\_bucket\_target\_storage\_class | The target Storage Class of objects affected by this Lifecycle Rule. Supported values include: STANDARD, MULTI\_REGIONAL, REGIONAL, NEARLINE, COLDLINE, ARCHIVE. | `string` | `"COLDLINE"` | no |
| gcs\_bucket\_versioned\_files\_duration | When the bucket versioning is enabled, Delete noncurrent versions of objects after they've been noncurrent for X days. Objects subject to this rule are permanently deleted and cannot be recovered. | `number` | `120` | no |
| gcs\_bucket\_versioning | Setup Object Storage versioning for all Bucket created. | `bool` | `true` | no |
| gitab\_enable\_migrations | Enable migrations sub chart | `bool` | `true` | no |
| gitab\_enable\_prom\_exporter | Enable gitlab prometheus exporter | `bool` | `false` | no |
| gitlab\_address\_name | Name of the address to use for GitLab ingress | `string` | `""` | no |
| gitlab\_backup\_extra\_args | Add a string of extra arguments for the gitlab backup-utility. | `string` | `""` | no |
| gitlab\_backup\_job\_nodeselector | Map of node selector labels for backup jobs | `map(string)` | `{}` | no |
| gitlab\_backup\_job\_tolerations | List of tolerations for backup jobs | <pre>list(object({<br>    key      = string<br>    value    = string<br>    operator = string<br>    effect   = string<br>  }))</pre> | `[]` | no |
| gitlab\_backup\_job\_volume\_fsgroup\_policy | Sets the fsGroupChangePolicy for the backup job volume. Supported values: 'OnRootMismatch', 'Always'. If not set, the fsGroupChangePolicy will not be specified. | `string` | `""` | no |
| gitlab\_backup\_pv\_size | Set the size of the additional storage for Backup TAR Creation | `number` | `100` | no |
| gitlab\_db\_name | Instance name for the GitLab Postgres database. | `string` | `"gitlab-db"` | no |
| gitlab\_enable\_backup\_pv | Enable additional storage for TAR backup creation of any appreciable size | `bool` | `false` | no |
| gitlab\_enable\_certmanager | Choose whether to Install certmanager through Gitlab Helm Chart. Default to true. | `bool` | `true` | no |
| gitlab\_enable\_cron\_backup | Choose whether to enable Gitlab Scheduled Backups. Default to true. | `bool` | `true` | no |
| gitlab\_enable\_gateway\_api | Choose whether to expose GitLab through the Gateway API instead of the NGINX Ingress. Helm chart 10.0 and later enable it by default, so it stays disabled here to keep the NGINX Ingress. Default to false. | `bool` | `false` | no |
| gitlab\_enable\_gateway\_certificate | Choose whether to create the regional Certificate Manager certificates used by the GKE Gateway: one certificate and one DNS authorization per GitLab host. Create the records in the gitlab\_gateway\_certificate\_dns\_records output so the certificates become active. It can be enabled while the NGINX Ingress still serves traffic. Default to false. | `bool` | `false` | no |
| gitlab\_enable\_incoming\_mail | Enable Gitlab Incoming Mail Service | `bool` | `false` | no |
| gitlab\_enable\_ingress | Choose whether the GitLab chart creates its Ingress resources (global.ingress.enabled). Set it to false when GitLab is exposed through the Gateway API and no Ingress controller runs, so cert-manager does not keep renewing certificates for unused Ingresses. It also sets global.ingress.tls.enabled, so with false the chart creates no self-signed wildcard certificate for the Ingresses. Default to true. | `bool` | `true` | no |
| gitlab\_enable\_omniauth | Choose whether to enable Gitlab Omniauth integration. Default to false. | `bool` | `false` | no |
| gitlab\_enable\_registry | Choose whether to enable Gitlab Container registry. Default to false. | `bool` | `false` | no |
| gitlab\_enable\_restore\_pv | Enable additional storage for TAR Restoration creation of any appreciable size | `bool` | `false` | no |
| gitlab\_enable\_service\_desk | Enable Gitlab Service Desk | `bool` | `false` | no |
| gitlab\_enable\_service\_ping | Enable Gitlab Service Ping | `bool` | `true` | no |
| gitlab\_enable\_shell\_load\_balancer | Choose whether to expose GitLab Shell (SSH) on port 22 of the GitLab IP through its own regional external proxy Network Load Balancer, and disable the chart's GitLab Shell TCPRoute. The module creates the load balancer, a firewall rule for it and a ClusterIP Service with standalone network endpoint groups of the GitLab Shell pods. Requires gke\_proxy\_only\_subnet\_cidr and gitlab\_install\_ingress\_nginx = false. Default to false. | `bool` | `false` | no |
| gitlab\_enable\_smtp | Setup Gitlab email address to send email. | `bool` | `false` | no |
| gitlab\_gateway\_api\_configure\_certmanager | Choose whether cert-manager issues the certificate used by the Gateway API listeners. On helm\_chart\_version 10.0 or later it requires certmanager\_email: the chart creates the ACME Issuer for these certificates also when gitlab\_enable\_gateway\_api is false. Default to false. | `bool` | `false` | no |
| gitlab\_gateway\_api\_envoy\_min\_available | Minimum number of Envoy proxy pods that must stay available during voluntary disruptions such as a node drain. When set, the chart's Envoy Gateway creates a PodDisruptionBudget for the Envoy proxy. It must be lower than gitlab\_gateway\_api\_envoy\_replicas, or node drains are blocked. It has no effect unless gitlab\_enable\_gateway\_api and gitlab\_gateway\_api\_install\_envoy are true. Leave null to create no PodDisruptionBudget. | `number` | `null` | no |
| gitlab\_gateway\_api\_envoy\_replicas | Number of Envoy proxy replicas run by the chart's Envoy Gateway. Every request through the Gateway API crosses these pods, so use at least 2 to keep serving during a node drain. It has no effect unless gitlab\_enable\_gateway\_api and gitlab\_gateway\_api\_install\_envoy are true. Leave null to keep the Envoy Gateway default of one replica. | `number` | `null` | no |
| gitlab\_gateway\_api\_install\_envoy | Choose whether to install Envoy Gateway as the Gateway API implementation. When gitlab\_enable\_gateway\_api is false, it installs only the Envoy Gateway controller and its CRDs, with no Gateway: use this state as the first step of a rollback to the NGINX Ingress, so the controller removes the Envoy proxy before a second apply uninstalls it. The module installs the Envoy Gateway CRDs from the configured chart version and never deletes them. GKE must supply the Gateway API CRDs, so it requires gke\_gateway\_api\_channel = CHANNEL\_STANDARD and helm\_chart\_version 10.3 or later. GKE does not serve TCPRoute, so the chart's GitLab Shell route is disabled: expose SSH with gitlab\_enable\_shell\_load\_balancer. Default to false. | `bool` | `false` | no |
| gitlab\_gitaly\_disk\_size | Setup persistent disk size for gitaly data in GB. Default 100 GB | `number` | `100` | no |
| gitlab\_gitaly\_max\_unavailable | For PodDisruptionBudget, how many pods can be unavailable at one time for Gitaly StatefulSet | `number` | `0` | no |
| gitlab\_gitaly\_request\_cpu | CPU request for gitaly POD. Measurement unit needs to be specified. Default 100m. | `string` | `"100m"` | no |
| gitlab\_gitaly\_request\_mem | Memory request for gitaly POD. Measurement unit needs to be specified. Default 200Mi. | `string` | `"200Mi"` | no |
| gitlab\_gke\_gateway | Expose GitLab HTTPS through a GKE Gateway of class gke-l7-regional-external-managed on the GitLab IP, in front of the chart's Envoy Gateway. cloud\_armor\_policy\_name is the name of an existing regional Cloud Armor policy in the same project and region, attached to the Envoy backend. backend\_timeout\_sec is the load balancer backend timeout: the total time allowed for an HTTP response and the maximum lifetime of a WebSocket connection. envoy\_listener\_mode sets how the chart's Envoy listeners serve the plain HTTP traffic from the load balancer: http (chart 10.3 or later) makes them HTTP on port 80 and replaces the chart's ClientTrafficPolicies with one Gateway-wide policy; external\_tls\_termination (chart 10.6 or later) uses the chart's global.gatewayApi.externalTlsTermination. log\_sample\_rate turns on the load balancer request logs for the Envoy backends, with the fraction of requests to log between 0 and 1 (1 logs every request, 0 turns logging off); null leaves the logging setting unmanaged. Cloud Armor verdicts appear only in these logs. Requires gke\_gateway\_api\_channel = CHANNEL\_STANDARD, gke\_proxy\_only\_subnet\_cidr, gitlab\_enable\_gateway\_certificate, gitlab\_enable\_gateway\_api, gitlab\_gateway\_api\_install\_envoy and gitlab\_install\_ingress\_nginx = false. Default to null. | <pre>object({<br>    cloud_armor_policy_name = optional(string)<br>    backend_timeout_sec     = optional(number, 3600)<br>    envoy_listener_mode     = optional(string, "http")<br>    log_sample_rate         = optional(number)<br>  })</pre> | `null` | no |
| gitlab\_hpa\_behavior\_kas | Scaling behavior of the Gitlab Kas HPA, written as the Kubernetes behavior block (scaleUp and scaleDown with stabilizationWindowSeconds and policies). It is merged over the chart default. Leave null to keep the chart default. | `any` | `null` | no |
| gitlab\_hpa\_behavior\_registry | Scaling behavior of the Gitlab Registry HPA, written as the Kubernetes behavior block (scaleUp and scaleDown with stabilizationWindowSeconds and policies). It is merged over the chart default. Leave null to keep the chart default. | `any` | `null` | no |
| gitlab\_hpa\_behavior\_shell | Scaling behavior of the Gitlab Shell HPA, written as the Kubernetes behavior block (scaleUp and scaleDown with stabilizationWindowSeconds and policies). It is merged over the chart default. Leave null to keep the chart default. | `any` | `null` | no |
| gitlab\_hpa\_behavior\_sidekiq | Scaling behavior of the Gitlab sidekiq HPA, written as the Kubernetes behavior block (scaleUp and scaleDown with stabilizationWindowSeconds and policies). It is merged over the chart default. Leave null to keep the chart default. | `any` | `null` | no |
| gitlab\_hpa\_behavior\_webservice | Scaling behavior of the Gitlab webservice HPA, written as the Kubernetes behavior block (scaleUp and scaleDown with stabilizationWindowSeconds and policies). It is merged over the chart default. Leave null to keep the chart default. | `any` | `null` | no |
| gitlab\_hpa\_max\_replicas\_kas | Set the maximum hpa pod replicas for the Gitlab Kas. | `number` | `10` | no |
| gitlab\_hpa\_max\_replicas\_registry | Set the maximum hpa pod replicas for the Gitlab Registry. | `number` | `10` | no |
| gitlab\_hpa\_max\_replicas\_shell | Set the maximum hpa pod replicas for the Gitlab Shell. | `number` | `10` | no |
| gitlab\_hpa\_max\_replicas\_sidekiq | Set the maximum hpa pod replicas for the Gitlab sidekiq. | `number` | `10` | no |
| gitlab\_hpa\_max\_replicas\_webservice | Set the maximum hpa pod replicas for the Gitlab webservice. | `number` | `10` | no |
| gitlab\_hpa\_min\_replicas\_kas | Set the minimum hpa pod replicas for the Gitlab Kas. | `number` | `2` | no |
| gitlab\_hpa\_min\_replicas\_registry | Set the minimum hpa pod replicas for the Gitlab Registry. | `number` | `2` | no |
| gitlab\_hpa\_min\_replicas\_shell | Set the minimum hpa pod replicas for the Gitlab Shell. | `number` | `2` | no |
| gitlab\_hpa\_min\_replicas\_sidekiq | Set the minimum hpa pod replicas for the Gitlab sidekiq. | `number` | `1` | no |
| gitlab\_hpa\_min\_replicas\_webservice | Set the minimum hpa pod replicas for the Gitlab webservice. | `number` | `2` | no |
| gitlab\_incoming\_imap\_host | Imap server address for the Incoming Mail | `string` | `""` | no |
| gitlab\_incoming\_imap\_port | Imap Port for the Incoming Mail Host | `number` | `993` | no |
| gitlab\_incoming\_imap\_user | Imap server user for Incoming Mail Imap server | `string` | `""` | no |
| gitlab\_incoming\_mail\_address | Email Address for Incoming Mail Service | `string` | `""` | no |
| gitlab\_incoming\_mail\_k8s\_secret | Kubernetes secret name for storing Incoming Mail account password | `string` | `"gitlab-incomingmail-secret"` | no |
| gitlab\_ingress\_configure\_certmanager | Choose whether the chart configures cert-manager for the Ingress certificates (global.ingress.configureCertmanager). Set it to true with gitlab\_enable\_certmanager = false when a cert-manager installed outside the chart issues the Ingress certificates. Default to null, which follows gitlab\_enable\_certmanager. | `bool` | `null` | no |
| gitlab\_ingress\_nginx\_min\_available | Minimum number of NGINX Ingress controller pods that must stay available during voluntary disruptions such as a node drain, set on the controller PodDisruptionBudget. It must be lower than gitlab\_ingress\_nginx\_replicas, which is two replicas when null, or node drains are blocked. It has no effect when gitlab\_install\_ingress\_nginx is false. Leave null to keep the chart default. | `number` | `null` | no |
| gitlab\_ingress\_nginx\_replicas | Number of NGINX Ingress controller replicas. It has no effect when gitlab\_install\_ingress\_nginx is false. Leave null to keep the chart default. | `number` | `null` | no |
| gitlab\_install\_grafana | Choose whether to install a Grafana instance using the Gitlab chart. Default to false. | `bool` | `false` | no |
| gitlab\_install\_ingress\_nginx | Choose whether to install the ingress nginx controller in the cluster. Default to true. | `bool` | `true` | no |
| gitlab\_install\_kas | Choose whether to install the Gitlab agent server in the cluster. Default to false. If enabled with gitlab\_kas\_hostname variable empty, kas address will be defaulted to kas.<domain\_variable\_value> (i.e. for domain set to example.com, kas will be enabled to kas.example.com) | `bool` | `false` | no |
| gitlab\_install\_prometheus | Choose whether to install a Prometheus instance using the Gitlab chart. Default to false. | `bool` | `false` | no |
| gitlab\_install\_runner | Choose whether to install the gitlab runner in the cluster | `string` | `true` | no |
| gitlab\_kas\_hostname | Gitlab custom hostname KAS. If set, this hostname is used with domain set in domain variable (i.e. my\_kas\_hostname.example.com) | `string` | `""` | no |
| gitlab\_kas\_request\_cpu | CPU request for the Gitlab Kas container (e.g., 300m or 1). Leave null to keep the chart default. | `string` | `null` | no |
| gitlab\_kas\_request\_mem | Memory request for the Gitlab Kas container (e.g., 2.5G or 3Gi). Leave null to keep the chart default. | `string` | `null` | no |
| gitlab\_log\_level | Override the minimum log level for GitLab loggers. Valid values are either a value of 0 to 5, or the name of the log level. Default to an empty string, which keeps the chart's log level. | `string` | `""` | no |
| gitlab\_monitoring\_allowed\_cidrs | Set the list of the allowed CIDRs for the Gitlab monitoring paths (readiness, liveness and metrics). | `list(string)` | `[]` | no |
| gitlab\_monitoring\_restrict\_to\_pod\_subnet | Restricrt access to the Gitlab monitoring paths (readiness, liveness and metrics) to the pod cidr. If you specify the 'gitlab\_monitoring\_allowed\_cidrs' list, the pod subnet will be automatically added to the list to grant access to the probes. | `bool` | `true` | no |
| gitlab\_namespace | Setup  the Kubernetes Namespace where to install gitlab | `string` | `"gitlab"` | no |
| gitlab\_registry\_request\_cpu | CPU request for the Gitlab Registry container (e.g., 300m or 1). Leave null to keep the chart default. | `string` | `null` | no |
| gitlab\_registry\_request\_mem | Memory request for the Gitlab Registry container (e.g., 2.5G or 3Gi). Leave null to keep the chart default. | `string` | `null` | no |
| gitlab\_restore\_pv\_size | Set the size of the additional storage for Backup TAR Restoration Process | `number` | `100` | no |
| gitlab\_schedule\_cron\_backup | Setup Cron Job for Gitlab Scheduled Backup using unix-cron string format. Default to '0 1 \* \* \*' (Everyday at 1 AM). | `string` | `"0 1 * * *"` | no |
| gitlab\_service\_desk\_imap\_host | Imap server address for the Service Desk | `string` | `""` | no |
| gitlab\_service\_desk\_imap\_port | Imap Port for the Service Desk Mail Host | `number` | `993` | no |
| gitlab\_service\_desk\_imap\_user | Imap server user for Service Desk Imap Service | `string` | `""` | no |
| gitlab\_service\_desk\_k8s\_secret | Kubernetes secret name for storing Service Desk Mail account password | `string` | `"gitlab-servicedesk-secret"` | no |
| gitlab\_service\_desk\_mail\_address | Email Address for Service Desk Service | `string` | `""` | no |
| gitlab\_shell\_load\_balancer\_idle\_timeout\_sec | Idle timeout in seconds of the GitLab Shell (SSH) load balancer: it closes a connection that carries no data for this long. It has no effect when gitlab\_enable\_shell\_load\_balancer is false. Default to 3600. | `number` | `3600` | no |
| gitlab\_shell\_request\_cpu | CPU request for the Gitlab Shell container (e.g., 300m or 1). Leave null to keep the chart default. | `string` | `null` | no |
| gitlab\_shell\_request\_mem | Memory request for the Gitlab Shell container (e.g., 2.5G or 3Gi). Leave null to keep the chart default. | `string` | `null` | no |
| gitlab\_sidekiq\_request\_cpu | CPU request for the Gitlab sidekiq container (e.g., 300m or 1). Leave null to keep the chart default. | `string` | `null` | no |
| gitlab\_sidekiq\_request\_mem | Memory request for the Gitlab sidekiq container (e.g., 2.5G or 3Gi). Leave null to keep the chart default. | `string` | `null` | no |
| gitlab\_smtp\_user | Setup email sender address for Gitlab smtp server to send emails. | `string` | `"user@example.com"` | no |
| gitlab\_time\_zone | Setup timezone for gitlab containers | `string` | `"Europe/Rome"` | no |
| gitlab\_webservice\_request\_cpu | CPU request for the Gitlab webservice container (e.g., 300m or 1). Leave null to keep the chart default. | `string` | `null` | no |
| gitlab\_webservice\_request\_mem | Memory request for the Gitlab webservice container (e.g., 2.5G or 3Gi). Leave null to keep the chart default. | `string` | `null` | no |
| gitlab\_webservice\_startup\_probe\_enabled | Add a startup probe to the Gitlab webservice container. The liveness probe starts only after the startup probe succeeds. | `bool` | `false` | no |
| gitlab\_webservice\_startup\_probe\_failure\_threshold | Failed checks of the Gitlab webservice startup probe before the container is restarted. The container has period times threshold seconds to boot (300 with the defaults). Used only when gitlab\_webservice\_startup\_probe\_enabled is true. | `number` | `30` | no |
| gitlab\_webservice\_startup\_probe\_period\_seconds | Seconds between two checks of the Gitlab webservice startup probe. Used only when gitlab\_webservice\_startup\_probe\_enabled is true. | `number` | `10` | no |
| gitlab\_webservice\_startup\_probe\_timeout\_seconds | Seconds after which a check of the Gitlab webservice startup probe times out. Used only when gitlab\_webservice\_startup\_probe\_enabled is true. | `number` | `5` | no |
| gke\_add\_master\_webhook\_firewall\_rules | Create firewall rules to allow GKE master to communicate with cluster nodes for webhook functionality. Default true | `bool` | `true` | no |
| gke\_additional\_node\_pools | Additional node pools to create in the cluster. Each pool may set `enable_private_nodes` (bool) to control whether its nodes are private (internal IP only) or public (ephemeral external IPs); when omitted the pool inherits the cluster-level `gke_enable_private_nodes`. | `list(map(any))` | `[]` | no |
| gke\_auto\_repair | Enable auto repair for the cluster. Default true | `bool` | `true` | no |
| gke\_auto\_scaling | Enable auto scaling for the cluster. Default true | `bool` | `true` | no |
| gke\_auto\_upgrade | Enable auto upgrade for the cluster. Default true | `bool` | `true` | no |
| gke\_cluster\_autoscaling | Setup Profile and Resources for Cluster Autoscaler - BALANCED (Default Profile) or OPTIMIZE UTILIZATION (Prioritize optimizing utilization of resources) | <pre>object({<br>    enabled             = bool<br>    auto_repair         = bool<br>    auto_upgrade        = bool<br>    autoscaling_profile = string<br>    min_cpu_cores       = number<br>    max_cpu_cores       = number<br>    min_memory_gb       = number<br>    max_memory_gb       = number<br>    gpu_resources       = list(object({ resource_type = string, minimum = number, maximum = number }))<br>  })</pre> | <pre>{<br>  "auto_repair": true,<br>  "auto_upgrade": true,<br>  "autoscaling_profile": "BALANCED",<br>  "enabled": false,<br>  "gpu_resources": [],<br>  "max_cpu_cores": 0,<br>  "max_memory_gb": 0,<br>  "min_cpu_cores": 0,<br>  "min_memory_gb": 0<br>}</pre> | no |
| gke\_cluster\_resource\_labels | The GCE resource labels (a map of key/value pairs) to be applied to the cluster | `map(string)` | `{}` | no |
| gke\_datapath | The desired datapath provider for this cluster. By default, DATAPATH\_PROVIDER\_UNSPECIFIED enables the IPTables-based kube-proxy implementation. ADVANCED\_DATAPATH enables Dataplane-V2 feature. | `string` | `"DATAPATH_PROVIDER_UNSPECIFIED"` | no |
| gke\_disk\_replication | Setup replication type for disk persistent volune. Possible values none or regional-pd. Default to none. | `string` | `"none"` | no |
| gke\_disk\_size\_gb | Define the size of the disk of the cluster. Default 100 | `number` | `100` | no |
| gke\_disk\_type | Define the type of the disk of the cluster. Default pd-balanced | `string` | `"pd-balanced"` | no |
| gke\_dns\_allow\_external\_traffic | Allow traffic from outside Google Cloud on the DNS-based endpoint of the GKE control plane. Clients still need IAM permissions on the cluster. Default to null, which leaves the cluster setting unchanged. | `bool` | `null` | no |
| gke\_enable\_backup\_agent | Whether Backup for GKE agent is enabled for this cluster. | `bool` | `false` | no |
| gke\_enable\_cloudrun | Enable Google Cloudrun on GKE Cluster. Default false | `bool` | `false` | no |
| gke\_enable\_image\_stream | Google Container File System (gcfs) has to be enabled for image streaming to be active. Needs image\_type to be set to COS\_CONTAINERD. | `bool` | `false` | no |
| gke\_enable\_pod\_security\_policy | Enable Pod Security Policy for the cluster. Default false | `bool` | `false` | no |
| gke\_enable\_private\_nodes | Whether nodes have internal IP addresses only (private nodes) at the cluster level. When true, the cluster defaults to private nodes; individual node pools can still opt out via `gke_node_pool_enable_private_nodes` or the `enable_private_nodes` key in `gke_additional_node_pools`. Set to false to give nodes ephemeral (public) external IPs by default. | `bool` | `true` | no |
| gke\_enable\_secret\_sync | Whether the GKE Secret Sync add-on is enabled on the cluster. It syncs Secret Manager secrets into Kubernetes Secrets. | `bool` | `false` | no |
| gke\_gateway\_api\_channel | Gateway API channel of the GKE cluster: CHANNEL\_STANDARD installs the standard Gateway API CRDs and enables the GKE Gateway controller, CHANNEL\_DISABLED disables it. GKE does not support the experimental channel. Default to null, which leaves the cluster setting unchanged. | `string` | `null` | no |
| gke\_gce\_pd\_csi\_driver | Enable GCE Persistent Disk CSI Driver for GKE Cluster. Default true | `bool` | `true` | no |
| gke\_gitaly\_pv\_labels | The GITALY Persistent Volume labels (a map of key/value pairs comma separeted) to match against when choosing a volume to bind. This is used in the PersistentVolumeClaim selector section | `map(string)` | `{}` | no |
| gke\_google\_group\_rbac\_mail | The name of the RBAC security group for use with Google security groups in Kubernetes RBAC. Group name must be in format gke-security-groups@yourdomain.com | `string` | `"null"` | no |
| gke\_image\_type | Define the image type of the cluster. Default COS\_CONTAINERD | `string` | `"COS_CONTAINERD"` | no |
| gke\_location\_policy | Location policy specifies the algorithm used when scaling-up the node pool. Location policy is supported only in 1.24.1+ clusters.Supported values BALANCED or ANY. Default BALANCED | `string` | `"BALANCED"` | no |
| gke\_machine\_type | Machine type used for the node-pool | `string` | `"n1-standard-4"` | no |
| gke\_maintenance\_end\_time | End time for GKE maintenance window in RFC3339 format. | `string` | `"1970-01-01T04:30:00Z"` | no |
| gke\_maintenance\_recurrence | Recurrence rule for the GKE maintenance window in RRULE format. | `string` | `"FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR"` | no |
| gke\_maintenance\_start\_time | Start time for GKE maintenance window in RFC3339 format. | `string` | `"1970-01-01T00:30:00Z"` | no |
| gke\_master\_ipv4\_cidr\_block | The /28 CIDR of the GKE control plane (hosted master) private network. Set this for private clusters so the master-webhook firewall rule sources from the control-plane range; when null the module falls back to the node subnet CIDR, which is only populated when cluster firewall rules are enabled. Leave null for public clusters without a private control plane. | `string` | `null` | no |
| gke\_max\_node\_count | Define the maximum number of nodes of the autoscaling cluster. Default 5 | `number` | `5` | no |
| gke\_min\_node\_count | Define the minimum number of nodes of the autoscaling cluster. Default 1 | `number` | `1` | no |
| gke\_monitoring\_enable\_managed\_prometheus | Whether Google Managed Service for Prometheus managed collection is enabled on the cluster. | `bool` | `false` | no |
| gke\_monitoring\_enabled\_components | Monitoring components to enable when managed collection is on. Defaults to SYSTEM\_COMPONENTS so enabling managed Prometheus does not disable GKE system metrics. Only applied when gke\_monitoring\_enable\_managed\_prometheus is true. | `list(string)` | <pre>[<br>  "SYSTEM_COMPONENTS"<br>]</pre> | no |
| gke\_node\_count | Define the number of nodes of the cluster. Default 1 | `number` | `1` | no |
| gke\_node\_pool\_description | Description of the node pool for the GitLab cluster | `string` | `"Gitlab Cluster"` | no |
| gke\_node\_pool\_enable\_private\_nodes | Override `enable_private_nodes` for the default GitLab node pool. When null the pool inherits the cluster-level `gke_enable_private_nodes`. Set to false to give this pool ephemeral (public) external IPs, or true to force private nodes. | `bool` | `null` | no |
| gke\_node\_pool\_name | Name of the node pool for the GitLab cluster | `string` | `"gitlab"` | no |
| gke\_node\_pools\_labels | Map of maps containing node labels by node-pool name | `map(map(string))` | <pre>{<br>  "all": {},<br>  "default-node-pool": {}<br>}</pre> | no |
| gke\_node\_pools\_taints | Map of lists containing node taints by node-pool name | `map(list(object({ key = string, value = string, effect = string })))` | <pre>{<br>  "gitlab": []<br>}</pre> | no |
| gke\_nodes\_subnet\_cidr | Cidr range to use for gitlab GKE nodes subnet | `string` | `"10.10.0.0/16"` | no |
| gke\_pods\_subnet\_cidr | Cidr range to use for gitlab GKE pods subnet | `string` | `"10.30.0.0/16"` | no |
| gke\_preemptible | Enable preemptible nodes for the cluster. Default false | `bool` | `false` | no |
| gke\_proxy\_only\_subnet\_cidr | CIDR of the regional proxy-only subnet used by the GKE Gateway regional load balancer and by the GitLab Shell load balancer. When set, the module creates the subnet in the GitLab VPC. The GKE Gateway controller creates the firewall rule that admits it to Envoy, the module the one that admits it to GitLab Shell. Default to null. | `string` | `null` | no |
| gke\_sc\_gitlab\_backup\_disk | Storage class for Perstistent Volume used for extra space in Backup Cron Job . Default pd-sdd. | `string` | `"standard"` | no |
| gke\_sc\_gitlab\_restore\_disk | Storage class for Perstistent Volume used for extra space in Backup Restore Job. Default pd-sdd. | `string` | `"standard"` | no |
| gke\_services\_subnet\_cidr | Cidr range to use for gitlab GKE services subnet | `string` | `"10.20.0.0/16"` | no |
| gke\_storage\_class | Default storage class for GKE Cluster. Default pd-sdd | `string` | `"pd-ssd"` | no |
| gke\_storage\_class\_reclaim\_policy | Set storage class reclaim policy. Default Retain | `string` | `"Retain"` | no |
| gke\_version | Version of GKE to use for the GitLab cluster | `string` | `"latest"` | no |
| helm\_chart\_version | Helm chart version to install during deployment - Default Gitlab 18.2.4 | `string` | `"9.2.4"` | no |
| postgresql\_availability\_type | The availability type of the Cloud SQL instance, high availability (REGIONAL) or single zone (ZONAL). | `string` | `"REGIONAL"` | no |
| postgresql\_backup\_retained\_count | Numeber of postgres backup to be retained. Default 30. | `number` | `"30"` | no |
| postgresql\_backup\_start\_time | HH:MM format time indicating when postgres backup configuration starts. | `string` | `"02:00"` | no |
| postgresql\_database\_flags | List of database flags for Cloud SQL instance. Each item must be an object with 'name' and 'value'. | <pre>list(object({<br>    name  = string<br>    value = string<br>  }))</pre> | `[]` | no |
| postgresql\_db\_random\_suffix | Sets random suffix at the end of the Cloud SQL instance name. | `bool` | `false` | no |
| postgresql\_del\_protection | Whether or not to allow Terraform to destroy the instance. Unless this field is set to false in Terraform state, a terraform destroy or terraform apply command that deletes the instance will fail. | `bool` | `true` | no |
| postgresql\_disk\_size | he size of data disk, in GB. Size of a running instance cannot be reduced but can be increased. Default to 100 GB | `number` | `"100"` | no |
| postgresql\_disk\_type | The type of postgresql data disk: PD\_SSD or PD\_HDD. | `string` | `"PD_SSD"` | no |
| postgresql\_enable\_backup | Setup if postgres backup configuration is enabled.Default true | `bool` | `true` | no |
| postgresql\_tier | (Required) The machine type to use.Postgres supports only shared-core machine types, and custom machine types such as db-custom-2-13312 | `string` | `"db-custom-2-8192"` | no |
| postgresql\_version | The PostgreSQL version to use. It must match the GitLab version installed by helm\_chart\_version: GitLab 18.x requires PostgreSQL 16.5 or later, GitLab 19.x requires PostgreSQL 17. Raising the version upgrades the Cloud SQL instance in place and cannot be undone. | `string` | `"POSTGRES_16"` | no |
| project\_id | GCP Project to deploy resources | `string` | n/a | yes |
| redis\_maintenance\_policy | Weekly maintenance window of the Redis instance: the day (MONDAY to SUNDAY) and the start time in UTC. The window lasts one hour. When null, Memorystore can run maintenance at any time. Default to null. | <pre>object({<br>    day = string<br>    start_time = object({<br>      hours   = number<br>      minutes = optional(number, 0)<br>      seconds = optional(number, 0)<br>      nanos   = optional(number, 0)<br>    })<br>  })</pre> | `null` | no |
| redis\_maxmemory\_gb | Set a Max memory usage limit for Redis specified in GiB. | `number` | `0.8` | no |
| redis\_size | Redis memory size in GiB. | `number` | `1` | no |
| redis\_tier | The service tier of the instance. Must be one of these values BASIC and STANDARD\_HA | `string` | `"STANDARD_HA"` | no |
| redis\_version | The version of Redis software. GitLab 19.0 and later require REDIS\_7\_0 or higher. Raising the version upgrades the instance in place, lowering it replaces the instance. | `string` | `"REDIS_7_0"` | no |
| region | GCP region to deploy resources to | `string` | `"europe-west1"` | no |

## Outputs

| Name | Description |
|------|-------------|
| buckets\_random\_suffix | The random suffix used to have unique bucket names. |
| cluster\_ca\_certificate | Certification Authority of the GKE cluster API server that GitLab is deployed in. |
| cluster\_endpoint | Endpoint of the GKE cluster API server that GitLab is deployed in. |
| cluster\_location | Location of the GKE cluster that GitLab is deployed in. |
| cluster\_name | Name of the GKE cluster that GitLab is deployed in. |
| created\_bucket\_names | The list of the created buckets. |
| gitlab\_address | IP address where you can connect to your GitLab instance |
| gitlab\_database\_name | The name of the Cloud SQL database instance used by GitLab. |
| gitlab\_gateway\_certificate\_dns\_records | DNS records, keyed by host role (gitlab, kas, registry), that the DNS zone owner must create so the GKE Gateway certificate becomes active and keeps renewing. If a DNS authorization is ever replaced, its record changes and must be updated in the zone. |
| gitlab\_namespace | The namespace where Gitlab is installed. |
| gitlab\_network\_selflink | The self link of the network used by the GKE cluster. |
| gitlab\_subnet\_selflink | The self link of the subnet used by the GKE cluster. |
| gitlab\_url | URL where you can access your GitLab instance |
| gke\_service\_account | The service account used by the GKE cluster. |
| root\_password\_instructions | Instructions for getting the root user's password for initial setup |
| service\_account\_id | The id of the default service account |

 <!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->

## Requirements

Before this module can be used on a project, you must ensure that the following pre-requisites are fulfilled:

1. Terraform is [installed](#software-dependencies) on the machine where Terraform is executed.
2. The Service Account you execute the module with has the right [permissions](#configure-a-service-account).

The [project factory](https://github.com/terraform-google-modules/terraform-google-project-factory) can be used to provision projects with the correct APIs active.

### Software Dependencies
### Terraform
- [Terraform](https://www.terraform.io/downloads.html) 1.4 or later
- [terraform-provider-google](https://github.com/terraform-providers/terraform-provider-google) plugin v7.39.0 or later, before v9
- [terraform-provider-kubernetes](https://github.com/hashicorp/terraform-provider-kubernetes) plugin v3.0 or later, before v4

### Configure a Service Account
In order to execute this module you must have a Service Account with the
following project roles:
- roles/owner

## Install

### Terraform
Be sure you have the correct Terraform version (1.4 or later), you can choose the binary here:
- https://releases.hashicorp.com/terraform/

## File structure
The project has the following folders and files:

- /: root folder
- /examples: examples for using this module
- /helpers: Helper scripts
- /test: Folders with files for testing the module (see Testing section on this file)
- /main.tf: main file for this module, contains all the resources to create
- /variables.tf: all the variables for the module
- /output.tf: the outputs of the module
- /README.md: this file
