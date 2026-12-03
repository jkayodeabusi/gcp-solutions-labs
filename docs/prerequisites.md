# Prerequisites (all labs)

## 1. A project, ideally inside an organization

- **Minimum:** a Google Cloud project with billing enabled, where you're Owner. Every lab has a project-only mode.
- **Better:** an organization (Cloud Identity Free or Google Workspace) where you can create a folder for labs. Org
  mode shows the parts that only exist above a project: folders, org policies, Shared VPC and hierarchical firewall
  policies.

Use a **separate project per lab**, so cleanup is "delete the deployment" and nothing else is affected.

## 2. Budget alert (do this first)

*Billing → Budgets & alerts → Create budget.* Scope it to your lab projects, set a small monthly amount, and add
alerts at 50%, 90% and 100%. Budgets alert you; they don't stop spending. Delete the deployment when you finish
each session.

## 3. Cloud Shell

Every command in these labs runs in Cloud Shell (the `>_` icon in the console). It already has `gcloud`, `git` and
`terraform`, and it's authenticated as you.

## 4. Infrastructure Manager

Each lab's `deploy.md` shows how to:
- turn on the API (`config.googleapis.com`)
- create a service account with `roles/config.agent`, plus the roles that lab needs
- preview and apply a deployment.

Infrastructure Manager keeps the Terraform state for you. Its default Terraform version is 1.5.7, the latest free
tier version, so the labs are written for it.

## 5. Get the code

```bash
git clone <this repository's URL>
cd gcp-solutions-labs
```

## 6. Cleaning up

```bash
gcloud infra-manager deployments delete projects/PROJECT_ID/locations/LOCATION/deployments/DEPLOYMENT_ID
```

Delete the parts in reverse order (Part B before Part A). Each lab's README lists anything Terraform can't remove,
and what keeps billing if left behind. Every resource carries the label `lab = <episode>`, so
*Billing → Reports* filtered on that label shows whether anything is still running.
