# Upgrading

## From 3.x to 4.0.0

Version 4.0.0 moves the module to the google provider v7 or v8 and the kubernetes provider v3. It also moves the upstream GKE module from 37.x to 47.1. With unchanged inputs, the upgrade updates the cluster node service account in place and, depending on your inputs, the cluster in place. On the deployment checked below, it destroyed or replaced nothing.

The steps below were checked with `terraform plan` on an existing production deployment of this module with managed Prometheus on, using google `7.46.2` and kubernetes `3.6.0`. With google v8 (`8.12.0`) the module validates and its tests pass, but no plan was run against a real cluster.

### 1. Raise the provider pins in your root module

Set these constraints in the `required_providers` block of the root module that calls this module:

```hcl
terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 7.39.0, < 9.0.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = ">= 7.39.0, < 9.0.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 3.0, < 4"
    }
  }
}
```

A narrower range inside these bounds also works, for example `>= 7.39.0, < 8.0.0` to stay on google v7.

The module itself needs Terraform 1.4 or later. Raise your root's `required_version` to `>= 1.7` only if you add the `removed` and `import` blocks from step 5, which need Terraform 1.7.

### 2. Update only the google, google-beta and kubernetes lock entries

`terraform init -upgrade` raises every provider in `.terraform.lock.hcl` to the newest version its constraint allows, not only the three above. That can add plan diffs unrelated to this upgrade. To change only the three providers:

1. Delete the `provider "registry.terraform.io/hashicorp/google"`, `provider "registry.terraform.io/hashicorp/google-beta"` and `provider "registry.terraform.io/hashicorp/kubernetes"` blocks from `.terraform.lock.hcl`.
2. Run `terraform init` without `-upgrade`. Terraform picks the newest allowed versions of those three providers and keeps every other provider at its locked version.
3. `terraform init` records the package checksums (`h1:`) of your own platform only. If your team or CI runs Terraform on other platforms, add theirs, for example `terraform providers lock -platform=linux_amd64 -platform=linux_arm64 hashicorp/google hashicorp/google-beta hashicorp/kubernetes`.
4. Commit the updated lock file.

### 3. Remove the Istio inputs

Remove `gke_enable_istio_addon` and `gke_istio_auth` from the module call. The upstream GKE module no longer supports the Istio add-on, and Terraform rejects the two arguments with an "Unsupported argument" error.

### 4. Review the expected plan

With unchanged inputs, the plan updates up to two resources of this module in place. On the checked deployment it destroyed or replaced nothing:

- **The GKE cluster.** With `gke_monitoring_enable_managed_prometheus = true`, the plan adds `auto_monitoring_config { scope = "NONE" }`. The upstream module adds this block whenever managed Prometheus is on, and `NONE` keeps auto-monitoring off, as before. When the cluster has a `node_pool_auto_config` block, the plan can also show `resource_manager_tags = {}` under it. The upstream module passes no tags, and the provider plans that as an empty map. No tags are added or removed. These tags apply only to node pools that the cluster autoscaler creates later.
- **The cluster node service account.** The plan adds a `description` and sets `display_name` to the account ID. Only these labels change: the email, the IAM bindings and the nodes that use the account stay the same.

GKE runs one operation at a time on a cluster. While the cluster update runs, which can take a few minutes, other cluster operations such as upgrades wait. After the apply, a new plan can show the `resource_manager_tags = {}` line again, because the provider reads an empty tag map back as null. Applying it again sends the same empty tag map to GKE.

The refresh section of the plan ("Objects have changed outside of Terraform") lists new computed attributes of the google v7 schema, such as `deletion_policy`. They are not changes to apply.

### 5. Keep Kubernetes service accounts managed by upstream workload-identity

This step applies only if your root module also calls `terraform-google-modules/kubernetes-engine/google//modules/workload-identity`, at 47.1 or later, with the default `use_existing_k8s_sa = false`. Since 44.3.0 that module manages the Kubernetes service account as `kubernetes_service_account_v1.main` instead of `kubernetes_service_account.main`. The kubernetes provider cannot move state between the two types, v3 included, and 47.1.0 removed the `moved` block that tried to. Without action, the plan destroys the service account and creates it again. The new object gets a new UID, which breaks the Workload Identity tokens of running pods.

Forget the old address without deleting the object, and import the same object under the new type:

```hcl
# Stop tracking the service account under its old resource type, without deleting it.
removed {
  from = module.my_workload_identity.kubernetes_service_account.main

  lifecycle {
    destroy = false
  }
}

# Adopt the same service account under its new resource type.
import {
  to = module.my_workload_identity.kubernetes_service_account_v1.main[0]
  id = "my-namespace/my-service-account"
}
```

When the module call is optional, for example `count = var.enabled ? 1 : 0`, add the instance key to `to` and import only where the module exists. A `from` address takes no instance keys:

```hcl
removed {
  from = module.my_workload_identity.kubernetes_service_account.main

  lifecycle {
    destroy = false
  }
}

import {
  for_each = var.enabled ? toset(["my-namespace/my-service-account"]) : toset([])
  to       = module.my_workload_identity[0].kubernetes_service_account_v1.main[0]
  id       = each.value
}
```

The plan then shows the old address as "will no longer be managed by Terraform, but will not be destroyed" and the new one as "will be imported", with no attribute change. Remove both blocks after the apply.

### 6. Check namespaces managed by your root module

With the kubernetes provider v3, a `kubernetes_namespace_v1` that sets no `annotations` can plan an in-place change `annotations = {} -> null`, because the state written by v2 holds an empty map. Nothing changes on the namespace. To remove the diff, set an empty map in the resource:

```hcl
resource "kubernetes_namespace_v1" "example" {
  metadata {
    annotations = {}
    name        = "example"
  }
}
```

The Kubernetes resources of this module did not show this diff.

### 7. Enable Secret Sync

After the upgrade is applied, set `gke_enable_secret_sync = true` to turn on the GKE Secret Sync add-on. The plan changes one setting of the cluster in place, `secret_sync_config.enabled` from `false` to `true`.

The upstream module does not expose the Secret Sync rotation settings yet ([upstream pull request #2718](https://github.com/terraform-google-modules/terraform-google-kubernetes-engine/pull/2718)), so this module does not either.
