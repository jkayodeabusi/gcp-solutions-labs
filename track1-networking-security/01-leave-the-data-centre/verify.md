# Prove it works, then break it (safely)

Run these in Cloud Shell after Part A and Part B are deployed. Every check has an expected result. If you see
something else, the fix is usually in the "If not" line.

```bash
export HOST="..."        # Part A output host_project_id
export WL="..."          # Part A output workload_project_id (same as HOST in project-only mode)
export REGION="us-central1" ZONE="us-central1-a" P="logi"
ssh_wl()   { gcloud compute ssh "$1" --zone "$ZONE" --project "$WL"   --tunnel-through-iap --command "$2"; }
ssh_host() { gcloud compute ssh "$1" --zone "$ZONE" --project "$HOST" --tunnel-through-iap --command "$2"; }
GPU_IP=$(gcloud compute instances describe gpu-train-sim --zone "$ZONE" --project "$WL" --format="value(networkInterfaces[0].networkIP)")
BUCKET_OBJ="gs://${WL}-t101-training-data/datasets/route-history.csv"
```

SSH goes through Identity-Aware Proxy (a T1·04 badge), because no VM in this lab has an external IP. You need
**IAP-secured Tunnel User** and **Compute OS Login** on the project. As project Owner you already have both.

---

## Act 1

### 1 · Resource Manager (org mode)

```bash
gcloud resource-manager folders list --folder="FOLDER_ID_FROM_lab_folder_OUTPUT"
gcloud projects describe "$WL" --format="value(parent)"
```

**Expect:** three folders (`shared`, `prod`, `nonprod`), and the workload project's parent is the `prod` folder.
In project-only mode there is no tree. Look at *IAM & Admin → Manage resources* to see where your project sits.

### 2 · Organization Policy Service (org mode, or `enable_org_policies = true`)

Try to break the rules, on purpose:

```bash
# A VM with an external IP (gcloud adds one unless you say --no-address)
gcloud compute instances create test-public-ip --zone "$ZONE" --project "$WL" --machine-type e2-micro \
  --subnet "projects/${HOST}/regions/${REGION}/subnetworks/${P}-integration"

# A bucket on the wrong continent
gcloud storage buckets create "gs://${WL}-wrong-continent" --location europe-west1 --project "$WL"

# The default network (org mode: the projects were created after the policy)
gcloud compute networks list --project "$WL"
```

**Expect:**
- The VM is refused with `constraints/compute.managed.vmExternalIpAccess` violated.
- The bucket is refused by `constraints/gcp.resourceLocations`.
- No network called `default`.

**If not:** policies can take a few minutes to take effect, so wait and try again. In project-only mode, the default
network was made before the policy, because org policies aren't retroactive. Delete it from the lab project only
(*VPC network → VPC networks → default → Delete*, after deleting its firewall rules). That's the "inventory first"
lesson.

### 3 · VPC & Shared VPC

```bash
gcloud compute networks describe "${P}-prod-vpc" --project "$HOST" --format="value(routingConfig.routingMode)"
gcloud compute networks subnets list --network "${P}-prod-vpc" --project "$HOST" \
  --format="table(name,ipCidrRange,privateIpGoogleAccess)"
gcloud compute shared-vpc associated-projects list "$HOST"     # org mode
gcloud compute networks subnets get-iam-policy "${P}-integration" --region "$REGION" --project "$HOST"
```

**Expect:**
- Routing mode `GLOBAL`.
- Four subnets from one plan, with no overlaps: apps, integration, gpu-training and serverless.
- In org mode, the workload project is attached.
- Network User is granted on the subnet. No one has it on the whole host project.

### 4 · Cloud NGFW Essentials (needs Part B's GPU VM)

```bash
ssh_wl integration-app "ping -c 3 -W 2 ${GPU_IP}"                  # the lateral hop
ssh_host warehouse-history "ping -c 3 -W 2 ${GPU_IP}"              # an allowed internal ping
```

**Expect:** the integration app gets 100% packet loss. The warehouse server gets replies, so the block is the
`deny-integration-to-gpu` rule and not the implied deny. To see the rule fire, open *Logs Explorer* and filter
`jsonPayload.rule_details.reference:"deny-integration-to-gpu"`.

---

## Act 2

### 5 · Cloud Router

```bash
gcloud compute routers get-status "${P}-transit-router" --region "$REGION" --project "$HOST" \
  --format="yaml(result.bgpPeerStatus[].name,result.bgpPeerStatus[].status,result.bestRoutes[].destRange)"
gcloud compute routers get-status "${P}-onprem-sim-router" --region "$REGION" --project "$HOST" \
  --format="yaml(result.bestRoutes[].destRange)"
```

**Expect:**
- Both BGP peers on the transit router are `UP`, and it has learned `192.168.10.0/24` from on-prem.
- The on-prem router has learned only what the transit router advertises: `10.10.0.0/16`, `10.30.0.0/16` and the
  transit range.

### 6 · Cloud NAT

```bash
ssh_wl integration-app "timeout 20 curl -sI https://deb.debian.org | head -1"   # integration: NAT serves it
ssh_wl gpu-train-sim   "timeout 20 curl -sI https://deb.debian.org >/dev/null; echo exit=\$?"   # GPU subnet: no NAT
gcloud compute addresses list --project "$HOST" --filter="name~carrier-nat" --format="table(name,address,status)"
```

**Expect:**
- The integration app gets `HTTP/... 200` from the internet, through NAT.
- The GPU VM gets nothing and `exit=124`, because NAT serves only the integration subnet.
- Two reserved NAT IPs show `IN_USE`. Those are the short, stable list for the carrier.

To see the translations, filter *Logs Explorer* on `resource.type="nat_gateway"`.

### 7 · Private Google Access (the AI workload)

```bash
ssh_wl gpu-train-sim "gcloud storage cat ${BUCKET_OBJ}"
ssh_wl gpu-train-sim "curl -s -o /dev/null -w '%{http_code}\n' -m 10 https://${REGION}-aiplatform.googleapis.com/"
```

**Expect:**
- The dataset prints.
- Vertex AI's endpoint answers with an HTTP code (any code means it's reachable).

The VM has no external IP and no NAT, so Private Google Access is the only way out to Google APIs.

### 8 · Serverless VPC access (Direct VPC egress)

```bash
gcloud run jobs execute dispatch-reach-check --region "$REGION" --project "$WL" --wait
gcloud logging read 'resource.type="cloud_run_job" AND resource.labels.job_name="dispatch-reach-check"' \
  --project "$WL" --limit 5 --format="value(textPayload)"
ssh_wl integration-app "timeout 10 curl -s http://192.168.10.10/history.csv; echo exit=\$?"
```

**Expect:**
- The job prints the warehouse CSV and `dispatch -> warehouse: OK`. Cloud Run reached on-prem through the serverless
  subnet with no connector, and the firewall let it through because of its `dispatch` network tag.
- The integration app gets `exit=124`, because the `deny-to-warehouses` rule blocks everything without the tag.

### 9 · Cloud Interconnect (explain only)

There's nothing to test without a provider. HA VPN carries the warehouse traffic in this lab. If you turned on
`enable_partner_interconnect`, check that both attachments exist and wait for the provider:

```bash
gcloud compute interconnects attachments list --project "$HOST" --format="table(name,edgeAvailabilityDomain,state)"
```

**Expect:** two attachments in different edge availability domains, both `PENDING_PARTNER`.

### 10 · Cloud VPN (HA VPN)

```bash
gcloud compute vpn-tunnels list --project "$HOST" --format="table(name,vpnGatewayInterface,status,detailedStatus)"
```

**Expect:** four tunnels (two per side), one per interface, all `ESTABLISHED`.

### 11 · Network Connectivity Center

```bash
gcloud network-connectivity spokes list --project "$HOST" --format="table(name,group,state)"
ssh_wl   gpu-train-sim "curl -s -m 5 http://192.168.10.10/history.csv"              # prod (edge) -> on-prem (centre)
ssh_host nonprod-probe "curl -s -m 5 http://192.168.10.10/history.csv"              # non-prod (edge) -> on-prem
ssh_wl   gpu-train-sim "ping -c 3 -W 2 10.30.0.10; echo exit=\$?"                   # prod (edge) -> non-prod (edge)
```

**Expect:**
- Four spokes: prod and nonprod in `edge`, transit and onprem-vpn in `center`.
- Both environments read the warehouse history.
- The prod-to-non-prod ping fails. Non-prod's firewall allows it, so the missing piece is the route: edge spokes
  never reach each other.

To see the two route tables, open *Network Connectivity → Network Connectivity Center → logi-hub → Routes*.

---

## Break it: Act 3, the night it broke

The production GPU subnet has no NAT, so only an explicit Private Google Access setting gets the training job to its
dataset.

1. In `part-b.tfvars`, set `gpu_subnet_private_google_access = false`. Run the Part B `deployments apply` again.
2. Replay the job's dataset read, **with a deadline**:

   ```bash
   ssh_wl gpu-train-sim "timeout 60 gcloud storage cat ${BUCKET_OBJ}; echo exit=\$?"
   ```

   **Expect:** nothing for 60 seconds, then `exit=124`. The request has nowhere to go. Without `timeout`, the client
   and the job keep retrying. That is the nine hours.
3. **The dev accident (optional).** In `part-a.tfvars`, set `integration_private_google_access = false` and apply
   Part A. Then run:

   ```bash
   ssh_wl integration-app "curl -s -o /dev/null -w '%{http_code}\n' -m 10 https://storage.googleapis.com/storage/v1/b"
   ```

   **Expect:** an HTTP code (reachable), even with Private Google Access off. Cloud NAT serves that subnet and quietly
   switched it on, which is exactly how dev "worked". Set it back to `true` and apply Part A.
4. **Rewind.** Set `gpu_subnet_private_google_access = true`, apply Part B, and run step 2 again. **Expect:** the
   dataset prints.

Lessons:
- A control that only works by accident in dev isn't a control.
- A job that hangs is worse than a job that fails. Give data pulls a deadline.

## Mini break-it: one tunnel, no SLA

1. In `part-b.tfvars`, set `simulate_onprem_router_reboot = true` (keep `vpn_tunnels = 2`) and apply Part B.

   ```bash
   ssh_wl gpu-train-sim "curl -s -m 5 http://192.168.10.10/history.csv"
   ```

   **Expect:** it still works. `routers get-status` (check 5) shows one peer down and routes on the other tunnel.
2. Now the depot's mistake: set `vpn_tunnels = 1` (keep the reboot on) and apply. Run the same curl.
   **Expect:** nothing. One tunnel, one router reboot, and the site is cut off.
3. Restore `vpn_tunnels = 2` and `simulate_onprem_router_reboot = false`, then apply.

Two tunnels, one per interface, every time.
