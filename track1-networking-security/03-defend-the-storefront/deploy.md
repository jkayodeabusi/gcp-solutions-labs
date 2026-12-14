# Deploy T1·03 with Infrastructure Manager

Infrastructure Manager is Google's managed Terraform. It runs the plan and apply for you, keeps the state, and
deletes everything with one command. Run these steps in **Cloud Shell**, which already has `gcloud`.

There's one deployment, applied twice: `act = 1` (Part A, Act 1), then `act = 2` (Part B, Act 2). The break-it is a
third apply with `break_it = true`.

## 0. Variables for this session

```bash
export PROJECT_ID="your-lab-project-id"      # a project used only for this lab
export LOCATION="us-central1"                # Infrastructure Manager region
export SA_NAME="im-t103"
export SA="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
export SA_ID="projects/${PROJECT_ID}/serviceAccounts/${SA}"
export DEP="projects/${PROJECT_ID}/locations/${LOCATION}/deployments"
gcloud config set project "${PROJECT_ID}"
```

## 1. Turn on Infrastructure Manager and create its service account

```bash
gcloud services enable config.googleapis.com cloudresourcemanager.googleapis.com iam.googleapis.com serviceusage.googleapis.com
gcloud iam service-accounts create "${SA_NAME}" --display-name="Infrastructure Manager - T1-03 lab"
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${SA}" --role="roles/config.agent"
```

The lab project is a throwaway, so the shortcut is Owner on that project only:

```bash
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${SA}" --role="roles/owner"
```

If you'd rather grant narrow roles, the deployment needs these on the project:
- Service Usage Admin
- Compute Admin (load balancer) and Compute Security Admin (Cloud Armor)
- Certificate Manager Owner
- reCAPTCHA Enterprise Admin (the Fraud Defense keys)
- Cloud Run Admin and Cloud Functions Admin
- Storage Admin
- Service Account Admin and Service Account User
- Project IAM Admin (for the build service account's roles)
- Identity Platform Admin (Part B)
- Apigee Organization Admin and Service Networking Admin (only with `enable_apigee`)

## 2. Your inputs

```bash
cd track1-networking-security/03-defend-the-storefront
cp terraform/terraform.tfvars.example t103.tfvars
cloudshell edit t103.tfvars      # set project_id; keep act = 1 for now
```

Keep `t103.tfvars` outside the `terraform/` folder. Everything in that folder is uploaded as source, and `*.tfvars` is
git-ignored, so real IDs never reach your repo.

## 3. Part A (Act 1)

Preview first. It plans without changing anything:

```bash
gcloud infra-manager previews create "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-03-preview" \
  --service-account="${SA_ID}" --local-source="terraform" --inputs-file="t103.tfvars"
gcloud infra-manager previews describe "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-03-preview"
```

Apply:

```bash
gcloud infra-manager deployments apply "${DEP}/t1-03" \
  --service-account="${SA_ID}" --local-source="terraform" --inputs-file="t103.tfvars"
```

The first apply takes about 10 minutes, most of it the Cloud Run function build. Then read the outputs:

```bash
REV=$(gcloud infra-manager deployments describe "${DEP}/t1-03" --format="value(latestRevision)")
gcloud infra-manager revisions describe "${REV}" --format="yaml(applyResults.outputs)"
export STORE="http://$(gcloud compute addresses describe shop-lb-ip --global --format='value(address)')"
```

A new global load balancer takes a few minutes to answer everywhere. A `404` or `502` in the first minutes is normal.

**With a domain** (`domain = "sale.example.com"`): add the `dns_authorization_record` CNAME from the outputs to your
zone, and an A record for the domain pointing at `lb_ip`. Then watch the certificate go from `PROVISIONING` to
`ACTIVE` (up to an hour):

```bash
gcloud certificate-manager certificates describe shop-cert --format="value(managed.state)"
```

## 4. Part B (Act 2)

In `t103.tfvars`, set `act = 2` and run the same `deployments apply` command again. Infrastructure Manager makes a new
revision and changes only what differs: Identity Platform switches on and the Web Risk API is enabled. With
`enable_apigee = true`, the Apigee evaluation org is created too (30-60 minutes).

Then turn on Identity Platform's bot protection in **AUDIT** mode. The Terraform resource has no field for it yet, so
it's one REST call (from the Identity Platform reCAPTCHA guide,
<https://docs.cloud.google.com/identity-platform/docs/recaptcha-enterprise>):

```bash
curl -s -X PATCH \
  -H "Authorization: Bearer $(gcloud auth print-access-token)" \
  -H "X-Goog-User-Project: ${PROJECT_ID}" -H "Content-Type: application/json" \
  "https://identitytoolkit.googleapis.com/admin/v2/projects/${PROJECT_ID}/config?updateMask=recaptchaConfig" \
  -d '{"recaptchaConfig": {"emailPasswordEnforcementState": "AUDIT",
       "managedRules": [{"endScore": 0.3, "action": "BLOCK"}]}}'
```

AUDIT scores every sign-in and blocks nothing, so you can read the numbers first. When you're happy, run it again with
`"ENFORCE"`: any email-password sign-in without a valid token is then rejected.

## 5. Change something (the WAF and the break-it)

Edit `t103.tfvars` and run the same `deployments apply` again:
- **The WAF out of preview:** set `waf_preview = false` once the logs show no false positives.
- **The break-it:** set `break_it = true`, then back to `false`. `verify.md` walks through it.

## 6. Delete everything

```bash
gcloud infra-manager deployments delete "${DEP}/t1-03" --quiet
gcloud infra-manager previews delete "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-03-preview" --quiet
```

Then check the clean-up list in the guide (section 10) for anything Terraform can't remove.

## Plain Terraform instead (secondary path)

```bash
cd terraform && cp ../t103.tfvars terraform.tfvars
terraform init && terraform apply
# Part B: set act = 2 in terraform.tfvars and apply again. Clean up with: terraform destroy
```
