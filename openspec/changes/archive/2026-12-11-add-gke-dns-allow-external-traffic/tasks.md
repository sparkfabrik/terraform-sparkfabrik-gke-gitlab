## 1. Add the input (one commit)

- [x] 1.1 In `variables.tf`, add `variable "gke_dns_allow_external_traffic"` next to `gke_enable_private_nodes`, with the type, default and description from design decision 2.
- [x] 1.2 In `main.tf`, `module "gke"`, add `dns_allow_external_traffic = var.gke_dns_allow_external_traffic` after `enable_private_nodes`, aligned with the block.
- [x] 1.3 Regenerate the inputs table in `README.md` between the `PRE-COMMIT-TERRAFORM DOCS HOOK` markers with terraform-docs in a container. Match the format of the last README change (`git show 5c432a5 -- README.md`); the only diff in the table must be the new row.
- [x] 1.4 In `CHANGELOG.md`, add `## [Unreleased]` above `## [3.1.1]` with `### Added` and one bullet: `` `gke_dns_allow_external_traffic` variable (default `null`) letting clients outside the VPC reach the GKE DNS endpoint of the control plane. ``
- [x] 1.5 Commit with subject `feat(gke): add an input for external traffic on the dns endpoint` and trailers `Refs: #5563` and `Assisted-by: claude-code/<your model ID>`.

## 2. Verify and hand back

- [x] 2.1 In a `hashicorp/terraform` container at the version `.github/workflows/test.yml` uses: `terraform init -backend=false`, `terraform validate`, `terraform fmt -check -recursive`, `terraform test`.
- [x] 2.2 In a container, `tflint --init && tflint -f compact` with the version `.github/workflows/tflint.yml` pins.
- [x] 2.3 Push the branch and read the pull request checks.
- [x] 2.4 Record each command's result and the pull request checks.
