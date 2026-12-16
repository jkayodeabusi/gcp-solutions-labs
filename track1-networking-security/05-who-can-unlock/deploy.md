# Deploy T1·05 with Infrastructure Manager (and kubectl)

Two halves:
- **Google Cloud side, as code:** Infrastructure Manager (Google's managed Terraform) builds the network, the
  Autopilot cluster, the fleet's Cloud Service Mesh, Pub/Sub, CA Service (gated) and, in Act 2, the partner path.
- **Kubernetes side:** the YAML in `k8s/`, applied with `kubectl` from Cloud Shell, one file per hop.

## 0. Variables for this session

```bash
export PROJECT_ID="your-lab-project-id"      # a project used only for this lab
export LOCATION="europe-west1"               # Infrastructure Manager region
export SA_NAME="im-t105"
export SA="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
export SA_ID="projects/${PROJECT_ID}/serviceAccounts/${SA}"
export DEP="projects/${PROJECT_ID}/locations/${LOCATION}/deployments"
gcloud config set project "${PROJECT_ID}"
```

## 1. Turn on Infrastructure Manager and create its service account

```bash
gcloud services enable config.googleapis.com cloudresourcemanager.googleapis.com iam.googleapis.com serviceusage.googleapis.com
gcloud iam service-accounts create "${SA_NAME}" --display-name="Infrastructure Manager - T1-05 lab"
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${SA}" --role="roles/config.agent"
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${SA}" --role="roles/owner"
```

Owner on a throwaway project is the shortcut. Narrow roles instead: Service Usage Admin, Kubernetes Engine Admin,
GKE Hub Admin, Compute Admin, Pub/Sub Admin, Project IAM Admin, Service Account User, Service Directory Admin (Part B)
and CA Service Admin (only with `enable_cas`).

## 2. Your inputs

```bash
cd track1-networking-security/05-who-can-unlock
cp terraform/terraform.tfvars.example t105.tfvars
cloudshell edit t105.tfvars      # set project_id; decide enable_service_mesh NOW (see below); keep act = 1
```

**Decide the mesh before the first apply.** `enable_service_mesh = true` turns on the fleet's managed mesh *before*
the cluster is created, so the cluster picks it up. Turning it on later means re-creating the cluster. Most of the
episode (mTLS, the authorization policy, the break-it, timeouts) needs it.

## 3. Part A (Act 1): Google Cloud side

```bash
gcloud infra-manager previews create "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-05-preview" \
  --service-account="${SA_ID}" --local-source="terraform" --inputs-file="t105.tfvars"
gcloud infra-manager deployments apply "${DEP}/t1-05" \
  --service-account="${SA_ID}" --local-source="terraform" --inputs-file="t105.tfvars"
REV=$(gcloud infra-manager deployments describe "${DEP}/t1-05" --format="value(latestRevision)")
gcloud infra-manager revisions describe "${REV}" --format="yaml(applyResults.outputs)"
```

About 10-15 minutes, most of it the cluster. With the mesh on, wait until the fleet reports it ready (another 5-10
minutes after the cluster):

```bash
gcloud container fleet mesh describe --project "${PROJECT_ID}"   # controlPlaneManagement and dataPlaneManagement: ACTIVE
```

## 4. Part A (Act 1): Kubernetes side, one hop at a time

```bash
gcloud container clusters get-credentials fleet-platform --region europe-west1 --project "${PROJECT_ID}"
kubectl apply -f k8s/00-namespace.yaml
kubectl apply -f k8s/10-workloads.yaml
kubectl get pods -n fleet          # with the mesh: every pod shows an extra container (the sidecar)
kubectl apply -f k8s/20-gateway.yaml
```

With the mesh on, also:

```bash
kubectl apply -f k8s/40-mtls-strict.yaml
kubectl apply -f k8s/50-authz-unlock.yaml
kubectl apply -f k8s/60-resilience.yaml
```

The Gateway's load balancer takes about 5 minutes to get an address:

```bash
kubectl get gateway platform -n fleet -o jsonpath='{.status.addresses[0].value}'; echo
```

Pods created before the mesh was ready have no sidecar. Restart them: `kubectl rollout restart deployment -n fleet`.

## 5. Part B (Act 2): the partner path

Apply the Act 2 network policies (the fire doors): `kubectl apply -f k8s/30-network-policy.yaml`.

Then in `t105.tfvars`, set `act = 2` and run the same `deployments apply` again. It adds the vehicle-status producer, the
service attachment, the partner VPC with its endpoint, and the Service Directory namespace.

## 6. The break-its

Both are `kubectl` changes. `verify.md` walks through them:
- **Act 3:** `kubectl delete -f k8s/50-authz-unlock.yaml`, then put it back with `kubectl apply`.
- **Mini break-it:** `kubectl apply -f k8s/breakit/maps-no-timeout.yaml`, then re-apply `k8s/60-resilience.yaml`.

## 7. Delete everything

Delete the Gateway first, so GKE removes its load balancer, then the deployment:

```bash
kubectl delete -f k8s/20-gateway.yaml --ignore-not-found
gcloud infra-manager deployments delete "${DEP}/t1-05" --quiet
gcloud infra-manager previews delete "projects/${PROJECT_ID}/locations/${LOCATION}/previews/t1-05-preview" --quiet
```

Then check the clean-up list in the guide (section 10).

## Plain Terraform instead (secondary path)

```bash
cd terraform && cp ../t105.tfvars terraform.tfvars
terraform init && terraform apply
# Part B: set act = 2 in terraform.tfvars and apply again. Clean up with: terraform destroy (after deleting the Gateway)
```
