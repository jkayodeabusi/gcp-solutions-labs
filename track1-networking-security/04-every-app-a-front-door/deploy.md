# Deploy T1·04 with Infrastructure Manager

Infrastructure Manager is Google's managed Terraform. It runs the plan and apply for you, keeps the state, and
deletes everything with one command. Run these steps in **Cloud Shell**, which already has `gcloud`.

There's one deployment, applied twice: `act = 1` (Part A, Act 1), then `act = 2` (Part B, Act 2). The break-its are
extra applies with `break_it = true` and `break_it_ssh = true`.

## 0. Variables for this session

```bash
export PROJECT_ID="your-lab-project-id"      # a project used only for this lab
export LOCATION="europe-west2"               # Infrastructure Manager region
export SA_NAME="im-t104"
export SA="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
export SA_ID="projects/${PROJECT_ID}/serviceAccounts/${SA}"
export DEP="projects/${PROJECT_ID}/locations/${LOCATION}/deployments"
gcloud config set project "${PROJECT_ID}"
```

## 1. Turn on Infrastructure Manager and create its service account

```bash
gcloud services enable config.googleapis.com cloudresourcemanager.googleapis.com iam.googleapis.com serviceusage.googleapis.com
gcloud iam service-accounts create "${SA_NAME}" --display-name="Infrastructure Manager - T1-04 lab"
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${SA}" --role="roles/config.agent"
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${SA}" --role="roles/owner"
```

Owner on a throwaway project is the shortcut. Narrow roles instead: Service Usage Admin, Cloud Run Admin, IAP Policy
Admin, Compute Admin, Project IAM Admin, Service Account User, Privileged Access
Manager Admin (Part B) and Managed Identities Admin (only with `enable_managed_ad`).

**Organization resources** (`enable_org_resources = true`) need roles at the organization, granted by an org admin to
the same service account:

```bash
export ORG_ID="123456789012"   # gcloud organizations list
for ROLE in roles/accesscontextmanager.policyEditor roles/iam.workforcePoolAdmin roles/orgpolicy.policyAdmin; do
  gcloud organizations add-iam-policy-binding "${ORG_ID}" --member="serviceAccount:${SA}" --role="${ROLE}"
done
gcloud access-context-manager policies list --organization="${ORG_ID}"   # the number is access_policy_id
```

No organization? Keep `enable_org_resources = false`. IAP, OS Login and PAM still work on the project alone, and the
guide shows the org steps in the console.

## 2. Your inputs

```bash
cd track1-networking-security/04-every-app-a-front-door
cp terraform/terraform.tfvars.example t104.tfvars
cloudshell edit t104.tfvars      # set project_id, app_users, ssh_users; keep act = 1 for now
```

Keep `t104.tfvars` outside the `terraform/` folder. Everything in that folder is uploaded as source, and `*.tfvars` is
git-ignored, so real IDs never reach your repo.

## 3. Part A (Act 1)

Preview first. It plans without changing anything:

```bash
gcloud infra-manager previews create "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-04-preview" \
  --service-account="${SA_ID}" --local-source="terraform" --inputs-file="t104.tfvars"
gcloud infra-manager previews describe "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-04-preview"
```

Apply (about 5 minutes):

```bash
gcloud infra-manager deployments apply "${DEP}/t1-04" \
  --service-account="${SA_ID}" --local-source="terraform" --inputs-file="t104.tfvars"
REV=$(gcloud infra-manager deployments describe "${DEP}/t1-04" --format="value(latestRevision)")
gcloud infra-manager revisions describe "${REV}" --format="yaml(applyResults.outputs)"
```

## 4. Part B (Act 2)

In `t104.tfvars`, set `act = 2`, fill in `pam_requesters` (and `pam_approvers`: another person), and run the same
`deployments apply` again. Infrastructure Manager changes only what differs: the PAM entitlement, the workforce pool
(org resources), and the Managed Microsoft AD domain (only with `enable_managed_ad`: about 60 minutes, billed per hour).

## 5. The break-its

Edit `t104.tfvars` and apply again. `verify.md` walks through both:
- **Act 3:** `break_it = true` adds the public copy of the app. Back to `false` removes it.
- **Mini break-it:** `break_it_ssh = true` with `contractor_ssh_public_key` set. Back to `false` restores OS Login.

## 6. Delete everything

```bash
gcloud infra-manager deployments delete "${DEP}/t1-04" --quiet
gcloud infra-manager previews delete "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-04-preview" --quiet
```

Then check the clean-up list in the guide (section 10) for what Terraform can't remove.

## Plain Terraform instead (secondary path)

```bash
cd terraform && cp ../t104.tfvars terraform.tfvars
terraform init && terraform apply
# Part B: set act = 2 in terraform.tfvars and apply again. Clean up with: terraform destroy
```
