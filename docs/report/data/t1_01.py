HY, DATA, OUT, APP, BAD, GRD = "#2F6FA8", "#1F8A70", "#7FB3D5", "#6C5BB8", "#E0245E", "#9AA7B6"

LAB = {
    "code": "T1·01",
    "folder": "01-leave-the-data-centre",
    "title": "Build a Secure Google Cloud Network Using Shared VPC, Firewall Policies, Cloud NAT and Hybrid Connectivity",
    "summary": "A logistics company moves 40 product teams into one Google Cloud organization. The night before peak season, an AI "
               "route-planning model sat on eight GPUs for nine hours doing nothing, because one subnet had Private Google Access off. "
               "Build the frame, connect the sites, and make the setting nobody noticed explicit.",
    "status": "lab built · validated offline · not yet test-deployed",
    "company": "A logistics company (composite): distribution centres, depots, 40 product teams moving into one organization",
    "problem": "A GPU training job on internal-only VMs couldn't read its dataset from Cloud Storage: Private Google Access was off on the new subnet. In dev, NAT had been quietly doing that job",
    "must": "Every team lands in one governed tree; no public IPs; warehouses and depots reach the cloud privately; the GPUs reach Google APIs with no internet path; prod and non-prod stay apart",
    "shape": "Build forward, act by act, then the night it broke",
    "episode": "T1·01 · Story: Leave the data centre · Track 1 · Networking & Security",
    "scenario": "Forty product teams, each used to its own corner of a data centre, move into one Google Cloud organization. "
                "Act 1 builds the frame: a resource tree, policies that hold for everyone, one planned Shared VPC and a layered firewall. "
                "Act 2 connects it: routes from the warehouses over BGP, NAT for the few apps that need the internet, Private Google Access for the GPUs, "
                "a door in for Cloud Run, and Interconnect and HA VPN for the sites, all joined by Network Connectivity Center. "
                "The incident: the GPU subnet was created without Private Google Access, and the model waited nine hours for a dataset it could never reach.",
    "story": [
        "**The tree.** Resource Manager: folders per business area, roles granted on folders, an almost-empty org node.",
        "**The rules for everyone.** Organization Policy: no external IPs, no default network, data in the right place. Not retroactive: inventory first.",
        "**One network.** A Shared VPC from one address plan; teams get Compute Network User on their subnet only.",
        "**Who may talk to whom.** Cloud NGFW Essentials: layered firewall policies with secure tags the teams can't override.",
        "**Routes from the sites.** Cloud Router learns warehouse routes over BGP, with global dynamic routing.",
        "**Out, only where needed.** Cloud NAT serves the integration subnet only.",
        "**The GPUs reach Google, privately.** Private Google Access on the GPU subnet: the dataset from Cloud Storage, the model to Vertex AI, with no external IP and no NAT.",
        "**A door in for Cloud Run.** Direct VPC egress gives the dispatch API a path into the Shared VPC.",
        "**The sites.** Interconnect for the distribution centres (99.99% topology), HA VPN with two tunnels for the depots.",
        "**One star.** Network Connectivity Center joins it all: prod and non-prod at the edge, hybrid links at the centre.",
        "**Break it.** Switch Private Google Access off on the GPU subnet and replay the dataset read: it hangs. Put it back, explicitly.",
    ],
    "diagram": """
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
""",
    "props": "Compute Engine, Cloud Storage, Vertex AI and Cloud Run are stage props. Badges: Identity-Aware Proxy (T1·04, for SSH), IAM deny policies (T1·06), Cloud NGFW Enterprise (T1·07), Private Service Connect (T1·05).",
    "rules": [
        "Grant roles on folders, not on the org node or individual projects.",
        "Org policies aren't retroactive: inventory what already breaks them before you enforce.",
        "Plan the Shared VPC address space once, before the first site connects: overlaps are forever.",
        "Use secure tags (IAM-controlled) in firewall policies, not network tags anyone can set.",
        "Set VPC dynamic routing to global: the default is regional.",
        "NAT serves a list of subnets, never all of them. A subnet behind NAT hides a missing Private Google Access setting.",
        "Private Google Access is per subnet and off on a new one. Set it explicitly, in code.",
        "HA VPN means two tunnels, one per interface: a single tunnel has no SLA.",
        "Choose the NCC topology (star) at hub creation: it can't be changed later.",
    ],
    "ai": [
        "**AI workload:** an AI route-planning model trains on GPUs with no external IP. Private Google Access is how it reads its dataset and hands the model to Vertex AI, and missing it is the incident.",
    ],
    "breakit_md": "Set `gpu_subnet_private_google_access = false` and replay the dataset read with a 60-second deadline: it hangs. Optionally watch NAT quietly switch Private Google Access on for the integration subnet (the dev accident). Put it back explicitly. Mini break-it: with `simulate_onprem_router_reboot = true`, two tunnels survive the reboot; with `vpn_tunnels = 1`, the site drops.",
    "contents": [
        "`part-a/terraform/`: Act 1, the frame (resource tree, org policies, Shared VPC, firewall policies)",
        "`part-b/terraform/`: Act 2, the connections (Cloud Router, NAT, Private Google Access, Direct VPC egress, HA VPN to a simulated warehouse VPC, NCC)",
        "Gated (default off): GPUs, Partner Interconnect, org-level resources. Dedicated Interconnect is explain-only and simulated with HA VPN",
        "`README.md`: the student guide with a console click-through; `deploy.md`; `verify.md`",
    ],
    "todo": ["Test-deploy into a lab project and record results in the tests table"],
    "sources": [
        "https://docs.cloud.google.com/resource-manager/docs/cloud-platform-resource-hierarchy",
        "https://docs.cloud.google.com/compute/docs/access/managed-constraints",
        "https://docs.cloud.google.com/vpc/docs/shared-vpc",
        "https://docs.cloud.google.com/firewall/docs/firewall-policies",
        "https://docs.cloud.google.com/network-connectivity/docs/router/concepts/learned-routes",
        "https://docs.cloud.google.com/nat/docs/nat-product-interactions",
        "https://docs.cloud.google.com/vpc/docs/configure-private-google-access",
        "https://docs.cloud.google.com/run/docs/configuring/connecting-vpc",
        "https://docs.cloud.google.com/network-connectivity/docs/interconnect/tutorials/dedicated-creating-9999-availability",
        "https://docs.cloud.google.com/network-connectivity/docs/vpn/concepts/topologies",
        "https://docs.cloud.google.com/network-connectivity/docs/network-connectivity-center/concepts/connectivity-topologies",
    ],
    "adr": {
        "slug": "private-google-access-explicit",
        "title": "Internal-only workloads reach Google APIs through Private Google Access, set explicitly per subnet",
        "context": "GPU training VMs must read datasets from Cloud Storage and publish to Vertex AI. The org policy forbids external IPs. In dev, NAT on the subnet had silently provided the path.",
        "decision": "Every subnet that hosts internal-only workloads has Private Google Access set to true in code, never left to a default. NAT serves only the integration subnet. A verify test reads from Cloud Storage with a deadline on every new subnet.",
        "alternatives": ["External IPs on the GPUs: forbidden by policy, and opens them to the internet", "NAT on every subnet: hides the missing setting and gives the GPUs an internet path", "Private Service Connect for Google APIs: valid, more to run; a later step (T1·05 badge)"],
        "consequences": ["New subnets need the setting in the module, or the test fails", "The default route to the internet gateway must stay: Private Google Access uses it", "Interconnect-attached sites reaching Google APIs need their own design (restricted/private VIPs)"],
    },
    "threats": [
        ["Shadow projects outside the tree", "Resource Manager + org policy on the org node", "Personal-account projects already out there: find and migrate them"],
        ["Public IP on a hurried VM", "Org policy vmExternalIpAccess enforced", "Existing VMs: the policy isn't retroactive"],
        ["Lateral hop from a compromised integration app to the GPUs", "Layered firewall policies with secure tags", "East-west threat inspection: T1·07 (NGFW Enterprise)"],
        ["Training silently blocked (the incident)", "Private Google Access explicit, tested with a deadline", "A different subnet created by hand outside the module"],
        ["Site outage on a single tunnel", "HA VPN with two tunnels; 99.99% Interconnect topology", "Both links in the same building: check physical diversity"],
        ["Prod reaching non-prod", "NCC star topology", "Shared services in the centre: keep them few"],
    ],
    # ---- interactive diagram ----
    "width": 1200, "height": 650,
    "playLabel": "Play the build",
    "howto": "<p>Pick a <b>path</b> to follow one kind of traffic, an <b>act</b> to see what gets built when, press <b>play</b> to build it step by step, or <b>break it</b> to replay the night the model waited. Click any service for its job here.</p>",
    "zones": [
        {"label": "Sites", "x": 20, "y": 140, "w": 180, "h": 380},
        {"label": "Hybrid edge", "x": 220, "y": 140, "w": 210, "h": 380, "kind": "dashed"},
        {"label": "Organization · Shared VPC", "x": 450, "y": 40, "w": 730, "h": 600},
    ],
    "paths": [
        {"id": "hy", "label": "Sites to cloud", "color": HY, "desc": "Distribution centres over Interconnect, depots over HA VPN, routes learned by Cloud Router over BGP, joined by Network Connectivity Center."},
        {"id": "data", "label": "GPUs to Google APIs", "color": DATA, "desc": "Internal-only GPU VMs read the dataset from Cloud Storage and hand the model to Vertex AI through Private Google Access: no external IP, no NAT."},
        {"id": "out", "label": "Out to the internet", "color": OUT, "desc": "Only the integration apps go out, through Cloud NAT, with a short stable list of NAT IPs for the carriers' allow-lists."},
        {"id": "app", "label": "Cloud Run in", "color": APP, "desc": "The dispatch API on Cloud Run reaches the warehouse system through Direct VPC egress into the Shared VPC."},
        {"id": "guard", "label": "Guardrails", "color": GRD, "dash": True, "desc": "The tree, the org policies and the firewall policies that hold for every team."},
        {"id": "attack", "label": "The night it broke", "color": BAD, "dash": True, "desc": "Private Google Access off on the GPU subnet: the dataset read has nowhere to go."},
    ],
    "nodes": [
        {"id": "dc", "label": "Distribution centres", "sub": "terabytes a night", "x": 110, "y": 220, "kind": "actor", "act": 2, "paths": ["hy"], "role": "On-premises sites (in the lab, a VPC that plays the warehouse)"},
        {"id": "depot", "label": "Depots", "sub": "a few GB a day", "x": 110, "y": 440, "kind": "actor", "act": 2, "paths": ["hy"], "role": "Smaller sites"},
        {"id": "ic", "label": "Cloud Interconnect", "sub": "99.99% topology", "x": 325, "y": 220, "svc": "Cloud Interconnect", "act": 2, "paths": ["hy"], "tag": "CONTRACT", "doc": "https://docs.cloud.google.com/network-connectivity/docs/interconnect/tutorials/dedicated-creating-9999-availability"},
        {"id": "router", "label": "Cloud Router", "sub": "BGP · global routing", "x": 325, "y": 330, "svc": "Cloud Router", "act": 2, "paths": ["hy"], "doc": "https://docs.cloud.google.com/network-connectivity/docs/router/concepts/learned-routes"},
        {"id": "vpn", "label": "Cloud VPN (HA)", "sub": "two tunnels", "x": 325, "y": 440, "svc": "Cloud VPN (HA VPN)", "act": 2, "paths": ["hy"], "doc": "https://docs.cloud.google.com/network-connectivity/docs/vpn/concepts/topologies"},
        {"id": "rm", "label": "Resource Manager", "sub": "the tree", "x": 560, "y": 100, "svc": "Resource Manager", "act": 1, "paths": ["guard"], "doc": "https://docs.cloud.google.com/resource-manager/docs/cloud-platform-resource-hierarchy"},
        {"id": "op", "label": "Organization Policy", "sub": "no external IPs", "x": 790, "y": 100, "svc": "Organization Policy Service", "act": 1, "paths": ["guard"], "doc": "https://docs.cloud.google.com/compute/docs/access/managed-constraints"},
        {"id": "ncc", "label": "Network Connectivity\nCenter", "sub": "star hub", "x": 1060, "y": 100, "svc": "Network Connectivity Center", "act": 2, "paths": ["hy"], "doc": "https://docs.cloud.google.com/network-connectivity/docs/network-connectivity-center/concepts/connectivity-topologies"},
        {"id": "vpc", "label": "VPC & Shared VPC", "sub": "one address plan", "x": 560, "y": 250, "svc": "VPC & Shared VPC", "act": 1, "paths": ["hy", "guard", "app"], "doc": "https://docs.cloud.google.com/vpc/docs/shared-vpc"},
        {"id": "fw", "label": "Cloud NGFW Essentials", "sub": "layered policies", "x": 790, "y": 250, "svc": "Cloud NGFW Essentials", "act": 1, "paths": ["guard"], "doc": "https://docs.cloud.google.com/firewall/docs/firewall-policies"},
        {"id": "sva", "label": "Direct VPC egress", "sub": "Serverless VPC access", "x": 1060, "y": 250, "svc": "Serverless VPC access (Direct VPC egress)", "act": 2, "paths": ["app"], "doc": "https://docs.cloud.google.com/run/docs/configuring/connecting-vpc"},
        {"id": "run", "label": "Dispatch API", "sub": "Cloud Run", "x": 1060, "y": 175, "kind": "prop", "h": 44, "act": 2, "paths": ["app"], "role": "Stage prop"},
        {"id": "gpu", "label": "GPU training VMs", "sub": "no external IP", "x": 560, "y": 420, "kind": "prop", "act": 2, "paths": ["data", "attack"], "role": "Stage prop: the AI route-planning model (gated GPUs; an e2-small stands in)"},
        {"id": "pga", "label": "Private Google Access", "sub": "per subnet", "x": 790, "y": 420, "svc": "Private Google Access", "act": 2, "paths": ["data", "attack"], "doc": "https://docs.cloud.google.com/vpc/docs/configure-private-google-access"},
        {"id": "gapis", "label": "Cloud Storage · Vertex AI", "sub": "Google APIs", "x": 1060, "y": 420, "w": 190, "kind": "prop", "act": 2, "paths": ["data", "attack"], "role": "Stage props: the dataset and the model registry"},
        {"id": "integ", "label": "Integration apps", "sub": "carrier connections", "x": 560, "y": 570, "kind": "prop", "act": 2, "paths": ["out"], "role": "Stage prop"},
        {"id": "nat", "label": "Cloud NAT", "sub": "integration subnet only", "x": 790, "y": 570, "svc": "Cloud NAT", "act": 2, "paths": ["out"], "doc": "https://docs.cloud.google.com/nat/docs/nat-product-interactions"},
        {"id": "inet", "label": "Carrier APIs", "sub": "the internet", "x": 1060, "y": 570, "kind": "actor", "act": 2, "paths": ["out"], "role": "Outside Google Cloud"},
    ],
    "edges": [
        {"from": "dc", "to": "ic", "path": "hy", "label": "private link", "ly": -6, "act": 2},
        {"from": "depot", "to": "vpn", "path": "hy", "label": "IPsec ×2", "ly": -6, "act": 2},
        {"from": "ic", "to": "router", "path": "hy", "label": "BGP", "lx": 22, "act": 2},
        {"from": "vpn", "to": "router", "path": "hy", "label": "BGP", "lx": 22, "act": 2},
        {"from": "router", "to": "vpc", "path": "hy", "label": "learned routes", "via": [[455, 330], [455, 250]], "act": 2, "lx": 10},
        {"from": "ncc", "to": "vpc", "path": "hy", "label": "one route table", "via": [[1060, 160], [640, 160], [640, 222]], "act": 2},
        {"from": "rm", "to": "op", "path": "guard", "label": "policy flows down", "act": 1},
        {"from": "op", "to": "vpc", "path": "guard", "label": "the only VPC", "act": 1, "lx": 40},
        {"from": "fw", "to": "vpc", "path": "guard", "label": "allow-list", "act": 1},
        {"from": "vpc", "to": "gpu", "path": "hy", "label": "warehouse history", "act": 2, "lx": 56},
        {"from": "gpu", "to": "pga", "path": "data", "label": "read dataset", "act": 2},
        {"from": "pga", "to": "gapis", "path": "data", "label": "Google's network", "act": 2},
        {"from": "integ", "to": "nat", "path": "out", "label": "outbound only", "act": 2},
        {"from": "nat", "to": "inet", "path": "out", "label": "stable NAT IPs", "act": 2},
        {"from": "run", "to": "sva", "path": "app", "act": 2},
        {"from": "sva", "to": "vpc", "path": "app", "label": "door in", "via": [[900, 250], [900, 285], [646, 285]], "act": 2, "lx": 60, "ly": 14},
        {"from": "gpu", "to": "gapis", "path": "attack", "label": "no route: hangs", "via": [[560, 490], [1060, 490]], "act": 3},
    ],
    "acts": [
        {"n": 1, "title": "The frame", "build": "Resource Manager tree, Organization Policy, Shared VPC, Cloud NGFW Essentials", "lab": "<code>part-a/terraform</code> (org mode or project-only)"},
        {"n": 2, "title": "The connections", "build": "Cloud Router, Cloud NAT, Private Google Access, Direct VPC egress, Interconnect (simulated), HA VPN, Network Connectivity Center", "lab": "<code>part-b/terraform</code>; Interconnect is simulated with HA VPN into a warehouse VPC"},
        {"n": 3, "title": "Break it", "build": "Private Google Access off on the GPU subnet; the dataset read hangs", "lab": "<code>gpu_subnet_private_google_access = false</code>, then true again; mini: <code>vpn_tunnels = 1</code>"},
    ],
    "steps": [
        {"nodes": ["rm", "op"], "focus": "rm", "text": "<b>The tree.</b> Forty teams, one organization. Folders per business area; policy flows down."},
        {"nodes": ["op", "vpc", "fw"], "focus": "vpc", "paths": ["guard"], "text": "<b>One network.</b> The only VPC is the one we build, nothing on it gets a public IP, and layered firewall policies say who may talk to whom."},
        {"nodes": ["dc", "ic", "router", "vpn", "depot", "vpc"], "focus": "router", "paths": ["hy"], "text": "<b>The sites.</b> Interconnect for the distribution centres, two HA VPN tunnels per depot. Cloud Router learns their routes over BGP, globally."},
        {"nodes": ["ncc", "vpc"], "focus": "ncc", "text": "<b>One star.</b> Network Connectivity Center: one route table for every VPC, prod and non-prod kept apart."},
        {"nodes": ["integ", "nat", "inet"], "focus": "nat", "text": "<b>Out, only where needed.</b> Cloud NAT for the integration subnet only."},
        {"nodes": ["run", "sva", "vpc"], "focus": "sva", "paths": ["app"], "text": "<b>A door in.</b> The dispatch API on Cloud Run reaches the warehouse system through Direct VPC egress."},
        {"nodes": ["vpc", "gpu", "pga", "gapis"], "focus": "pga", "paths": ["hy", "data"], "text": "<b>The AI workload.</b> The GPUs have no external IP and no NAT. Private Google Access carries the dataset in and the model to Vertex AI."},
    ],
    "breakit": {
        "label": "Break it: the night it broke",
        "steps": [
            {"nodes": ["gpu", "pga"], "off": ["pga"], "focus": "gpu", "paths": ["data"], "text": "A new GPU subnet, created the night before peak season. Private Google Access is off: the default on a new subnet."},
            {"nodes": ["gpu", "gapis"], "focus": "gapis", "paths": ["attack"], "text": "The model asks Cloud Storage for its dataset. No external IP, no NAT, no Private Google Access: the request has nowhere to go. It hangs for nine hours."},
            {"nodes": ["integ", "nat", "inet"], "focus": "nat", "text": "Why dev worked: NAT on the dev subnet had been quietly giving it a path. The setting was never in the code."},
            {"nodes": ["gpu", "pga", "gapis"], "focus": "pga", "paths": ["data"], "text": "Rewind: Private Google Access set to true, explicitly, in code, with a test that reads the dataset with a deadline."},
        ],
    },
    "tests": [
        ["Folders and projects in the tree (org mode)", "The lab's folder holds the projects; roles on the folder"],
        ["Create a VM with an external IP", "Refused by the org policy"],
        ["Teams see only their subnet in the Shared VPC", "Compute Network User on the subnet only"],
        ["Integration app → GPU VM", "Blocked by the firewall policy"],
        ["Cloud Router learned routes", "Warehouse ranges learned over BGP"],
        ["Integration app → internet / GPU VM → internet", "Out through NAT / no path"],
        ["GPU VM reads the dataset from Cloud Storage", "Succeeds with no external IP"],
        ["Cloud Run dispatch API → warehouse VM", "Reaches it through Direct VPC egress"],
        ["HA VPN tunnels", "Two tunnels up; one router reboot keeps the site"],
        ["NCC hub", "Star topology; prod and non-prod don't reach each other"],
        ["Break it: Private Google Access off, dataset read with a 60 s deadline", "Hangs; after restore: succeeds"],
    ],
}
