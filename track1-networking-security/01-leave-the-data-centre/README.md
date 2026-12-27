# T1·01 Build a Secure Google Cloud Network Using Shared VPC, Firewall Policies, Cloud NAT and Hybrid Connectivity

**The story:** Leave the data centre: build a Google Cloud landing network.

Track 1 · Networking & Security · Episode 1 of 10 · SecureTechWithJKA

## 1. Watch first

▶ **Video:** [VIDEO LINK]

An AI route-planning model sat on eight GPUs for nine hours doing nothing, the night before peak season. The cause was
one setting on one subnet. In dev, another service had been quietly doing that setting's job. (The incident is a
composite: every line in it is a real way this goes wrong.)

## 2. The solution at a glance

![The finished solution board from the episode](img/solution-board.png)

**Architecture:** [interactive solution report](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/01-leave-the-data-centre/architecture/solution-report.html) (play the request, step through the acts, break it, click any service) · [text diagram](architecture/diagram.md) · [written report](architecture/solution-report.md) · [design decision](architecture/adr-001-private-google-access-explicit.md) · [threat notes](architecture/threat-notes.md)

A logistics company moves 40 product teams into one Google Cloud organization.
- **Act 1** builds the frame: a resource tree, policies that hold for everyone, one planned Shared VPC and a layered
  firewall.
- **Act 2** connects it: Cloud Router learns the warehouse routes over BGP, NAT lets only the integration apps out,
  and Private Google Access carries the GPU cluster to Cloud Storage and Vertex AI. Direct VPC egress gives Cloud Run
  a door in, Interconnect and HA VPN bring the sites in, and Network Connectivity Center joins it all as one star.
- **Act 3** switches Private Google Access off and replays the incident.

This lab builds the same thing in two parts that match the acts. Part A is Act 1 and Part B is Act 2. The physical
Interconnect is simulated with HA VPN into a VPC that plays the warehouse.

## 3. What each service does in this solution

| # | Service | Job in this solution | What it stops | Hands to the next service | The one setting |
|---|---|---|---|---|---|
| 1 | Resource Manager | Gives every team a place to live, inside one tree the company controls | Shadow projects: personal accounts, no parent, no guardrails | A tree: Org Policy and IAM attach to its nodes and flow down | Grant roles on folders. Keep the org node almost empty |
| 2 | Organization Policy Service | Decides what can be done at all, by anyone, even a project owner | The hurried engineer: a public IP, a wrong-continent dataset, the open default network | A guarantee: the only VPC is the one we build, and nothing on it gets a public IP | `compute.managed.vmExternalIpAccess` enforced. Not retroactive: inventory first |
| 3 | VPC & Shared VPC | One planned network for forty teams, owned by the network team | Address sprawl and overlapping ranges that break the day on-prem connects | Private addresses from one plan: the firewall gets one place to write rules | Compute Network User on the subnet, not on the host project |
| 4 | Cloud NGFW Essentials | Says who may talk to whom, in layers the teams can't override | The lateral hop from a compromised integration app to the GPU cluster | A short allow-list: the router and hybrid links carry only permitted flows | Secure tags (IAM-controlled), not network tags |
| 5 | Cloud Router | Learns and advertises routes with on-prem over BGP | Static routes going stale and black-holing traffic | Live on-prem routes to the VPC; live cloud routes to on-prem | VPC dynamic routing mode = global (the default is regional) |
| 6 | Cloud NAT | Outbound-only internet for the apps that need it, with no NAT VMs | The "public IP just for updates" request | A short, stable list of NAT IPs for the carrier's allow-list | Serve a list of subnets (integration only), never all subnets |
| 7 | Private Google Access | Lets internal-only VMs reach Google APIs, with no external IP and no NAT | The false trade-off: internet access for the GPUs, or no bucket | Dataset to the GPUs; trained model to Vertex AI | Per subnet, off by default on a new one. Keep the default route |
| 8 | Serverless VPC access (Direct VPC egress) | Gives a Cloud Run service a door into the Shared VPC | A connector fleet to size and pay for | The dispatch API's calls to the warehouse system | A network tag on the revision, so the firewall can target it |
| 9 | Cloud Interconnect | A private physical link from the distribution centres into Google's network | Training on a trickle: terabytes over the internet | Warehouse history to the GPU subnet, on private addresses the whole way | The 99.99% topology: 4 connections, 2 metros, 2 edge availability domains each, routers in 2 regions, global routing |
| 10 | Cloud VPN (HA VPN) | Encrypted IPsec tunnels for the depots that don't justify a circuit | Paying for a circuit at a depot that moves a few gigabytes a day | Each depot's routes to the VPC over BGP, like the big sites | Two tunnels, one per interface, every time (a single tunnel has no SLA) |
| 11 | Network Connectivity Center | One hub that joins the VPCs and the hybrid links | A peering mesh nobody can draw, and prod reaching non-prod | One shared route table: every VPC reaches the warehouses | Star topology (prod and non-prod at the edge, hybrid links at the centre), chosen once at hub creation |

Stage props (used, not taught): Compute Engine, Cloud Storage, Vertex AI, Cloud Run. Badges from other episodes:
Identity-Aware Proxy (T1·04, used here for SSH), IAM deny policies (T1·06), Cloud NGFW Enterprise (T1·07), Private
Service Connect (T1·05).

## 4. Licences and costs

> **PAID / QUOTA · Compute Engine GPUs** (`enable_gpu`, default off)
> - **What:** an NVIDIA T4 on the training VM, as in the episode.
> - **Why the solution needs it:** the AI training job runs on GPUs.
> - **How to get it:**
>   1. Go to *IAM & Admin → Quotas & System Limits*.
>   2. Request "GPUs (all regions)" ≥ 1 and the regional T4 quota ≥ 1. New projects start at 0.
>   3. Wait for approval.
> - **Without it:** an e2-small CPU VM stands in. Private Google Access behaves exactly the same, which is the lesson.

> **PAID / CONTRACT · Partner Interconnect** (`enable_partner_interconnect`, default off)
> - **What:** two VLAN attachments, one per edge availability domain.
> - **Why the solution needs it:** the distribution centres move terabytes, so they need a private physical link.
> - **How to get it:**
>   1. Pick a supported service provider in your metro.
>   2. Apply, then copy the pairing keys (output `partner_pairing_keys`).
>   3. The provider provisions the connections. You activate the attachments.
> - **Without it:** HA VPN carries the same BGP routes in this lab.

> **EXPLAIN ONLY · Dedicated, Cross-Cloud and Cross-Site Interconnect**
> These need physical ports in a colocation facility (or in another cloud) and a Letter of Authorization. You can't
> lab them on a personal project. Read the 99.99% topology tutorial linked in section 11.

**Pay-as-you-go items this lab runs** (no licence, but they bill by the hour, so tear down the same day):
- 4 HA VPN tunnels (the biggest line).
- 1 Cloud NAT gateway with 2 reserved IPs.
- 4 small VMs (e2-micro or e2-small).
- NCC spokes.
- Cloud Run, which scales to zero.
- A few logs.

In org mode, hierarchical firewall policies may carry a per-VM charge. Pricing pages:
[VPN](https://cloud.google.com/network-connectivity/docs/vpn/pricing) ·
[NAT](https://cloud.google.com/nat/pricing) ·
[NCC](https://cloud.google.com/network-connectivity/docs/network-connectivity-center/pricing) ·
[Cloud NGFW](https://cloud.google.com/firewall/pricing) ·
[Compute Engine](https://cloud.google.com/compute/vm-instance-pricing).
**Set a budget alert first** (see [prerequisites](../../docs/prerequisites.md)).

## 5. Prerequisites

The lab runs in one of three modes. Pick one before you start:

| Mode | You need | What you get |
|---|---|---|
| **Project-only** (default) | One project you own, with billing | Everything except folders, Shared VPC, hierarchical firewall and org policies |
| **+ project-level policies** (`enable_org_policies`) | The project inside an organization, plus Organization Policy Administrator | The three org policies, set on the project |
| **Org mode** (`enable_org_resources`) | An organization, a billing account and the roles in `deploy.md` | The full Act 1: folder tree, host and service projects, Shared VPC, hierarchical firewall, policies on the lab folder |

- **Your own roles:** Owner on the lab project, plus Infrastructure Manager Admin (`roles/config.admin`) and Service
  Account User on the Infrastructure Manager service account.
- **APIs:** the Terraform enables everything it uses. You enable only `config.googleapis.com` (`deploy.md` step 1).
- **Tools:** Cloud Shell. Nothing to install.

## 6. Option A: deploy as code

Follow [`deploy.md`](deploy.md): Infrastructure Manager service account, Part A, then Part B.

| Output | Meaning |
|---|---|
| `host_project_id` / `workload_project_id` | Where the network lives and where workloads run (the same project in project-only mode). Part B's inputs |
| `nat_ips` | The two addresses the carrier allow-lists |
| `training_bucket` | The "dataset" the training job reads through Private Google Access |
| `vpn_tunnels` | How many tunnels per side, and whether a break-it is active |
| `warehouse_server` | The simulated on-prem server, reachable only through the hybrid link |
| `ncc_hub` | The star hub joining prod, non-prod and transit |

## 7. Option B: console click-through

The same build by hand, one action per step. These paths come from the current docs (December 2026), and console
menus move. If a step's path has changed, follow the docs link in section 11. Screenshot placeholders are marked 📷.

Use the names below, so `verify.md` works unchanged. The prefix is `logi`, and the region is `us-central1`.

### Part A · Act 1

**A1 · Resource Manager (org mode)**
1. *Navigation menu → IAM & Admin → Manage resources → Create folder.* Name it `logi-t1-01-lab`, with your
   organization as the parent.
2. Inside it, create three folders: `shared`, `prod` and `nonprod`.
3. Create a project in `shared` (the network host) and one in `prod` (the workloads).
4. Select the `prod` folder, then *Permissions → Grant access*. Give your team group **Compute Instance Admin (v1)**.
   You set the role on the folder, not on the projects.

📷 `img/a1-folders.png`

**A2 · Organization Policy Service**
1. With the `logi-t1-01-lab` folder (or your project) selected, go to *IAM & Admin → Organization policies*.
2. Filter for `vmExternalIpAccess`. Open **Restrict VM external IP access** (the *managed* constraint,
   `compute.managed.vmExternalIpAccess`), then *Manage policy → Override parent's policy → Add rule → Enforcement: On →
   Set policy*.
3. Filter for `gcp.resourceLocations`. Override it, add a rule with *Custom → Allow*, enter `in:us-locations`, and
   set the policy.
4. Filter for `skipDefaultNetworkCreation`. Override it, set *Enforcement: On*, and set the policy.
5. Org policies aren't retroactive. In a project that already exists, check *VPC network → VPC networks* for a
   `default` network and delete it from the lab project.

📷 `img/a2-org-policy.png`

**A3 · VPC & Shared VPC**
1. *VPC network → VPC networks → Create VPC network.* Name it `logi-prod-vpc` and choose *Subnet creation mode:
   Custom*.
2. Add subnet `logi-apps`: `us-central1`, `10.10.0.0/22`, *Private Google Access: On*.
3. Add subnet `logi-integration`: `us-central1`, `10.10.4.0/24`, *Private Google Access: On*, *Flow logs: On*.
4. Set *Dynamic routing mode: Global* (Part B explains why). Click *Create*.
5. Org mode: in the host project, go to *VPC network → Shared VPC → Set up Shared VPC*. Enable the host project,
   choose *Individual subnets*, attach the `prod` workloads project, and grant the subnets you share.
6. *VPC network → Shared VPC → Subnets in host project.* Tick `logi-integration`, open *Permissions* and add your
   team with **Compute Network User**. Repeat for each subnet. Never grant it on the whole project.

📷 `img/a3-shared-vpc.png`

**A4 · Cloud NGFW Essentials**
1. *IAM & Admin → Tags → Create.* Set the key short name to `logi-t101-role`, the purpose to *For use with network
   firewall*, and the network to `logi-prod-vpc`. Add the values `integration` and `gpu-training`.
2. *Network Security → Cloud NGFW → Firewall policies → Create firewall policy.* Name it `logi-prod-fw`, with
   *Deployment scope: Global*.
3. Add rule 1000: *Ingress, Allow*, source `35.235.240.0/20`, TCP `22` (SSH through IAP).
4. Add rule 1100: *Ingress, Deny*, *Logs: On*. Set the target to secure tag `logi-t101-role/gpu-training`, the source
   to secure tag `logi-t101-role/integration`, and *All protocols*.
5. Add rule 1200: *Ingress, Allow*, *Logs: On*, sources `10.0.0.0/8` and `192.168.10.0/24`, protocol ICMP.
6. *Associate* the policy with `logi-prod-vpc`.
7. Org mode: with the `logi-t1-01-lab` folder selected, create a hierarchical policy `logi-t101-guardrails`:
   - Priority 100: *Go to next*, from `35.235.240.0/20`, TCP 22.
   - Priority 200: *Deny*, from `0.0.0.0/0`, TCP 22 and 3389, *Logs: On*.

   Associate it with the folder.
8. *Compute Engine → VM instances → Create instance.* Name it `integration-app`, e2-micro, Debian 12, in subnet
   `logi-integration`:
   - *External IPv4 address: None*.
   - *Manage tags and labels*: secure tag `logi-t101-role/integration`, network tag `integration`.

📷 `img/a4-firewall-policy.png`

### Part B · Act 2

**B1 · Cloud Router (and the transit network)**
1. Create VPC `logi-transit-vpc` (custom subnets, *Dynamic routing mode: Global*) with subnet `logi-transit`,
   `10.20.0.0/24`.
2. Create VPC `logi-onprem-sim-vpc` (global routing) with subnet `logi-onprem-sim`, `192.168.10.0/24`. This VPC
   plays the warehouse.
3. *Network Connectivity → Cloud Routers → Create router.* Name it `logi-transit-router`, in `logi-transit-vpc` and
   `us-central1`, with ASN `64514`.
4. Under *Advertised routes*, choose *Create custom routes*, untick *Advertise all subnets*, and add `10.10.0.0/16`,
   `10.30.0.0/16` and `10.20.0.0/24`.
5. Create router `logi-onprem-sim-router` in `logi-onprem-sim-vpc`, ASN `64515`, with the default advertisement.

📷 `img/b1-cloud-router.png`

**B2 · Cloud NAT**
1. *Network Services → Cloud NAT → Create Cloud NAT gateway.* Name it `logi-carrier-nat`, in network
   `logi-prod-vpc`, `us-central1`. Create a new router, `logi-prod-nat-router`.
2. *Source endpoint type: VM instances*. Under *Source*, choose *Custom* and tick only `logi-integration`.
3. *Cloud NAT IP addresses: Manual*. Reserve two new static addresses, `logi-carrier-nat-0` and `-1`.
4. *Logging: Translation and errors*. Click *Create*.

📷 `img/b2-cloud-nat.png`

**B3 · Private Google Access**
1. In `logi-prod-vpc`, add subnet `logi-gpu-training`: `10.10.16.0/20`, and **Private Google Access: On**. Set it
   explicitly. It's off by default on a new subnet.
2. *Cloud Storage → Buckets → Create.* Name it `<project>-t101-training-data`, region `us-central1`, uniform access,
   public access prevention on. Upload a small CSV to `datasets/route-history.csv`.
3. *IAM & Admin → Service accounts → Create* `gpu-trainer`. On the bucket's *Permissions* tab, give it **Storage
   Object Viewer**.
4. Create VM `gpu-train-sim`: e2-small (or a GPU machine type, if you have quota), subnet `logi-gpu-training`, *no
   external IP*, service account `gpu-trainer` with the *cloud-platform* scope, secure tag
   `logi-t101-role/gpu-training` and network tag `gpu-training`.

📷 `img/b3-private-google-access.png`

**B4 · Serverless VPC access (Direct VPC egress)**
1. In `logi-prod-vpc`, add subnet `logi-serverless`: `10.10.8.0/23`, *Private Google Access: On*.
2. *Cloud Run → Deploy container → Service.* Image `us-docker.pkg.dev/cloudrun/container/hello`, name
   `dispatch-api`, region `us-central1`, *Ingress: Internal*.
3. *Networking* tab: tick *Connect to a VPC for outbound traffic*, then choose *Send traffic directly to a VPC*. Pick
   `logi-prod-vpc` / `logi-serverless`, set *Network tags* to `dispatch`, and *Traffic routing: Route only requests
   to private IPs to the VPC*.
4. *VPC network → Firewall → Create firewall rule.* Name it `logi-allow-to-warehouses`: *Egress*, priority 1000,
   target tags `dispatch` and `gpu-training`, destination `192.168.10.0/24`, TCP 80 and ICMP.
5. Create rule `logi-deny-to-warehouses`: *Egress*, priority 1100, all instances, destination `192.168.10.0/24`,
   *Deny all*, *Logs: On*.

📷 `img/b4-direct-vpc-egress.png`

**B5 · Cloud Interconnect (explain only)**
1. Open *Network Connectivity → Interconnect* and look at *VLAN attachments → Add VLAN attachment → Partner
   Interconnect*. Don't create one unless you have a provider.
2. For 99.9% in one metro, you need two attachments in the two edge availability domains, on a Cloud Router with ASN
   `16550`. For 99.99%, repeat that in a second metro and a second region, with global routing.

📷 `img/b5-interconnect.png`

**B6 · Cloud VPN (HA VPN)**
1. *Network Connectivity → VPN → Create VPN connection → High-availability (HA) VPN.* Create gateway
   `logi-transit-havpn` in `logi-transit-vpc`, `us-central1`.
2. Create gateway `logi-onprem-sim-havpn` the same way, in `logi-onprem-sim-vpc`.
3. Add tunnels from `logi-transit-havpn` to the peer gateway (a Google Cloud gateway, `logi-onprem-sim-havpn`):
   - Create a pair: interface 0 to interface 0, and interface 1 to interface 1.
   - Router: `logi-transit-router`, IKE v2, one shared secret.
4. Configure BGP on each tunnel: peer ASN `64515`, with link-local `169.254.0.1`/`.2` and `169.254.1.1`/`.2`.
5. Repeat steps 3–4 from the on-prem side (router `logi-onprem-sim-router`, peer ASN `64514`).
6. Check: four tunnels, all *Established*, with BGP *Up*.

📷 `img/b6-ha-vpn.png`

**B7 · Network Connectivity Center**
1. Create VPC `logi-nonprod-vpc` (global routing) with subnet `logi-nonprod`, `10.30.0.0/22`. Add firewall rules
   allowing ICMP and TCP 80 from `10.0.0.0/8` and `192.168.10.0/24`, and TCP 22 from `35.235.240.0/20`.
2. *Network Connectivity → Network Connectivity Center → Create hub.* Name it `logi-hub`, *Topology: Star*. This is
   final: you can't change it later.
3. Add VPC spokes: `logi-prod` (`logi-prod-vpc`) and `logi-nonprod` in the **edge** group, and `logi-transit` in the
   **center** group.
4. Add a hybrid spoke `logi-onprem-vpn`: the `logi-transit-havpn` tunnels, *Site-to-site data transfer: off*,
   **center** group.
5. Create VM `warehouse-history` in `logi-onprem-sim` at `192.168.10.10`, serving `history.csv` on port 80, and VM
   `nonprod-probe` in `logi-nonprod` at `10.30.0.10`. (The Terraform startup script shows how.)

📷 `img/b7-ncc-star.png`

## 8. Prove it works

[`verify.md`](verify.md) has a check per service with the exact command and the expected result. The headlines:
- An external-IP VM is refused.
- The integration app can't ping the GPU VM, but the warehouse server can.
- NAT gets only the integration app to the internet.
- The GPU VM reads its dataset with no internet at all.
- A Cloud Run job reaches on-prem through Direct VPC egress.
- Four tunnels are established.
- Prod and non-prod both reach the warehouse, but never each other.

## 9. Break it (safely)

![Act 3: the night it broke](img/break-it.png)

Both break-its are in [`verify.md`](verify.md) and run in your lab project only:
- **Act 3, main.** Set `gpu_subnet_private_google_access = false` and replay the dataset read with a 60-second
  deadline: it hangs. Optionally, watch NAT quietly switch Private Google Access on for the integration subnet (the
  dev accident). Then put it back, explicitly.
- **Mini.** With `simulate_onprem_router_reboot = true`, two tunnels survive the reboot. With `vpn_tunnels = 1`, the
  site drops.

## 10. Clean up

1. Delete Part B, then Part A (`deploy.md` step 6). This removes every resource Terraform made, including the org
   policies and, in org mode, the projects and folders.
2. **Org mode:** deleted projects stay *pending deletion* for 30 days. If the delete stops at the folders, wait for
   the projects to be purged, then delete the empty folders.
3. **Manual items:** the `default` network you deleted by hand is not restored, which is fine. Delete the
   Infrastructure Manager service account (`im-t101`) when you finish the series, and the preview.
4. **What keeps billing if left:**
   - HA VPN tunnels.
   - The reserved NAT IPs (reserved addresses bill even when idle).
   - The VMs and their disks.
   - NCC spokes.
   - Partner Interconnect attachments, if you created any.

   Check with *Billing → Reports*, filtered on label `lab = t1-01`.

## 11. Learn more

- Resource Manager: <https://docs.cloud.google.com/resource-manager/docs/cloud-platform-resource-hierarchy>
- Organization Policy, managed constraints: <https://docs.cloud.google.com/compute/docs/access/managed-constraints>
- Shared VPC: <https://docs.cloud.google.com/vpc/docs/shared-vpc>
- Cloud NGFW tiers and policies: <https://docs.cloud.google.com/firewall/docs/ngfw_tiers> ·
  <https://docs.cloud.google.com/firewall/docs/firewall-policies>
- Cloud Router: <https://docs.cloud.google.com/network-connectivity/docs/router/concepts/learned-routes>
- Cloud NAT and its interaction with Private Google Access: <https://docs.cloud.google.com/nat/docs/nat-product-interactions>
- Private Google Access: <https://docs.cloud.google.com/vpc/docs/configure-private-google-access>
- Direct VPC egress: <https://docs.cloud.google.com/run/docs/configuring/connecting-vpc>
- Interconnect 99.99% topology: <https://docs.cloud.google.com/network-connectivity/docs/interconnect/tutorials/dedicated-creating-9999-availability>
- HA VPN topologies: <https://docs.cloud.google.com/network-connectivity/docs/vpn/concepts/topologies>
- NCC topologies: <https://docs.cloud.google.com/network-connectivity/docs/network-connectivity-center/concepts/connectivity-topologies>

**Next:** [T1·02 Deliver a Global Website on Google Cloud Using Cloud DNS, Load Balancing and Cloud CDN](../02-go-global-edge/). A retailer launches an AI shopping assistant on three continents. We have to get every user to the
nearest GPU fast, without caching one person's answer and serving it to someone else.
