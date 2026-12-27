OK, LT, AI, DATA, PART, BAD, CTL = "#2F6FA8", "#7FB3D5", "#6C5BB8", "#1F8A70", "#0B1F3A", "#E0245E", "#9AA7B6"

LAB = {
    "code": "T1·05",
    "folder": "05-who-can-unlock",
    "title": "Secure Service-to-Service Traffic on GKE Using Cloud Service Mesh, mTLS and Authorization Policies",
    "summary": "A carmaker's connected-car platform runs 2 million cars on GKE with about 60 services and a new in-car AI assistant. "
               "A crafted message from one car broke telemetry, which had a valid mesh identity, and nothing said who may call unlock. "
               "Follow one request hop by hop and ask at every hop: who else is allowed?",
    "status": "lab built 2026-12-16 · validated offline · not yet test-deployed",
    "company": "A carmaker's connected-car platform (composite): 2 million cars, about 60 services on GKE, a new in-car AI assistant. No brand",
    "problem": "A compromised telemetry service, holding a perfectly valid mesh certificate, called unlock because no authorization policy said who may",
    "must": "Drivers unlock their own car in seconds; the assistant may ask, never act; a slow AI tool can't take the platform down; partners see one service, not the platform; no key files anywhere",
    "shape": "Follow the packet: one request, hop by hop",
    "episode": "T1·05 · Story: Who can unlock 2 million cars? · Track 1 · Networking & Security",
    "scenario": "At 23:47 a car unlocks itself with nobody near it, then another. The platform had mTLS on. Every call was encrypted and every caller had a certificate. "
                "A crafted message from one car broke the telemetry service, and telemetry could call unlock because nothing said it couldn't. "
                "Encrypted isn't the same as allowed. The solution follows a driver's unlock through the platform and adds, at every hop, the control that answers *who else is allowed?*",
    "story": [
        "**Hop 1 · The way in.** Gateway API on GKE: the platform team owns one Gateway (a Google global load balancer); app teams own their routes. Only remote-commands is published.",
        "**Hop 2 · Service to service.** Cloud Service Mesh puts a sidecar on every service. mTLS in STRICT mode, and an authorization policy on unlock: only remote-commands, only `POST /unlock`.",
        "**The IDs themselves.** Every mesh certificate names project, namespace and service account. CA Service can be the passport office behind them: choose it before the mesh is provisioned.",
        "**Hop 3 · Slow tools.** The assistant's maps tool is slow. Timeouts, capped retries and outlier detection stop one slow call becoming 27.",
        "**Hop 4 · The walls.** GKE Dataplane V2 network policies: default deny, then allow by label. The assistant can't even open a connection to unlock. Denies are logged.",
        "**Hop 5 · Out to Google Cloud.** Workload Identity Federation for GKE: telemetry publishes to Pub/Sub as its own Kubernetes service account. No key file exists to steal.",
        "**Hop 6 · Partners.** Private Service Connect publishes vehicle-status only, to an accept list; Service Directory lists the endpoint by name.",
        "**Break it.** Delete the authorization policy on unlock. mTLS is still STRICT. Telemetry, with a perfect certificate, unlocks car after car. Put it back: 403.",
    ],
    "diagram": """
Driver's phone ──HTTPS──► Gateway API on GKE (global external ALB) ──/commands──► remote-commands
                                                                                     │ mTLS STRICT
                                                                                     ▼
                                     Cloud Service Mesh authorization: only remote-commands, only POST /unlock ──► unlock ──► car
                                     (workload certificates: managed mesh CA, or CA Service pool chosen at provisioning)

In-car AI assistant ──ask, 2 s timeout, 1 retry──► maps tool (slow)      outlier detection ejects failing pods
In-car AI assistant ──✗──► unlock   (Dataplane V2 network policy: unlock accepts only tier=platform; denies logged)

2,000,000 cars ──messages──► telemetry ──as KSA fleet/telemetry, no key──► Pub/Sub   (Workload Identity Federation for GKE)

Partner VPC ──endpoint 192.168.10.50──► Private Service Connect (accept list) ──► vehicle-status
             (registered in Service Directory: namespace fleet-partners)

Act 3: telemetry (compromised, valid certificate) ──POST /unlock──► unlock   with the authorization policy deleted = 200, car after car
""",
    "services": [
        ["Gateway API on GKE", "The one way in: the platform team's Gateway, app teams' routes", "Internal services reachable from the internet", "A request on a known route: remote-commands", "Routes owned by app teams, with weights for gradual rollouts"],
        ["Cloud Service Mesh", "A sidecar on every service: mTLS, identity, and who may call what", "Plain-text calls, and a compromised service using its valid identity to call anything", "The caller's identity: the authorization policy", "STRICT mTLS, plus an ALLOW policy on every sensitive service"],
        ["Certificate Authority Service", "Your own CA pool for workload certificates", "Depending on a CA you can't set policy on", "Certificates: the mesh", "Choose the CA before the mesh is provisioned: changing it later isn't supported"],
        ["Mesh timeouts and outlier detection", "Caps how long and how often one service waits on another", "One slow AI tool spreading into a retry storm", "A fast failure: the caller", "A timeout and capped retries on every call to a tool"],
        ["GKE Dataplane V2", "eBPF network policies in the kernel, with logging", "Pods talking to groups they have no business with", "Allowed packets: the mesh", "Default deny, then allow by label. Log the denies"],
        ["Workload Identity Federation for GKE", "Each Kubernetes service account is an IAM principal", "Key files in containers, and keys that leak", "A short-lived token: Pub/Sub", "Grant the role to one Kubernetes service account, on one resource"],
        ["Private Service Connect", "Publishes one service to partners through an endpoint in their network", "Partners seeing the rest of the platform", "One endpoint IP: the partner", "Manual acceptance with an accept list"],
        ["Service Directory", "Registers the endpoint under a name", "Hard-coded IPs that drift", "A name the partner looks up", "Register the PSC endpoint in a namespace you choose"],
    ],
    "props": "GKE Autopilot, Pub/Sub and Compute Engine are stage props. Cloud Load Balancing (T1·02) is a badge: it sits under the Gateway.",
    "rules": [
        "mTLS answers *who is calling*; only an authorization policy answers *may they*. Ship both, and test the deny.",
        "PERMISSIVE mode is for migration. Plain text still gets through until you switch to STRICT.",
        "Choose the mesh's CA (managed or CA Service) before provisioning: you can't change it on a running mesh.",
        "Every call to an AI tool gets a timeout and a retry cap: retries multiply down a chain.",
        "Network policy is coarse (labels and ports) and the mesh is fine-grained (identities and methods). Use both, and log network denies.",
        "No service account keys: grant IAM roles to the Kubernetes service account directly.",
        "Publish to partners with PSC and an accept list, never by peering the platform's network.",
    ],
    "ai": [
        "**AI workload:** the in-car assistant is a new caller inside the platform. It gets its own identity, network policy keeps it away from unlock (it may ask, never act), and its slow model and tool calls get timeouts and capped retries.",
    ],
    "breakit_md": "`kubectl delete -f k8s/50-authz-unlock.yaml`. mTLS stays STRICT, network policy still allows platform-tier pods, and telemetry, which has a valid certificate, gets `200` from `POST /unlock`. Put it back with `kubectl apply` and the same call gets `403`. Mini break-it: `k8s/breakit/maps-no-timeout.yaml` removes the timeout, so every call to maps waits the full five seconds.",
    "contents": [
        "`terraform/`: Infrastructure Manager deployment: VPC, Autopilot cluster in the fleet, Pub/Sub with the Workload Identity grant; `act = 2` adds the PSC partner path and Service Directory",
        "`k8s/`: one YAML file per hop (namespace, workloads, Gateway, network policy, STRICT mTLS, authorization, resilience) plus the mini break-it",
        "Gated (default off): `enable_service_mesh` (set before the first apply), `enable_cas`",
        "`README.md`: the student guide with a console click-through; `deploy.md`; `verify.md`",
    ],
    "todo": [
        "Test-deploy into a lab project and record results in the tests table",
        "Confirm the `--use-preset-profile=leaf_mtls` flag for the CA Service test certificate",
        "Confirm metadata-server access for gcloud inside meshed pods on the current managed mesh release",
    ],
    "sources": [
        "https://docs.cloud.google.com/kubernetes-engine/docs/concepts/gateway-api",
        "https://docs.cloud.google.com/service-mesh/docs/security/best-practices",
        "https://docs.cloud.google.com/service-mesh/docs/security/certificate-authority-service",
        "https://docs.cloud.google.com/service-mesh/docs/features",
        "https://docs.cloud.google.com/kubernetes-engine/docs/concepts/dataplane-v2",
        "https://docs.cloud.google.com/kubernetes-engine/docs/how-to/network-policy-logging",
        "https://docs.cloud.google.com/kubernetes-engine/docs/concepts/workload-identity",
        "https://docs.cloud.google.com/vpc/docs/about-controlling-access-published-services",
        "https://docs.cloud.google.com/vpc/docs/configure-private-service-connect-services",
    ],
    "adr": {
        "slug": "authorize-by-identity-in-the-mesh",
        "title": "Authorize service-to-service calls by workload identity in the mesh, not by network location",
        "context": "About 60 services share one cluster. Any of them can be compromised through its inputs (telemetry reads messages from 2 million cars). Encryption alone proves who is calling, not whether they may.",
        "decision": "Cloud Service Mesh in STRICT mTLS, with an ALLOW authorization policy on every sensitive service naming the caller's service account, method and path. Dataplane V2 network policies stay underneath as a coarse wall, with deny logging.",
        "alternatives": ["Network policy only: can't tell a compromised platform-tier service from a healthy one", "mTLS only (the incident): every caller is encrypted and authenticated, and all are allowed", "Application-level API keys between services: keys leak and nobody rotates them"],
        "consequences": ["Every new caller needs a policy change: treat policies as code, reviewed with the service", "Mesh is billed per client", "The load balancer isn't a mesh member, so the published service keeps a narrow PERMISSIVE port, fenced by network policy"],
    },
    "threats": [
        ["Compromised service calls unlock (the incident)", "Authorization policy: only remote-commands, only POST /unlock", "remote-commands itself compromised: rate limits and command signing to the car"],
        ["Plain-text or spoofed calls inside the cluster", "STRICT mTLS", "The Gateway port is PERMISSIVE: fenced to Google's load balancer ranges"],
        ["The AI assistant tricked into acting", "Network policy: the assistant can't reach unlock; it may only ask", "Prompt injection itself: T1·10 (Model Armor)"],
        ["Slow tool cascades into an outage", "Timeouts, capped retries, outlier detection", "Upstream rate limits: set per tool"],
        ["Service account key stolen from a container", "Workload Identity Federation for GKE: no keys exist", "Over-broad roles: grant per resource"],
        ["Partner network used as a way in", "PSC with an accept list: one service, one endpoint", "The published service's own API: authenticate partners"],
    ],
    # ---- interactive diagram ----
    "width": 1200, "height": 650,
    "playLabel": "Play the request, hop by hop",
    "howto": "<p>Pick a <b>path</b> to follow one kind of call, an <b>act</b> to see what gets built when, press <b>play</b> to follow a driver's unlock hop by hop, or <b>break it</b> to replay 23:47. Click any service for its job here.</p>",
    "zones": [
        {"label": "Outside", "x": 20, "y": 56, "w": 180, "h": 580},
        {"label": "GKE cluster · namespace fleet", "x": 220, "y": 56, "w": 660, "h": 470, "kind": "dashed"},
        {"label": "Platform VPC", "x": 220, "y": 535, "w": 660, "h": 100},
        {"label": "Google Cloud", "x": 900, "y": 56, "w": 280, "h": 370},
        {"label": "Partner path", "x": 900, "y": 435, "w": 280, "h": 200},
    ],
    "paths": [
        {"id": "cmd", "label": "Driver's unlock", "color": OK, "desc": "Phone → Gateway → remote-commands → unlock. mTLS on every hop, and unlock accepts only remote-commands, only POST /unlock."},
        {"id": "ai", "label": "Assistant asks a tool", "color": AI, "desc": "The in-car assistant calls its maps tool with a 2-second timeout and one retry; a failing maps pod is ejected. It can't reach unlock at all."},
        {"id": "data", "label": "Telemetry out", "color": DATA, "desc": "Telemetry publishes to Pub/Sub as its own Kubernetes service account, with a short-lived token and no key file."},
        {"id": "partner", "label": "Partners", "color": PART, "desc": "A partner network gets one endpoint, through Private Service Connect, onto vehicle-status only, registered by name in Service Directory."},
        {"id": "attack", "label": "Attack (Act 3)", "color": BAD, "dash": True, "desc": "Compromised telemetry, with a valid certificate, calls unlock. With the authorization policy deleted, it works."},
        {"id": "ctl", "label": "Control plane", "color": CTL, "dash": True, "desc": "Certificates, policies and traffic rules the mesh pushes to every sidecar."},
    ],
    "nodes": [
        {"id": "phone", "label": "Driver's phone", "sub": "lock / unlock", "x": 110, "y": 150, "kind": "actor", "act": 1, "paths": ["cmd"], "role": "The driver's app"},
        {"id": "cars", "label": "2,000,000 cars", "sub": "messages in", "x": 110, "y": 330, "kind": "actor", "act": 1, "paths": ["data", "attack"], "role": "Every car sends telemetry. One crafted message starts the incident"},
        {"id": "partner", "label": "Partner network", "sub": "roadside, dealers", "x": 110, "y": 560, "kind": "actor", "act": 2, "paths": ["partner"], "role": "A partner's VPC (in the lab, a second VPC)"},
        {"id": "gw", "label": "Gateway API", "sub": "on GKE", "x": 320, "y": 150, "svc": "Gateway API on GKE", "act": 1, "paths": ["cmd"], "doc": "https://docs.cloud.google.com/kubernetes-engine/docs/concepts/gateway-api"},
        {"id": "rcmd", "label": "remote-commands", "sub": "service", "x": 540, "y": 150, "kind": "prop", "act": 1, "paths": ["cmd"], "role": "Stage prop: takes the driver's command and calls unlock"},
        {"id": "unlock", "label": "unlock", "sub": "sends to the car", "x": 760, "y": 150, "kind": "prop", "act": 1, "paths": ["cmd", "attack"], "role": "Stage prop: the service everyone wants to reach"},
        {"id": "tele", "label": "telemetry", "sub": "service", "x": 320, "y": 330, "kind": "prop", "act": 1, "paths": ["data", "attack"], "role": "Stage prop: reads car messages, publishes to Pub/Sub. Compromised in Act 3"},
        {"id": "asst", "label": "In-car AI assistant", "sub": "may ask, never act", "x": 540, "y": 330, "kind": "prop", "act": 1, "paths": ["ai"], "role": "Stage prop: the new caller in the platform"},
        {"id": "maps", "label": "maps tool", "sub": "slow", "x": 760, "y": 330, "kind": "prop", "act": 1, "paths": ["ai"], "role": "Stage prop: the assistant's tool (5 s delay injected in the lab)"},
        {"id": "mesh", "label": "Cloud Service Mesh", "sub": "mTLS STRICT · authz", "x": 430, "y": 470, "svc": "Cloud Service Mesh", "act": 1, "paths": ["cmd", "ctl", "attack"], "tag": "PAID", "doc": "https://docs.cloud.google.com/service-mesh/docs/security/best-practices"},
        {"id": "res", "label": "Mesh timeouts", "sub": "retries · outlier detection", "x": 670, "y": 470, "svc": "Mesh timeouts and outlier detection", "act": 1, "paths": ["ai", "ctl"], "doc": "https://docs.cloud.google.com/service-mesh/docs/features"},
        {"id": "dpv2", "label": "Dataplane V2", "sub": "network policies", "x": 320, "y": 585, "svc": "GKE Dataplane V2", "act": 2, "paths": ["ai"], "doc": "https://docs.cloud.google.com/kubernetes-engine/docs/concepts/dataplane-v2"},
        {"id": "status", "label": "vehicle-status", "sub": "internal load balancer", "x": 560, "y": 585, "kind": "prop", "act": 2, "paths": ["partner"], "role": "Stage prop: the one service partners may see"},
        {"id": "cas", "label": "CA Service", "sub": "the passport office", "x": 1040, "y": 110, "svc": "Certificate Authority Service", "act": 1, "paths": ["ctl"], "tag": "PAID", "doc": "https://docs.cloud.google.com/service-mesh/docs/security/certificate-authority-service"},
        {"id": "wif", "label": "Workload Identity\nFederation for GKE", "x": 1040, "y": 220, "svc": "Workload Identity Federation for GKE", "act": 2, "paths": ["data"], "doc": "https://docs.cloud.google.com/kubernetes-engine/docs/concepts/workload-identity"},
        {"id": "pubsub", "label": "Pub/Sub", "sub": "vehicle telemetry", "x": 1040, "y": 330, "kind": "prop", "act": 2, "paths": ["data"], "role": "Stage prop"},
        {"id": "psc", "label": "Private Service\nConnect", "x": 1040, "y": 490, "svc": "Private Service Connect", "act": 2, "paths": ["partner"], "doc": "https://docs.cloud.google.com/vpc/docs/about-controlling-access-published-services"},
        {"id": "sd", "label": "Service Directory", "sub": "fleet-partners", "x": 1040, "y": 590, "svc": "Service Directory", "act": 2, "paths": ["partner"], "doc": "https://docs.cloud.google.com/vpc/docs/configure-private-service-connect-services"},
    ],
    "edges": [
        {"from": "phone", "to": "gw", "path": "cmd", "label": "HTTPS", "act": 1, "ly": -6},
        {"from": "gw", "to": "rcmd", "path": "cmd", "label": "/commands", "act": 1, "ly": -6},
        {"from": "rcmd", "to": "unlock", "path": "cmd", "label": "POST /unlock", "act": 1, "ly": -6},
        {"from": "asst", "to": "maps", "path": "ai", "label": "ask · 2 s", "act": 1, "ly": -6},
        {"from": "res", "to": "maps", "path": "ctl", "label": "timeout", "act": 1},
        {"from": "cas", "to": "mesh", "path": "ctl", "label": "workload certificates", "via": [[890, 110], [890, 425], [430, 425]], "act": 1, "lx": -120},
        {"from": "mesh", "to": "rcmd", "path": "ctl", "label": "authz policy", "via": [[430, 240], [540, 240]], "act": 1, "lx": -40},
        {"from": "cars", "to": "tele", "path": "data", "label": "messages", "act": 1, "ly": -6},
        {"from": "tele", "to": "pubsub", "path": "data", "label": "as KSA telemetry · no key", "via": [[320, 395], [960, 395], [960, 330]], "act": 2, "lx": -320, "ly": 33},
        {"from": "wif", "to": "pubsub", "path": "data", "label": "token", "act": 2, "lx": 24},
        {"from": "partner", "to": "psc", "path": "partner", "label": "endpoint 192.168.10.50", "via": [[200, 625], [1160, 625], [1160, 490]], "act": 2, "lx": -560, "ly": 70},
        {"from": "psc", "to": "status", "path": "partner", "label": "accept list", "act": 2},
        {"from": "psc", "to": "sd", "path": "partner", "label": "name", "act": 2, "lx": 22},
        {"from": "tele", "to": "unlock", "path": "attack", "label": "valid cert · POST /unlock", "via": [[360, 255], [760, 255]], "act": 3},
    ],
    "acts": [
        {"n": 1, "title": "The request", "build": "Gateway API; Cloud Service Mesh with STRICT mTLS and the authorization policy on unlock; CA Service; timeouts, retries and outlier detection", "lab": "<code>act = 1</code> (Terraform) + <code>k8s/00</code>, <code>10</code>, <code>20</code>, <code>40</code>, <code>50</code>, <code>60</code>. Mesh and CA Service are gated"},
        {"n": 2, "title": "Walls and ways out", "build": "Dataplane V2 network policies; Workload Identity Federation for GKE; Private Service Connect and Service Directory", "lab": "<code>k8s/30</code>, then <code>act = 2</code> for the partner path"},
        {"n": 3, "title": "Break it", "build": "mTLS on, authorization policy off: telemetry unlocks cars", "lab": "<code>kubectl delete -f k8s/50-authz-unlock.yaml</code>, then apply it again"},
    ],
    "steps": [
        {"nodes": ["phone", "gw"], "focus": "gw", "text": "<b>Hop 1.</b> The driver taps unlock. The only way in is the Gateway: one Google load balancer, routes owned by app teams."},
        {"nodes": ["gw", "rcmd"], "focus": "rcmd", "text": "The route sends <code>/commands</code> to remote-commands. Unlock has no route from the internet at all."},
        {"nodes": ["rcmd", "unlock", "mesh", "cas"], "focus": "mesh", "paths": ["cmd", "ctl"], "text": "<b>Hop 2.</b> remote-commands calls unlock over mTLS. Its certificate names its service account. The authorization policy on unlock allows exactly this: remote-commands, POST /unlock."},
        {"nodes": ["asst", "maps", "res"], "focus": "res", "text": "<b>Hop 3.</b> The assistant asks its slow maps tool. A 2-second timeout and one retry: the slow call fails fast instead of piling up."},
        {"nodes": ["asst", "unlock", "dpv2"], "focus": "dpv2", "text": "<b>Hop 4.</b> Could the assistant call unlock? Dataplane V2 says no: unlock only accepts platform-tier pods. The attempt is dropped and logged."},
        {"nodes": ["cars", "tele", "pubsub", "wif"], "focus": "wif", "paths": ["data"], "text": "<b>Hop 5.</b> Telemetry publishes to Pub/Sub as its own Kubernetes service account. A short-lived token, and no key file to steal."},
        {"nodes": ["partner", "psc", "sd", "status"], "focus": "psc", "text": "<b>Hop 6.</b> A partner sees one window: an endpoint onto vehicle-status, accepted by project, listed by name in Service Directory. Nothing else in the platform."},
    ],
    "breakit": {
        "label": "Break it: encrypted isn't allowed",
        "steps": [
            {"nodes": ["cars", "tele"], "focus": "tele", "paths": ["data"], "text": "23:47. A crafted message from one car breaks the telemetry service. Telemetry has a valid mesh certificate, like every service."},
            {"nodes": ["tele", "unlock", "mesh"], "off": ["mesh"], "focus": "unlock", "paths": ["attack"], "text": "The authorization policy on unlock is deleted. mTLS is still STRICT. Network policy still lets platform pods in."},
            {"nodes": ["tele", "unlock"], "focus": "unlock", "paths": ["attack"], "text": "Telemetry sends <code>POST /unlock</code>: encrypted, authenticated, and allowed. 200. Car after car."},
            {"nodes": ["rcmd", "unlock", "mesh", "tele"], "focus": "mesh", "paths": ["cmd", "ctl"], "text": "Rewind: apply the policy again. Telemetry gets 403; only remote-commands may call unlock. The car stays locked."},
        ],
    },
    "tests": [
        ["GET /commands through the Gateway / GET /unlock through the Gateway", "200 / 404 (no route in)"],
        ["assistant → unlock", "Refused by network policy, and logged"],
        ["remote-commands POST /unlock", "200"],
        ["telemetry POST /unlock", "403: valid certificate, wrong identity"],
        ["Workload certificate from the CA Service pool (enable_cas)", "URI SAN names project, namespace, service account"],
        ["assistant → slow maps", "504 after about 2 seconds"],
        ["telemetry publishes to Pub/Sub / assistant publishes", "Accepted / PERMISSION_DENIED, no key anywhere"],
        ["Partner VM → endpoint / → anything else", "Vehicle status / no route"],
        ["Break it: delete the authorization policy, telemetry POST /unlock", "200; after restore: 403"],
    ],
}
