# Deploy T1·01 with Infrastructure Manager

Infrastructure Manager is Google's managed Terraform: it runs the plan and apply for you, keeps the state, and
deletes everything in one command. Run these steps in **Cloud Shell** (it already has `gcloud`).

Part A (Act 1) goes first, then Part B (Act 2) builds on it. Delete in the opposite order.

## 0. Variables for this session

```bash
export PROJECT_ID="your-lab-project-id"      # a project used only for this lab
export LOCATION="us-central1"                # Infrastructure Manager region
export SA_NAME="im-t101"
export SA="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
export SA_ID="projects/${PROJECT_ID}/serviceAccounts/${SA}"
export DEP="projects/${PROJECT_ID}/locations/${LOCATION}/deployments"
gcloud config set project "${PROJECT_ID}"
```

## 1. Turn on Infrastructure Manager and create its service account

```bash
gcloud services enable config.googleapis.com cloudresourcemanager.googleapis.com iam.googleapis.com
gcloud iam service-accounts create "${SA_NAME}" --display-name="Infrastructure Manager - T1-01 lab"
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${SA}" --role="roles/config.agent"
```

Then give that service account the roles for your mode. You need permission to grant them.

**Project-only mode (default).** The lab project is a throwaway, so the shortcut is Owner on that project only:

```bash
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${SA}" --role="roles/owner"
```

If you also set `enable_org_policies = true`, the policies need **Organization Policy Administrator**. That role is
granted at the organization, so ask your org admin:

```bash
gcloud organizations add-iam-policy-binding ORG_ID --member="serviceAccount:${SA}" --role="roles/orgpolicy.policyAdmin"
```

**Org mode (`enable_org_resources = true`).** The deployment creates a folder tree, two projects and Shared VPC, so
the service account needs these roles. Grant them on the organization, or on the folder you pass as
`parent_folder_id` where the role allows it:

| Role | Where | Why |
|---|---|---|
| `roles/serviceusage.serviceUsageAdmin` | lab project | enable APIs |
| `roles/resourcemanager.folderAdmin` | org or parent folder | create the lab folders |
| `roles/resourcemanager.projectCreator` | org or parent folder | create the host and service projects |
| `roles/billing.user` | billing account | link the new projects to billing |
| `roles/orgpolicy.policyAdmin` | organization | set the three org policies |
| `roles/resourcemanager.tagAdmin` + `roles/resourcemanager.tagUser` | organization | create and attach the secure tags |
| `roles/compute.xpnAdmin` | org or parent folder | Shared VPC host and attachment |
| `roles/compute.orgFirewallPolicyAdmin` + `roles/compute.orgSecurityResourceAdmin` | org or parent folder | hierarchical firewall policy and its association |

The service account owns the projects it creates, so it needs nothing more inside them.

## 2. Your inputs

```bash
cd track1-networking-security/01-leave-the-data-centre
cp part-a/terraform/terraform.tfvars.example part-a.tfvars
cp part-b/terraform/terraform.tfvars.example part-b.tfvars
cloudshell edit part-a.tfvars      # set project_id, deployer_member, and the mode
```

Keep the `.tfvars` files outside the `terraform/` folders. Everything in those folders is uploaded as source, and
`*.tfvars` is git-ignored so real IDs never reach your repo.

## 3. Part A (Act 1)

Preview first. It plans without changing anything:

```bash
gcloud infra-manager previews create "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-01-part-a-preview" \
  --service-account="${SA_ID}" --local-source="part-a/terraform" --inputs-file="part-a.tfvars"
gcloud infra-manager previews describe "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-01-part-a-preview"
```

Apply:

```bash
gcloud infra-manager deployments apply "${DEP}/t1-01-part-a" \
  --service-account="${SA_ID}" --local-source="part-a/terraform" --inputs-file="part-a.tfvars"
```

Read the outputs. You need `host_project_id` and `workload_project_id` for Part B:

```bash
REV=$(gcloud infra-manager deployments describe "${DEP}/t1-01-part-a" --format="value(latestRevision)")
gcloud infra-manager revisions describe "${REV}" --format="yaml(applyResults.outputs)"
```

In project-only mode both are your `PROJECT_ID`. In org mode they are the two new projects.

## 4. Part B (Act 2)

Put Part A's outputs into `part-b.tfvars` (and the same `prefix`, `region` and mode), then:

```bash
gcloud infra-manager deployments apply "${DEP}/t1-01-part-b" \
  --service-account="${SA_ID}" --local-source="part-b/terraform" --inputs-file="part-b.tfvars"
```

The HA VPN tunnels and BGP sessions take a minute or two to come up after the apply finishes.

## 5. Change something (the break-its)

Edit the `.tfvars` file and run the same `deployments apply` command again. Infrastructure Manager makes a new
revision and changes only what differs. `verify.md` walks through each break-it.

## 6. Delete everything

Part B first, because it reads Part A's network:

```bash
gcloud infra-manager deployments delete "${DEP}/t1-01-part-b" --quiet
gcloud infra-manager deployments delete "${DEP}/t1-01-part-a" --quiet
gcloud infra-manager previews delete "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-01-part-a-preview" --quiet
```

Check the cleanup list in the guide (section 10) for anything Terraform can't remove.

## Plain Terraform instead (secondary path)

```bash
cd part-a/terraform && cp ../../part-a.tfvars terraform.tfvars
terraform init && terraform apply
# then the same in part-b/terraform; destroy in reverse: part-b first
```

You then hold the state file yourself, and it contains the VPN shared secret. Keep it out of git (the repo's
`.gitignore` already does).
