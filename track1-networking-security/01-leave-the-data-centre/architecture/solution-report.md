# T1·01 · Build a Secure Google Cloud Network Using Shared VPC, Firewall Policies, Cloud NAT and Hybrid Connectivity

**Solution report** · status: lab built · validated offline · not yet test-deployed · interactive version: [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/01-leave-the-data-centre/architecture/solution-report.html)

|  |  |
|---|---|
| **Company** | A logistics company (composite): distribution centres, depots, 40 product teams moving into one organization |
| **The problem** | A GPU training job on internal-only VMs couldn't read its dataset from Cloud Storage: Private Google Access was off on the new subnet. In dev, NAT had been quietly doing that job |
| **What must stay true** | Every team lands in one governed tree; no public IPs; warehouses and depots reach the cloud privately; the GPUs reach Google APIs with no internet path; prod and non-prod stay apart |
| **Story shape** | Build forward, act by act, then the night it broke |
| **Episode** | T1·01 · Story: Leave the data centre · Track 1 · Networking & Security |

---

## 1. The business scenario

Forty product teams, each used to its own corner of a data centre, move into one Google Cloud organization. Act 1 builds the frame: a resource tree, policies that hold for everyone, one planned Shared VPC and a layered firewall. Act 2 connects it: routes from the warehouses over BGP, NAT for the few apps that need the internet, Private Google Access for the GPUs, a door in for Cloud Run, and Interconnect and HA VPN for the sites, all joined by Network Connectivity Center. The incident: the GPU subnet was created without Private Google Access, and the model waited nine hours for a dataset it could never reach.

## 2. The solution, step by step

1. **The tree.** Resource Manager: folders per business area, roles granted on folders, an almost-empty org node.
2. **The rules for everyone.** Organization Policy: no external IPs, no default network, data in the right place. Not retroactive: inventory first.
3. **One network.** A Shared VPC from one address plan; teams get Compute Network User on their subnet only.
4. **Who may talk to whom.** Cloud NGFW Essentials: layered firewall policies with secure tags the teams can't override.
5. **Routes from the sites.** Cloud Router learns warehouse routes over BGP, with global dynamic routing.
6. **Out, only where needed.** Cloud NAT serves the integration subnet only.
7. **The GPUs reach Google, privately.** Private Google Access on the GPU subnet: the dataset from Cloud Storage, the model to Vertex AI, with no external IP and no NAT.
8. **A door in for Cloud Run.** Direct VPC egress gives the dispatch API a path into the Shared VPC.
9. **The sites.** Interconnect for the distribution centres (99.99% topology), HA VPN with two tunnels for the depots.
10. **One star.** Network Connectivity Center joins it all: prod and non-prod at the edge, hybrid links at the centre.
11. **Break it.** Switch Private Google Access off on the GPU subnet and replay the dataset read: it hangs. Put it back, explicitly.

## 3. Architecture

Play it: [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/01-leave-the-data-centre/architecture/solution-report.html). The text view:

```text
Organization (Resource Manager) ── folders ── projects          Organization Policy: no external IPs, no default network
                                   │
                    Shared VPC host project (one address plan) ── Cloud NGFW Essentials (layered policies, secure tags)
                                   │
  distribution centres ══Cloud Interconnect (99.99%)══╗
                                                       ╠══ Cloud Router (BGP, global dynamic routing) ══► Shared VPC routes
  depots ──Cloud VPN (HA, 2 tunnels)──────────────────╝

  GPU training VMs (no external IP) ──Private Google Access──► Cloud Storage (dataset) · Vertex AI (model)
  integration apps ──Cloud NAT (integration subnet only)──► carrier APIs on the internet
  dispatch API (Cloud Run) ──Direct VPC egress──► Shared VPC ──► warehouse system

  Network Connectivity Center (star): prod VPC · non-prod VPC at the edge, hybrid links at the centre

Act 3: Private Google Access OFF on the GPU subnet → dataset read hangs (no external IP, no NAT, no path to Google APIs)
```

## 4. Every service and its job

| Service | Job in this solution | What it stops | Hands to | The one setting |
|---|---|---|---|---|
| Resource Manager | Gives every team a place to live, inside one tree the company controls | Shadow projects: personal accounts, no parent, no guardrails | A tree: Org Policy and IAM attach to its nodes and flow down | Grant roles on folders. Keep the org node almost empty |
| Organization Policy Service | Decides what can be done at all, by anyone, even a project owner | The hurried engineer: a public IP, a wrong-continent dataset, the open default network | A guarantee: the only VPC is the one we build, and nothing on it gets a public IP | `compute.managed.vmExternalIpAccess` enforced. Not retroactive: inventory first |
| VPC & Shared VPC | One planned network for forty teams, owned by the network team | Address sprawl and overlapping ranges that break the day on-prem connects | Private addresses from one plan: the firewall gets one place to write rules | Compute Network User on the subnet, not on the host project |
| Cloud NGFW Essentials | Says who may talk to whom, in layers the teams can't override | The lateral hop from a compromised integration app to the GPU cluster | A short allow-list: the router and hybrid links carry only permitted flows | Secure tags (IAM-controlled), not network tags |
| Cloud Router | Learns and advertises routes with on-prem over BGP | Static routes going stale and black-holing traffic | Live on-prem routes to the VPC; live cloud routes to on-prem | VPC dynamic routing mode = global (the default is regional) |
| Cloud NAT | Outbound-only internet for the apps that need it, with no NAT VMs | The "public IP just for updates" request | A short, stable list of NAT IPs for the carrier's allow-list | Serve a list of subnets (integration only), never all subnets |
| Private Google Access | Lets internal-only VMs reach Google APIs, with no external IP and no NAT | The false trade-off: internet access for the GPUs, or no bucket | Dataset to the GPUs; trained model to Vertex AI | Per subnet, off by default on a new one. Keep the default route |
| Serverless VPC access (Direct VPC egress) | Gives a Cloud Run service a door into the Shared VPC | A connector fleet to size and pay for | The dispatch API's calls to the warehouse system | A network tag on the revision, so the firewall can target it |
| Cloud Interconnect | A private physical link from the distribution centres into Google's network | Training on a trickle: terabytes over the internet | Warehouse history to the GPU subnet, on private addresses the whole way | The 99.99% topology: 4 connections, 2 metros, 2 edge availability domains each, routers in 2 regions, global routing |
| Cloud VPN (HA VPN) | Encrypted IPsec tunnels for the depots that don't justify a circuit | Paying for a circuit at a depot that moves a few gigabytes a day | Each depot's routes to the VPC over BGP, like the big sites | Two tunnels, one per interface, every time (a single tunnel has no SLA) |
| Network Connectivity Center | One hub that joins the VPCs and the hybrid links | A peering mesh nobody can draw, and prod reaching non-prod | One shared route table: every VPC reaches the warehouses | Star topology (prod and non-prod at the edge, hybrid links at the centre), chosen once at hub creation |

Stage props and badges: Compute Engine, Cloud Storage, Vertex AI and Cloud Run are stage props. Badges: Identity-Aware Proxy (T1·04, for SSH), IAM deny policies (T1·06), Cloud NGFW Enterprise (T1·07), Private Service Connect (T1·05).

## 5. Design rules (what people get wrong)

- Grant roles on folders, not on the org node or individual projects.
- Org policies aren't retroactive: inventory what already breaks them before you enforce.
- Plan the Shared VPC address space once, before the first site connects: overlaps are forever.
- Use secure tags (IAM-controlled) in firewall policies, not network tags anyone can set.
- Set VPC dynamic routing to global: the default is regional.
- NAT serves a list of subnets, never all of them. A subnet behind NAT hides a missing Private Google Access setting.
- Private Google Access is per subnet and off on a new one. Set it explicitly, in code.
- HA VPN means two tunnels, one per interface: a single tunnel has no SLA.
- Choose the NCC topology (star) at hub creation: it can't be changed later.

## 6. The AI in the mix

- **AI workload:** an AI route-planning model trains on GPUs with no external IP. Private Google Access is how it reads its dataset and hands the model to Vertex AI, and missing it is the incident.

## 7. Break it

Set `gpu_subnet_private_google_access = false` and replay the dataset read with a 60-second deadline: it hangs. Optionally watch NAT quietly switch Private Google Access on for the integration subnet (the dev accident). Put it back explicitly. Mini break-it: with `simulate_onprem_router_reboot = true`, two tunnels survive the reboot; with `vpn_tunnels = 1`, the site drops.

## 8. Build, act by act

| Act | What gets built | In the lab |
|---|---|---|
| 1 · The frame | Resource Manager tree, Organization Policy, Shared VPC, Cloud NGFW Essentials | <code>part-a/terraform</code> (org mode or project-only) |
| 2 · The connections | Cloud Router, Cloud NAT, Private Google Access, Direct VPC egress, Interconnect (simulated), HA VPN, Network Connectivity Center | <code>part-b/terraform</code>; Interconnect is simulated with HA VPN into a warehouse VPC |
| 3 · Break it | Private Google Access off on the GPU subnet; the dataset read hangs | <code>gpu_subnet_private_google_access = false</code>, then true again; mini: <code>vpn_tunnels = 1</code> |

## 9. Prove it works

| # | Test | Expected | Result |
|---|---|---|---|
| 1 | Folders and projects in the tree (org mode) | The lab's folder holds the projects; roles on the folder | not yet test-deployed |
| 2 | Create a VM with an external IP | Refused by the org policy | not yet test-deployed |
| 3 | Teams see only their subnet in the Shared VPC | Compute Network User on the subnet only | not yet test-deployed |
| 4 | Integration app → GPU VM | Blocked by the firewall policy | not yet test-deployed |
| 5 | Cloud Router learned routes | Warehouse ranges learned over BGP | not yet test-deployed |
| 6 | Integration app → internet / GPU VM → internet | Out through NAT / no path | not yet test-deployed |
| 7 | GPU VM reads the dataset from Cloud Storage | Succeeds with no external IP | not yet test-deployed |
| 8 | Cloud Run dispatch API → warehouse VM | Reaches it through Direct VPC egress | not yet test-deployed |
| 9 | HA VPN tunnels | Two tunnels up; one router reboot keeps the site | not yet test-deployed |
| 10 | NCC hub | Star topology; prod and non-prod don't reach each other | not yet test-deployed |
| 11 | Break it: Private Google Access off, dataset read with a 60 s deadline | Hangs; after restore: succeeds | not yet test-deployed |

## 10. What the lab contains

- `part-a/terraform/`: Act 1, the frame (resource tree, org policies, Shared VPC, firewall policies)
- `part-b/terraform/`: Act 2, the connections (Cloud Router, NAT, Private Google Access, Direct VPC egress, HA VPN to a simulated warehouse VPC, NCC)
- Gated (default off): GPUs, Partner Interconnect, org-level resources. Dedicated Interconnect is explain-only and simulated with HA VPN
- `README.md`: the student guide with a console click-through; `deploy.md`; `verify.md`

## 11. Still to check

- Test-deploy into a lab project and record results in the tests table

## Sources

- <https://docs.cloud.google.com/resource-manager/docs/cloud-platform-resource-hierarchy>
- <https://docs.cloud.google.com/compute/docs/access/managed-constraints>
- <https://docs.cloud.google.com/vpc/docs/shared-vpc>
- <https://docs.cloud.google.com/firewall/docs/firewall-policies>
- <https://docs.cloud.google.com/network-connectivity/docs/router/concepts/learned-routes>
- <https://docs.cloud.google.com/nat/docs/nat-product-interactions>
- <https://docs.cloud.google.com/vpc/docs/configure-private-google-access>
- <https://docs.cloud.google.com/run/docs/configuring/connecting-vpc>
- <https://docs.cloud.google.com/network-connectivity/docs/interconnect/tutorials/dedicated-creating-9999-availability>
- <https://docs.cloud.google.com/network-connectivity/docs/vpn/concepts/topologies>
- <https://docs.cloud.google.com/network-connectivity/docs/network-connectivity-center/concepts/connectivity-topologies>
