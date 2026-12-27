# T1·05 · Secure Service-to-Service Traffic on GKE Using Cloud Service Mesh, mTLS and Authorization Policies

**Solution report** · status: lab built 2026-12-16 · validated offline · not yet test-deployed · interactive version: [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/05-who-can-unlock/architecture/solution-report.html)

|  |  |
|---|---|
| **Company** | A carmaker's connected-car platform (composite): 2 million cars, about 60 services on GKE, a new in-car AI assistant. No brand |
| **The problem** | A compromised telemetry service, holding a perfectly valid mesh certificate, called unlock because no authorization policy said who may |
| **What must stay true** | Drivers unlock their own car in seconds; the assistant may ask, never act; a slow AI tool can't take the platform down; partners see one service, not the platform; no key files anywhere |
| **Story shape** | Follow the packet: one request, hop by hop |
| **Episode** | T1·05 · Story: Who can unlock 2 million cars? · Track 1 · Networking & Security |

---

## 1. The business scenario

At 23:47 a car unlocks itself with nobody near it, then another. The platform had mTLS on. Every call was encrypted and every caller had a certificate. A crafted message from one car broke the telemetry service, and telemetry could call unlock because nothing said it couldn't. Encrypted isn't the same as allowed. The solution follows a driver's unlock through the platform and adds, at every hop, the control that answers *who else is allowed?*

## 2. The solution, step by step

1. **Hop 1 · The way in.** Gateway API on GKE: the platform team owns one Gateway (a Google global load balancer); app teams own their routes. Only remote-commands is published.
2. **Hop 2 · Service to service.** Cloud Service Mesh puts a sidecar on every service. mTLS in STRICT mode, and an authorization policy on unlock: only remote-commands, only `POST /unlock`.
3. **The IDs themselves.** Every mesh certificate names project, namespace and service account. CA Service can be the passport office behind them: choose it before the mesh is provisioned.
4. **Hop 3 · Slow tools.** The assistant's maps tool is slow. Timeouts, capped retries and outlier detection stop one slow call becoming 27.
5. **Hop 4 · The walls.** GKE Dataplane V2 network policies: default deny, then allow by label. The assistant can't even open a connection to unlock. Denies are logged.
6. **Hop 5 · Out to Google Cloud.** Workload Identity Federation for GKE: telemetry publishes to Pub/Sub as its own Kubernetes service account. No key file exists to steal.
7. **Hop 6 · Partners.** Private Service Connect publishes vehicle-status only, to an accept list; Service Directory lists the endpoint by name.
8. **Break it.** Delete the authorization policy on unlock. mTLS is still STRICT. Telemetry, with a perfect certificate, unlocks car after car. Put it back: 403.

## 3. Architecture

Play it: [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/05-who-can-unlock/architecture/solution-report.html). The text view:

```text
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
```

## 4. Every service and its job

| Service | Job in this solution | What it stops | Hands to | The one setting |
|---|---|---|---|---|
| Gateway API on GKE | The one way in: the platform team's Gateway, app teams' routes | Internal services reachable from the internet | A request on a known route: remote-commands | Routes owned by app teams, with weights for gradual rollouts |
| Cloud Service Mesh | A sidecar on every service: mTLS, identity, and who may call what | Plain-text calls, and a compromised service using its valid identity to call anything | The caller's identity: the authorization policy | STRICT mTLS, plus an ALLOW policy on every sensitive service |
| Certificate Authority Service | Your own CA pool for workload certificates | Depending on a CA you can't set policy on | Certificates: the mesh | Choose the CA before the mesh is provisioned: changing it later isn't supported |
| Mesh timeouts and outlier detection | Caps how long and how often one service waits on another | One slow AI tool spreading into a retry storm | A fast failure: the caller | A timeout and capped retries on every call to a tool |
| GKE Dataplane V2 | eBPF network policies in the kernel, with logging | Pods talking to groups they have no business with | Allowed packets: the mesh | Default deny, then allow by label. Log the denies |
| Workload Identity Federation for GKE | Each Kubernetes service account is an IAM principal | Key files in containers, and keys that leak | A short-lived token: Pub/Sub | Grant the role to one Kubernetes service account, on one resource |
| Private Service Connect | Publishes one service to partners through an endpoint in their network | Partners seeing the rest of the platform | One endpoint IP: the partner | Manual acceptance with an accept list |
| Service Directory | Registers the endpoint under a name | Hard-coded IPs that drift | A name the partner looks up | Register the PSC endpoint in a namespace you choose |

Stage props and badges: GKE Autopilot, Pub/Sub and Compute Engine are stage props. Cloud Load Balancing (T1·02) is a badge: it sits under the Gateway.

## 5. Design rules (what people get wrong)

- mTLS answers *who is calling*; only an authorization policy answers *may they*. Ship both, and test the deny.
- PERMISSIVE mode is for migration. Plain text still gets through until you switch to STRICT.
- Choose the mesh's CA (managed or CA Service) before provisioning: you can't change it on a running mesh.
- Every call to an AI tool gets a timeout and a retry cap: retries multiply down a chain.
- Network policy is coarse (labels and ports) and the mesh is fine-grained (identities and methods). Use both, and log network denies.
- No service account keys: grant IAM roles to the Kubernetes service account directly.
- Publish to partners with PSC and an accept list, never by peering the platform's network.

## 6. The AI in the mix

- **AI workload:** the in-car assistant is a new caller inside the platform. It gets its own identity, network policy keeps it away from unlock (it may ask, never act), and its slow model and tool calls get timeouts and capped retries.

## 7. Break it

`kubectl delete -f k8s/50-authz-unlock.yaml`. mTLS stays STRICT, network policy still allows platform-tier pods, and telemetry, which has a valid certificate, gets `200` from `POST /unlock`. Put it back with `kubectl apply` and the same call gets `403`. Mini break-it: `k8s/breakit/maps-no-timeout.yaml` removes the timeout, so every call to maps waits the full five seconds.

## 8. Build, act by act

| Act | What gets built | In the lab |
|---|---|---|
| 1 · The request | Gateway API; Cloud Service Mesh with STRICT mTLS and the authorization policy on unlock; CA Service; timeouts, retries and outlier detection | <code>act = 1</code> (Terraform) + <code>k8s/00</code>, <code>10</code>, <code>20</code>, <code>40</code>, <code>50</code>, <code>60</code>. Mesh and CA Service are gated |
| 2 · Walls and ways out | Dataplane V2 network policies; Workload Identity Federation for GKE; Private Service Connect and Service Directory | <code>k8s/30</code>, then <code>act = 2</code> for the partner path |
| 3 · Break it | mTLS on, authorization policy off: telemetry unlocks cars | <code>kubectl delete -f k8s/50-authz-unlock.yaml</code>, then apply it again |

## 9. Prove it works

| # | Test | Expected | Result |
|---|---|---|---|
| 1 | GET /commands through the Gateway / GET /unlock through the Gateway | 200 / 404 (no route in) | not yet test-deployed |
| 2 | assistant → unlock | Refused by network policy, and logged | not yet test-deployed |
| 3 | remote-commands POST /unlock | 200 | not yet test-deployed |
| 4 | telemetry POST /unlock | 403: valid certificate, wrong identity | not yet test-deployed |
| 5 | Workload certificate from the CA Service pool (enable_cas) | URI SAN names project, namespace, service account | not yet test-deployed |
| 6 | assistant → slow maps | 504 after about 2 seconds | not yet test-deployed |
| 7 | telemetry publishes to Pub/Sub / assistant publishes | Accepted / PERMISSION_DENIED, no key anywhere | not yet test-deployed |
| 8 | Partner VM → endpoint / → anything else | Vehicle status / no route | not yet test-deployed |
| 9 | Break it: delete the authorization policy, telemetry POST /unlock | 200; after restore: 403 | not yet test-deployed |

## 10. What the lab contains

- `terraform/`: Infrastructure Manager deployment: VPC, Autopilot cluster in the fleet, Pub/Sub with the Workload Identity grant; `act = 2` adds the PSC partner path and Service Directory
- `k8s/`: one YAML file per hop (namespace, workloads, Gateway, network policy, STRICT mTLS, authorization, resilience) plus the mini break-it
- Gated (default off): `enable_service_mesh` (set before the first apply), `enable_cas`
- `README.md`: the student guide with a console click-through; `deploy.md`; `verify.md`

## 11. Still to check

- Test-deploy into a lab project and record results in the tests table
- Confirm the `--use-preset-profile=leaf_mtls` flag for the CA Service test certificate
- Confirm metadata-server access for gcloud inside meshed pods on the current managed mesh release

## Sources

- <https://docs.cloud.google.com/kubernetes-engine/docs/concepts/gateway-api>
- <https://docs.cloud.google.com/service-mesh/docs/security/best-practices>
- <https://docs.cloud.google.com/service-mesh/docs/security/certificate-authority-service>
- <https://docs.cloud.google.com/service-mesh/docs/features>
- <https://docs.cloud.google.com/kubernetes-engine/docs/concepts/dataplane-v2>
- <https://docs.cloud.google.com/kubernetes-engine/docs/how-to/network-policy-logging>
- <https://docs.cloud.google.com/kubernetes-engine/docs/concepts/workload-identity>
- <https://docs.cloud.google.com/vpc/docs/about-controlling-access-published-services>
- <https://docs.cloud.google.com/vpc/docs/configure-private-service-connect-services>
